import os
import logging

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse

from .database import engine, Base
from .routes import receipts, reports, dashboard

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Create database tables
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="PetroForge AI API",
    description="AI-powered receipt scanning and expense report management",
    version="1.0.0",
)

# CORS — allow all origins for development
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Serve uploaded receipt images as static files
UPLOAD_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=UPLOAD_DIR), name="uploads")

# Include API routers
app.include_router(receipts.router, prefix="/api", tags=["Receipts"])
app.include_router(reports.router, prefix="/api", tags=["Reports"])
app.include_router(dashboard.router, prefix="/api", tags=["Dashboard"])

# Serve Flutter web app (static_web directory)
STATIC_WEB_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "static_web")
if os.path.isdir(STATIC_WEB_DIR):
    # Serve static assets (JS, CSS, fonts, icons, etc.)
    app.mount("/assets", StaticFiles(directory=os.path.join(STATIC_WEB_DIR, "assets")), name="web_assets")
    app.mount("/icons", StaticFiles(directory=os.path.join(STATIC_WEB_DIR, "icons")), name="web_icons")

    # Serve Flutter web entry point for all non-API routes
    @app.get("/{full_path:path}")
    async def serve_flutter(full_path: str):
        # Try to serve the exact file first
        file_path = os.path.join(STATIC_WEB_DIR, full_path)
        if full_path and os.path.isfile(file_path):
            return FileResponse(file_path)
        # Fallback to index.html (Flutter handles routing)
        return FileResponse(os.path.join(STATIC_WEB_DIR, "index.html"))
else:
    @app.get("/")
    def root():
        return {"message": "PetroForge AI API is running", "docs": "/docs"}
