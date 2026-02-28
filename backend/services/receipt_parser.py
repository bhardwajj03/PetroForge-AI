import re
from typing import Optional
from dateutil import parser as dateutil_parser

from ..models import CATEGORY_RULES


NOISE_WORDS = [
    "welcome to", "thank you", "thanks for", "come again",
    "have a nice", "receipt", "invoice",
]

PAYMENT_KEYWORDS = {
    "Visa": ["visa"],
    "Mastercard": ["mastercard", "master card"],
    "Amex": ["amex", "american express"],
    "Cash": ["cash"],
    "Direct Debit": ["direct debit", "debit"],
    "Apple Pay": ["apple pay"],
}


def extract_merchant(raw_text: str) -> Optional[str]:
    lines = [l.strip() for l in raw_text.strip().split("\n") if l.strip()]
    if not lines:
        return None

    for line in lines[:3]:
        clean = line.lower()
        if any(noise in clean for noise in NOISE_WORDS):
            continue
        if len(line) < 2:
            continue
        if re.match(r"^[\d\s/\-:]+$", line):
            continue
        return line[:100]
    return lines[0][:100] if lines else None


def extract_amount(raw_text: str) -> Optional[float]:
    text_upper = raw_text.upper()

    total_patterns = [
        r"(?:GRAND\s*)?TOTAL\s*[:\s]*(?:AED|[\$])?\s*(\d+[.,]\d{2})",
        r"AMOUNT\s*(?:DUE|PAID|CHARGED)?\s*[:\s]*(?:AED|[\$])?\s*(\d+[.,]\d{2})",
        r"BALANCE\s*(?:DUE)?\s*[:\s]*(?:AED|[\$])?\s*(\d+[.,]\d{2})",
    ]

    for pattern in total_patterns:
        matches = re.findall(pattern, text_upper)
        if matches:
            amount_str = matches[-1].replace(",", ".")
            try:
                return float(amount_str)
            except ValueError:
                continue

    # Look for AED amounts
    aed_amounts = re.findall(r"AED\s*(\d+[.,]\d{2})", raw_text, re.IGNORECASE)
    if aed_amounts:
        amounts = []
        for a in aed_amounts:
            try:
                amounts.append(float(a.replace(",", ".")))
            except ValueError:
                continue
        if amounts:
            return max(amounts)

    # Fallback: any currency-like amount
    all_amounts = re.findall(r"[\$]\s*(\d+[.,]\d{2})", raw_text)
    if all_amounts:
        amounts = []
        for a in all_amounts:
            try:
                amounts.append(float(a.replace(",", ".")))
            except ValueError:
                continue
        if amounts:
            return max(amounts)

    return None


def extract_date(raw_text: str) -> Optional[str]:
    date_patterns = [
        r"(\d{1,2}[/\-]\d{1,2}[/\-]\d{2,4})",
        r"(\d{4}[/\-]\d{1,2}[/\-]\d{1,2})",
        r"([A-Za-z]{3,9}\s+\d{1,2},?\s+\d{2,4})",
        r"(\d{1,2}\s+[A-Za-z]{3,9}\s+\d{2,4})",
    ]

    for pattern in date_patterns:
        match = re.search(pattern, raw_text)
        if match:
            date_str = match.group(1)
            try:
                parsed = dateutil_parser.parse(date_str, dayfirst=False)
                return parsed.strftime("%Y-%m-%d")
            except (ValueError, OverflowError):
                continue

    return None


def infer_category(merchant: Optional[str], raw_text: str) -> str:
    search_text = ((merchant or "") + " " + raw_text).lower()

    for category, rules in CATEGORY_RULES.items():
        for keyword in rules["keywords"]:
            if keyword in search_text:
                return category

    return "Other"


def infer_payment_method(raw_text: str) -> str:
    text_lower = raw_text.lower()
    for method, keywords in PAYMENT_KEYWORDS.items():
        for keyword in keywords:
            if keyword in text_lower:
                return method
    return "Cash"


def compute_confidence(merchant: Optional[str], amount: Optional[float],
                       date: Optional[str], category: str) -> float:
    score = 0.0
    if amount is not None:
        score += 0.3
    if date is not None:
        score += 0.3
    if merchant is not None:
        score += 0.2
    if category != "Other":
        score += 0.2
    return round(score, 2)


def parse_receipt_text(raw_text: str) -> dict:
    merchant = extract_merchant(raw_text)
    amount = extract_amount(raw_text)
    date = extract_date(raw_text)
    category = infer_category(merchant, raw_text)
    payment_method = infer_payment_method(raw_text)
    confidence = compute_confidence(merchant, amount, date, category)

    return {
        "merchant": merchant,
        "amount": amount,
        "date": date,
        "category": category,
        "payment_method": payment_method,
        "ocr_confidence": confidence,
    }
