import os
from typing import List

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Report, Receipt
from ..schemas import ReportCreate, ReportUpdate, ReportResponse
from ..services.pdf_export import generate_pdf
from ..services.excel_export import generate_excel
from ..services.csv_export import generate_csv

router = APIRouter()


@router.post("/reports", response_model=ReportResponse)
def create_report(report: ReportCreate, db: Session = Depends(get_db)):
    db_report = Report(title=report.title, status=report.status)
    db.add(db_report)
    db.commit()
    db.refresh(db_report)
    return db_report


@router.get("/reports", response_model=List[ReportResponse])
def list_reports(db: Session = Depends(get_db)):
    reports = db.query(Report).order_by(Report.created_at.desc()).all()
    # Recalculate totals
    for report in reports:
        report.total_amount = sum(r.amount or 0 for r in report.receipts)
    db.commit()
    return reports


@router.get("/reports/{report_id}", response_model=ReportResponse)
def get_report(report_id: int, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
    report.total_amount = sum(r.amount or 0 for r in report.receipts)
    db.commit()
    return report


@router.put("/reports/{report_id}", response_model=ReportResponse)
def update_report(report_id: int, data: ReportUpdate, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")

    update_data = data.dict(exclude_unset=True)
    for field, value in update_data.items():
        setattr(report, field, value)

    db.commit()
    db.refresh(report)
    return report


@router.get("/reports/{report_id}/export/pdf")
def export_pdf(report_id: int, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
    if not report.receipts:
        raise HTTPException(status_code=400, detail="Report has no receipts")

    filepath = generate_pdf(report, report.receipts)
    return FileResponse(
        filepath,
        media_type="application/pdf",
        filename=os.path.basename(filepath),
    )


@router.get("/reports/{report_id}/export/xlsx")
def export_excel(report_id: int, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
    if not report.receipts:
        raise HTTPException(status_code=400, detail="Report has no receipts")

    filepath = generate_excel(report, report.receipts)
    return FileResponse(
        filepath,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        filename=os.path.basename(filepath),
    )


@router.get("/reports/{report_id}/export/csv")
def export_csv(report_id: int, db: Session = Depends(get_db)):
    report = db.query(Report).filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")
    if not report.receipts:
        raise HTTPException(status_code=400, detail="Report has no receipts")

    filepath = generate_csv(report, report.receipts)
    return FileResponse(
        filepath,
        media_type="text/csv",
        filename=os.path.basename(filepath),
    )
