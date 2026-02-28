import logging
import pytesseract
from PIL import Image

logger = logging.getLogger(__name__)


def extract_text_tesseract(image_path: str) -> str:
    img = Image.open(image_path)

    # Convert to RGB if necessary (handles RGBA PNGs)
    if img.mode != "RGB":
        img = img.convert("RGB")

    text = pytesseract.image_to_string(img)

    if not text.strip():
        raise Exception("No text detected by Tesseract")

    return text
