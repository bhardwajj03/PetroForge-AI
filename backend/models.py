from sqlalchemy import Column, Integer, String, Float, DateTime, Boolean, ForeignKey, Text
from sqlalchemy.orm import relationship
from datetime import datetime

from .database import Base


class Report(Base):
    __tablename__ = "reports"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    status = Column(String, default="draft")
    total_amount = Column(Float, default=0.0)

    receipts = relationship("Receipt", back_populates="report")


class Receipt(Base):
    __tablename__ = "receipts"

    id = Column(Integer, primary_key=True, index=True)
    report_id = Column(Integer, ForeignKey("reports.id"), nullable=True)
    image_path = Column(String, nullable=False)
    merchant = Column(String, nullable=True)
    amount = Column(Float, nullable=True)
    currency = Column(String, default="AED")
    date = Column(String, nullable=True)
    category = Column(String, default="Other")
    description = Column(Text, nullable=True)
    payment_method = Column(String, default="Cash")
    status = Column(String, default="Pending")  # Pending, Approved, Reimbursed
    items_json = Column(Text, nullable=True)  # JSON string of line items
    ocr_engine = Column(String, nullable=True)
    ocr_confidence = Column(Float, default=0.0)
    ocr_raw_text = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    edited = Column(Boolean, default=False)

    report = relationship("Report", back_populates="receipts")


# Category business rules (not a DB model, used in validation)
CATEGORY_RULES = {
    "Meals & Entertainment": {
        "daily_limit": 200,
        "approval_threshold": 500,
        "keywords": ["restaurant", "cafe", "coffee", "starbucks", "kfc", "mcdonalds",
                      "subway", "pizza", "burger", "food", "dining", "lunch", "dinner",
                      "breakfast", "bakery", "deli", "chipotle", "sushi", "grill"],
    },
    "Transportation": {
        "daily_limit": 300,
        "approval_threshold": 500,
        "keywords": ["uber", "careem", "taxi", "fuel", "petrol", "gas", "parking",
                      "salik", "rta", "metro", "bus", "enoc", "adnoc", "shell",
                      "chevron", "lyft", "transit"],
    },
    "Travel": {
        "daily_limit": None,
        "approval_threshold": 1000,
        "keywords": ["emirates", "flydubai", "airline", "flight", "airport",
                      "etihad", "air", "booking", "travel"],
    },
    "Accommodation": {
        "daily_limit": None,
        "approval_threshold": 1500,
        "keywords": ["hotel", "marriott", "hilton", "hyatt", "resort", "inn",
                      "airbnb", "motel", "hostel", "ritz", "sheraton"],
    },
    "Office Supplies": {
        "daily_limit": 500,
        "approval_threshold": 1000,
        "keywords": ["paper", "ink", "printer", "stationery", "amazon", "office",
                      "staples", "depot", "supplies", "carrefour", "lulu"],
    },
    "Communication": {
        "daily_limit": None,
        "approval_threshold": 1000,
        "keywords": ["du", "etisalat", "phone", "mobile", "telecom", "internet",
                      "sim", "data", "broadband", "wifi"],
    },
    "Other": {
        "daily_limit": 200,
        "approval_threshold": 500,
        "keywords": [],
    },
}
