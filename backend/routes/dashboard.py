from collections import defaultdict

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Receipt, Report
from ..schemas import DashboardSummary

router = APIRouter()


@router.get("/dashboard/summary", response_model=DashboardSummary)
def get_summary(db: Session = Depends(get_db)):
    all_receipts = db.query(Receipt).all()
    approved_receipts = [r for r in all_receipts if r.status == "Approved"]
    reports = db.query(Report).all()

    # Totals only count Approved receipts
    total_spent = sum(r.amount or 0 for r in approved_receipts)

    category_breakdown = defaultdict(float)
    for r in approved_receipts:
        category_breakdown[r.category or "Other"] += (r.amount or 0)

    monthly_spending = defaultdict(float)
    for r in approved_receipts:
        if r.date:
            try:
                month_key = r.date[:7]
                monthly_spending[month_key] += (r.amount or 0)
            except Exception:
                pass

    payment_method_breakdown = defaultdict(float)
    for r in approved_receipts:
        payment_method_breakdown[r.payment_method or "Cash"] += (r.amount or 0)

    # Status breakdown counts ALL receipts (so user sees Draft/Approved counts)
    status_breakdown = defaultdict(int)
    for r in all_receipts:
        status_breakdown[r.status or "Pending"] += 1

    return DashboardSummary(
        total_spent=total_spent,
        receipt_count=len(all_receipts),
        report_count=len(reports),
        category_breakdown=dict(category_breakdown),
        monthly_spending=dict(monthly_spending),
        payment_method_breakdown=dict(payment_method_breakdown),
        status_breakdown=dict(status_breakdown),
    )
