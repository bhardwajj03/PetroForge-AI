import shutil
import uuid
import os
import csv
import io
import json
from typing import Optional, List

from fastapi import APIRouter, UploadFile, File, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Receipt, CATEGORY_RULES
from ..schemas import ReceiptResponse, ReceiptUpdate
from ..services.ocr_service import process_receipt

router = APIRouter()

UPLOAD_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "uploads")


def _enrich_receipt_response(receipt: Receipt) -> dict:
    """Add computed fields like receipt_id, needs_approval, daily_limit_warning."""
    data = {
        "id": receipt.id,
        "receipt_id": f"RCP{receipt.id:03d}",
        "report_id": receipt.report_id,
        "image_path": receipt.image_path,
        "merchant": receipt.merchant,
        "amount": receipt.amount,
        "currency": receipt.currency,
        "date": receipt.date,
        "category": receipt.category,
        "description": receipt.description,
        "payment_method": receipt.payment_method,
        "status": receipt.status,
        "items_json": receipt.items_json,
        "ocr_engine": receipt.ocr_engine,
        "ocr_confidence": receipt.ocr_confidence,
        "ocr_raw_text": receipt.ocr_raw_text,
        "created_at": receipt.created_at,
        "edited": receipt.edited,
        "needs_approval": False,
        "daily_limit_warning": None,
    }

    cat = receipt.category or "Other"
    rules = CATEGORY_RULES.get(cat, CATEGORY_RULES["Other"])
    amt = receipt.amount or 0

    if rules["approval_threshold"] and amt > rules["approval_threshold"]:
        data["needs_approval"] = True

    if rules["daily_limit"] and amt > rules["daily_limit"]:
        data["daily_limit_warning"] = (
            f"Exceeds daily limit of AED {rules['daily_limit']} for {cat}"
        )

    return data


@router.post("/receipts/upload", response_model=ReceiptResponse)
async def upload_receipt(file: UploadFile = File(...), db: Session = Depends(get_db)):
    ext = os.path.splitext(file.filename or ".jpg")[1] or ".jpg"
    filename = f"{uuid.uuid4()}{ext}"
    filepath = os.path.join(UPLOAD_DIR, filename)

    with open(filepath, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)

    ocr_result = process_receipt(filepath)

    receipt = Receipt(
        image_path=filename,
        merchant=ocr_result.get("merchant"),
        amount=ocr_result.get("amount"),
        date=ocr_result.get("date"),
        category=ocr_result.get("category", "Other"),
        currency="AED",
        payment_method=ocr_result.get("payment_method", "Cash"),
        status="Pending",
        ocr_engine=ocr_result.get("ocr_engine"),
        ocr_confidence=ocr_result.get("ocr_confidence", 0.0),
        ocr_raw_text=ocr_result.get("ocr_raw_text"),
    )
    db.add(receipt)
    db.commit()
    db.refresh(receipt)
    return _enrich_receipt_response(receipt)


# Column name mappings to handle different CSV formats
COLUMN_MAP = {
    # merchant
    "merchant": "merchant", "store": "merchant", "vendor": "merchant",
    # date
    "date": "date", "transaction date": "date",
    # amount
    "amount": "amount", "amount (aed)": "amount", "total": "amount",
    "amount (usd)": "amount",
    # category
    "category": "category", "type": "category",
    # payment
    "payment method": "payment_method", "payment": "payment_method",
    "payment_method": "payment_method",
    # description
    "description": "description", "notes": "description", "memo": "description",
    # status
    "status": "status",
    # currency
    "currency": "currency",
    # receipt id (ignored, we generate our own)
    "receipt id": "_skip", "#": "_skip", "receipt_id": "_skip",
}


def _parse_csv_amount(val: str) -> Optional[float]:
    """Parse amount string, handling commas and currency prefixes."""
    if not val:
        return None
    cleaned = val.strip().replace(",", "").replace("AED", "").replace("$", "").strip()
    try:
        return float(cleaned)
    except ValueError:
        return None


@router.post("/receipts/import-csv")
async def import_csv(file: UploadFile = File(...), db: Session = Depends(get_db)):
    """Import receipts from a CSV file."""
    if not file.filename or not file.filename.lower().endswith(".csv"):
        raise HTTPException(status_code=400, detail="File must be a .csv file")

    content = await file.read()
    try:
        text = content.decode("utf-8")
    except UnicodeDecodeError:
        text = content.decode("latin-1")

    reader = csv.DictReader(io.StringIO(text))

    # Map CSV columns to our fields
    field_mapping = {}
    for csv_col in (reader.fieldnames or []):
        normalized = csv_col.strip().lower()
        if normalized in COLUMN_MAP:
            mapped = COLUMN_MAP[normalized]
            if mapped != "_skip":
                field_mapping[csv_col] = mapped

    imported = []
    skipped = 0
    for row in reader:
        # Skip total/summary rows
        first_val = list(row.values())[0] if row else ""
        if first_val and first_val.strip().upper() in ("TOTAL", ""):
            continue

        mapped_row = {}
        for csv_col, our_field in field_mapping.items():
            val = row.get(csv_col, "").strip()
            if val:
                mapped_row[our_field] = val

        # Skip empty rows
        if not mapped_row.get("merchant") and not mapped_row.get("amount"):
            continue

        amount = _parse_csv_amount(mapped_row.get("amount", ""))
        merchant = mapped_row.get("merchant")
        date = mapped_row.get("date")

        # Duplicate check: same merchant + amount + date
        existing = db.query(Receipt).filter(
            Receipt.merchant == merchant,
            Receipt.amount == amount,
            Receipt.date == date,
        ).first()
        if existing:
            skipped += 1
            continue

        # Clean payment method (strip card numbers like "Visa ****4532")
        payment = mapped_row.get("payment_method", "Cash")
        for prefix in ["Visa", "Mastercard", "Amex", "Corporate Amex"]:
            if payment.startswith(prefix):
                payment = prefix.replace("Corporate ", "")
                break

        receipt = Receipt(
            image_path="csv_import.png",
            merchant=merchant,
            amount=amount,
            date=date,
            category=mapped_row.get("category", "Other"),
            currency=mapped_row.get("currency", "AED"),
            description=mapped_row.get("description"),
            payment_method=payment,
            status=mapped_row.get("status", "Pending"),
            ocr_engine="csv_import",
            ocr_confidence=1.0,
        )
        db.add(receipt)
        db.flush()
        imported.append(receipt)

    db.commit()

    if not imported and skipped == 0:
        raise HTTPException(status_code=400, detail="No valid receipts found in CSV")

    for r in imported:
        db.refresh(r)

    return {
        "imported": [_enrich_receipt_response(r) for r in imported],
        "skipped": skipped,
    }


@router.post("/receipts/import-json")
async def import_json(file: UploadFile = File(...), db: Session = Depends(get_db)):
    """Import receipts from a JSON file (extracted_data.json format)."""
    if not file.filename or not file.filename.lower().endswith(".json"):
        raise HTTPException(status_code=400, detail="File must be a .json file")

    content = await file.read()
    try:
        data = json.loads(content.decode("utf-8"))
    except (json.JSONDecodeError, UnicodeDecodeError) as e:
        raise HTTPException(status_code=400, detail=f"Invalid JSON: {e}")

    # Support both {"receipts": [...]} and plain [...]
    if isinstance(data, dict) and "receipts" in data:
        entries = data["receipts"]
    elif isinstance(data, list):
        entries = data
    else:
        raise HTTPException(status_code=400, detail="JSON must contain a 'receipts' array or be an array")

    imported = []
    skipped = 0
    for entry in entries:
        if not isinstance(entry, dict):
            continue

        # Parse amount
        amount = entry.get("amount")
        if isinstance(amount, str):
            amount = _parse_csv_amount(amount)

        merchant = entry.get("merchant")
        date = entry.get("date")

        # Duplicate check: same merchant + amount + date
        existing = db.query(Receipt).filter(
            Receipt.merchant == merchant,
            Receipt.amount == amount,
            Receipt.date == date,
        ).first()
        if existing:
            skipped += 1
            continue

        # Parse items to JSON string
        items = entry.get("items")
        items_json = json.dumps(items) if items else None

        # Clean payment method (strip card numbers)
        payment = entry.get("payment_method", "Cash")
        for prefix in ["Visa", "Mastercard", "Amex", "Corporate Amex"]:
            if payment.startswith(prefix):
                payment = prefix.replace("Corporate ", "")
                break

        receipt = Receipt(
            image_path=entry.get("image_file", "json_import.png"),
            merchant=merchant,
            amount=amount,
            date=date,
            category=entry.get("category", "Other"),
            currency=entry.get("currency", "AED"),
            description=entry.get("description"),
            payment_method=payment,
            status=entry.get("status", "Pending"),
            items_json=items_json,
            ocr_engine="json_import",
            ocr_confidence=entry.get("confidence_score", 1.0) or 1.0,
        )
        db.add(receipt)
        db.flush()
        imported.append(receipt)

    db.commit()

    if not imported and skipped == 0:
        raise HTTPException(status_code=400, detail="No valid receipts found in JSON")

    for r in imported:
        db.refresh(r)

    return {
        "imported": [_enrich_receipt_response(r) for r in imported],
        "skipped": skipped,
    }


@router.get("/receipts", response_model=List[ReceiptResponse])
def list_receipts(
    report_id: Optional[int] = Query(None),
    unassigned: Optional[bool] = Query(None),
    status: Optional[str] = Query(None),
    db: Session = Depends(get_db),
):
    query = db.query(Receipt)
    if report_id is not None:
        query = query.filter(Receipt.report_id == report_id)
    if unassigned:
        query = query.filter(Receipt.report_id.is_(None))
    if status:
        query = query.filter(Receipt.status == status)
    receipts = query.order_by(Receipt.created_at.desc()).all()
    return [_enrich_receipt_response(r) for r in receipts]


@router.get("/receipts/{receipt_id}", response_model=ReceiptResponse)
def get_receipt(receipt_id: int, db: Session = Depends(get_db)):
    receipt = db.query(Receipt).filter(Receipt.id == receipt_id).first()
    if not receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")
    return _enrich_receipt_response(receipt)


@router.put("/receipts/{receipt_id}", response_model=ReceiptResponse)
def update_receipt(receipt_id: int, data: ReceiptUpdate, db: Session = Depends(get_db)):
    receipt = db.query(Receipt).filter(Receipt.id == receipt_id).first()
    if not receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")

    update_data = data.dict(exclude_unset=True)
    for field, value in update_data.items():
        setattr(receipt, field, value)

    receipt.edited = True
    db.commit()
    db.refresh(receipt)
    return _enrich_receipt_response(receipt)


@router.delete("/receipts/{receipt_id}")
def delete_receipt(receipt_id: int, db: Session = Depends(get_db)):
    receipt = db.query(Receipt).filter(Receipt.id == receipt_id).first()
    if not receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")

    filepath = os.path.join(UPLOAD_DIR, receipt.image_path)
    if os.path.exists(filepath):
        os.remove(filepath)

    db.delete(receipt)
    db.commit()
    return {"message": "Receipt deleted"}
