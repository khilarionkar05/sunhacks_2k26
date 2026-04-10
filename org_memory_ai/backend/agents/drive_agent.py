import io
import os
import uuid
from datetime import datetime
from googleapiclient.discovery import build
from googleapiclient.http import MediaIoBaseDownload
from .ingestion_agent import get_gmail_service # Re-use your existing auth logic
import fitz  # PyMuPDF

def get_drive_service():
    # We re-use the same credentials logic from your Gmail agent
    return build('drive', 'v3', credentials=get_gmail_service()._http.credentials)

def sync_drive_pdfs():
    service = get_drive_service()
    
    # Search for PDFs modified in the last 24 hours (or just all PDFs for testing)
    query = "mimeType = 'application/pdf' and trashed = false"
    results = service.files().list(q=query, fields="files(id, name, modifiedTime)").execute()
    items = results.get('files', [])

    if not items:
        print("☁️ No new PDFs found in Drive.")
        return

    for item in items:
        file_id = item['id']
        file_name = item['name']
        
        print(f"📥 Downloading from Drive: {file_name}...")
        
        # Download the file into memory
        request = service.files().get_media(fileId=file_id)
        fh = io.BytesIO()
        downloader = MediaIoBaseDownload(fh, request)
        done = False
        while done is False:
            status, done = downloader.next_chunk()
        
        # Extract text using PyMuPDF (fitz)
        fh.seek(0)
        doc = fitz.open(stream=fh.read(), filetype="pdf")
        text = ""
        for page in doc:
            text += page.get_text()
        
        # Only store if it contains text
        if text.strip():
            from ..database.chroma_db import collection
            collection.add(
                documents=[text],
                metadatas=[{"source": "google_drive", "file": file_name, "date": str(datetime.now())}],
                ids=[str(uuid.uuid4())]
            )
            print(f"✅ Drive PDF Ingested: {file_name}")