import logging
from google.cloud import vision

logger = logging.getLogger(__name__)


def extract_text_google(image_path: str) -> str:
    client = vision.ImageAnnotatorClient()

    with open(image_path, "rb") as f:
        content = f.read()

    image = vision.Image(content=content)
    response = client.text_detection(image=image)

    if response.error.message:
        raise Exception(f"Google Vision API error: {response.error.message}")

    texts = response.text_annotations
    if not texts:
        raise Exception("No text detected by Google Vision")

    return texts[0].description
