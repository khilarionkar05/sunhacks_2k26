import os
import fitz  # PyMuPDF
import uuid
import re
import requests  # NEW: Required for Socket communication
from datetime import datetime
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build
from ..database.chroma_db import collection

# STRICT ABSOLUTE PATHS
ROOT_DIR = r"C:\SUNHACKS_2K26\sunhacks_2k26"
TOKEN_PATH = os.path.join(ROOT_DIR, "token.json")
CREDS_PATH = os.path.join(ROOT_DIR, "credentials.json")
PDF_FOLDER = os.path.join(ROOT_DIR, "data", "pdfs")

SCOPES = ['https://www.googleapis.com/auth/gmail.readonly', 'https://www.googleapis.com/auth/drive.readonly']

def get_gmail_service():
    creds = None
    if os.path.exists(TOKEN_PATH):
        creds = Credentials.from_authorized_user_file(TOKEN_PATH, SCOPES)
    if not creds or not creds.valid:
        if creds and creds.expired and creds.refresh_token:
            creds.refresh(Request())
        else:
            flow = InstalledAppFlow.from_client_secrets_file(CREDS_PATH, SCOPES)
            creds = flow.run_local_server(port=0)
        with open(TOKEN_PATH, 'w') as token:
            token.write(creds.to_json())
    return build('gmail', 'v1', credentials=creds)

def extract_logic(text):
    match = re.search(r"(?:because|due to|reasoning:|logic:)\s*(.*?)(?:\.|$)", text, re.IGNORECASE)
    return match.group(1).strip() if match else "Validated via AXON Strategic Protocol."

def send_socket_notification(data_type, identifier, preview):
    """Helper function to send data to the Socket server in main.py"""
    try:
        # We send this to the FastAPI endpoint we created in main.py
        requests.post("http://localhost:8000/notify_new_data", json={
            "type": data_type,
            "id": identifier,
            "title": preview[:40] + "..." if len(preview) > 40 else preview
        }, timeout=2)
    except Exception as e:
        print(f"📡 Socket Notification Failed: {e}")

def process_and_store():
    print(f"\n--- 📡 Sync Cycle Started: {datetime.now().strftime('%H:%M:%S')} ---")
    
    # 1. GMAIL SYNC
    try:
        service = get_gmail_service()
        results = service.users().messages().list(userId='me', q='decision OR approved', maxResults=5).execute()
        for msg in results.get('messages', []):
            msg_id = f"gmail_{msg['id']}"
            if collection.get(ids=[msg_id])['ids']: continue 
            
            msg_data = service.users().messages().get(userId='me', id=msg['id']).execute()
            content = msg_data.get('snippet', "")
            
            collection.add(
                documents=[content],
                metadatas=[{"source": "gmail", "file": f"Mail_{msg['id']}", "logic": extract_logic(content)}],
                ids=[msg_id]
            )
            print(f"📧 Ingested NEW Gmail: {msg['id']}")
            
            # 🔥 SOCKET TRIGGER
            send_socket_notification("Gmail", msg['id'], content)

    except Exception as e:
        print(f"⚠️ Gmail Error: {e}")

    # 2. LOCAL PDF SYNC
    if not os.path.exists(PDF_FOLDER):
        os.makedirs(PDF_FOLDER)
    
    for filename in os.listdir(PDF_FOLDER):
        if not filename.endswith(".pdf"): continue
        file_id = f"pdf_{filename}"
        if collection.get(ids=[file_id])['ids']: continue 
        
        try:
            doc = fitz.open(os.path.join(PDF_FOLDER, filename))
            text = "".join([page.get_text() for page in doc])
            if text.strip():
                collection.add(
                    documents=[text],
                    metadatas=[{"source": "pdf", "file": filename, "logic": extract_logic(text)}],
                    ids=[file_id]
                )
                print(f"📄 Ingested NEW PDF: {filename}")
                
                # 🔥 SOCKET TRIGGER
                send_socket_notification("PDF Document", filename, text[:50])

        except Exception as e:
            print(f"❌ PDF Error {filename}: {e}")

    print("✅ Sync Cycle Complete.")
import os
import fitz  # PyMuPDF
import uuid
import re
import requests  # NEW: Required for Socket communication
from datetime import datetime
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build
from ..database.chroma_db import collection

# STRICT ABSOLUTE PATHS
ROOT_DIR = r"C:\SUNHACKS_2K26\sunhacks_2k26"
TOKEN_PATH = os.path.join(ROOT_DIR, "token.json")
CREDS_PATH = os.path.join(ROOT_DIR, "credentials.json")
PDF_FOLDER = os.path.join(ROOT_DIR, "data", "pdfs")

SCOPES = ['https://www.googleapis.com/auth/gmail.readonly', 'https://www.googleapis.com/auth/drive.readonly']

def get_gmail_service():
    creds = None
    if os.path.exists(TOKEN_PATH):
        creds = Credentials.from_authorized_user_file(TOKEN_PATH, SCOPES)
    if not creds or not creds.valid:
        if creds and creds.expired and creds.refresh_token:
            creds.refresh(Request())
        else:
            flow = InstalledAppFlow.from_client_secrets_file(CREDS_PATH, SCOPES)
            creds = flow.run_local_server(port=0)
        with open(TOKEN_PATH, 'w') as token:
            token.write(creds.to_json())
    return build('gmail', 'v1', credentials=creds)

def extract_logic(text):
    match = re.search(r"(?:because|due to|reasoning:|logic:)\s*(.*?)(?:\.|$)", text, re.IGNORECASE)
    return match.group(1).strip() if match else "Validated via AXON Strategic Protocol."

def send_socket_notification(data_type, identifier, preview):
    """Helper function to send data to the Socket server in main.py"""
    try:
        # We send this to the FastAPI endpoint we created in main.py
        requests.post("http://localhost:8000/notify_new_data", json={
            "type": data_type,
            "id": identifier,
            "title": preview[:40] + "..." if len(preview) > 40 else preview
        }, timeout=2)
    except Exception as e:
        print(f"📡 Socket Notification Failed: {e}")

def process_and_store():
    print(f"\n--- 📡 Sync Cycle Started: {datetime.now().strftime('%H:%M:%S')} ---")
    
    # 1. GMAIL SYNC
    try:
        service = get_gmail_service()
        results = service.users().messages().list(userId='me', q='decision OR approved', maxResults=5).execute()
        for msg in results.get('messages', []):
            msg_id = f"gmail_{msg['id']}"
            if collection.get(ids=[msg_id])['ids']: continue 
            
            msg_data = service.users().messages().get(userId='me', id=msg['id']).execute()
            content = msg_data.get('snippet', "")
            
            collection.add(
                documents=[content],
                metadatas=[{"source": "gmail", "file": f"Mail_{msg['id']}", "logic": extract_logic(content)}],
                ids=[msg_id]
            )
            print(f"📧 Ingested NEW Gmail: {msg['id']}")
            
            # 🔥 SOCKET TRIGGER
            send_socket_notification("Gmail", msg['id'], content)

    except Exception as e:
        print(f"⚠️ Gmail Error: {e}")

    # 2. LOCAL PDF SYNC
    if not os.path.exists(PDF_FOLDER):
        os.makedirs(PDF_FOLDER)
    
    for filename in os.listdir(PDF_FOLDER):
        if not filename.endswith(".pdf"): continue
        file_id = f"pdf_{filename}"
        if collection.get(ids=[file_id])['ids']: continue 
        
        try:
            doc = fitz.open(os.path.join(PDF_FOLDER, filename))
            text = "".join([page.get_text() for page in doc])
            if text.strip():
                collection.add(
                    documents=[text],
                    metadatas=[{"source": "pdf", "file": filename, "logic": extract_logic(text)}],
                    ids=[file_id]
                )
                print(f"📄 Ingested NEW PDF: {filename}")
                
                # 🔥 SOCKET TRIGGER
                send_socket_notification("PDF Document", filename, text[:50])

        except Exception as e:
            print(f"❌ PDF Error {filename}: {e}")

    print("✅ Sync Cycle Complete.")