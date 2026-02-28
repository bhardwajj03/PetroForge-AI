from pydantic import BaseModel
from typing import Optional, List, Dict, Any
from datetime import datetime


class LineItem(BaseModel):
    description: str
    qty: float = 1
    unit: Optional[str] = None
    price: float = 0.0


class ReceiptBase(BaseModel):
    merchant: Optional[str] = None
    amount: Optional[float] = None
    currency: str = "AED"
    date: Optional[str] = None
    category: str = "Other"
    description: Optional[str] = None
    payment_method: str = "Cash"
    status: str = "Pending"


class ReceiptUpdate(BaseModel):
    merchant: Optional[str] = None
    amount: Optional[float] = None
    currency: Optional[str] = None
    date: Optional[str] = None
    category: Optional[str] = None
    description: Optional[str] = None
    payment_method: Optional[str] = None
    status: Optional[str] = None
    items_json: Optional[str] = None
    report_id: Optional[int] = None
    edited: bool = True


class ReceiptResponse(ReceiptBase):
    id: int
    receipt_id: Optional[str] = None  # formatted as RCPxxx
    report_id: Optional[int] = None
    image_path: str
    items_json: Optional[str] = None
    ocr_engine: Optional[str] = None
    ocr_confidence: float = 0.0
    ocr_raw_text: Optional[str] = None
    created_at: datetime
    edited: bool = False
    needs_approval: bool = False
    daily_limit_warning: Optional[str] = None

    class Config:
        from_attributes = True


class ReportBase(BaseModel):
    title: str
    status: str = "draft"


class ReportCreate(ReportBase):
    pass


class ReportUpdate(BaseModel):
    title: Optional[str] = None
    status: Optional[str] = None


class ReportResponse(ReportBase):
    id: int
    created_at: datetime
    updated_at: datetime
    total_amount: float = 0.0
    receipts: List[ReceiptResponse] = []

    class Config:
        from_attributes = True


class DashboardSummary(BaseModel):
    total_spent: float
    receipt_count: int
    report_count: int
    category_breakdown: Dict[str, float]
    monthly_spending: Dict[str, float]
    payment_method_breakdown: Dict[str, float]
    status_breakdown: Dict[str, int]
