import logging

from .ocr_google import extract_text_google
from .ocr_tesseract import extract_text_tesseract
from .receipt_parser import parse_receipt_text

logger = logging.getLogger(__name__)


def process_receipt(image_path: str) -> dict:
    raw_text = None
    engine_used = None

    # Attempt 1: Google Cloud Vision
    try:
        raw_text = extract_text_google(image_path)
        engine_used = "google_vision"
        logger.info("Google Vision OCR succeeded")
    except Exception as e:
        logger.warning(f"Google Vision OCR failed: {e}")

    # Attempt 2: Tesseract fallback
    if raw_text is None:
        try:
            raw_text = extract_text_tesseract(image_path)
            engine_used = "tesseract"
            logger.info("Tesseract OCR succeeded (fallback)")
        except Exception as e:
            logger.warning(f"Tesseract OCR also failed: {e}")

    # Both failed
    if raw_text is None:
        return {
            "merchant": None,
            "amount": None,
            "date": None,
            "category": "Uncategorized",
            "ocr_engine": None,
            "ocr_confidence": 0.0,
            "ocr_raw_text": None,
            "error": "Both OCR engines failed. Please enter details manually.",
        }

    # Parse the raw text into structured fields
    parsed = parse_receipt_text(raw_text)
    parsed["ocr_engine"] = engine_used
    parsed["ocr_raw_text"] = raw_text
    return parsed
