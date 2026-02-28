FROM python:3.11-slim

# Install system dependencies (tesseract for OCR)
RUN apt-get update && apt-get install -y --no-install-recommends \
    tesseract-ocr \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install Python dependencies
COPY backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy backend code
COPY backend/ backend/

# Create runtime directories
RUN mkdir -p backend/uploads backend/exports

# Expose port
ENV PORT=8000
EXPOSE 8000

# Run the server
CMD uvicorn backend.main:app --host 0.0.0.0 --port $PORT
