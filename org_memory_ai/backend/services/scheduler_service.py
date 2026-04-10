import schedule
import time
import sys
from backend.agents.ingestion_agent import process_and_store
from backend.agents.drive_agent import sync_drive_pdfs

def job():
    print("\n--- 📡 NEW SCAN STARTING ---")
    try:
        # 1. Check Gmail & Local Files
        process_and_store()
        
        # 2. Check Google Drive
        sync_drive_pdfs()
        
        print("✅ Scan Cycle Complete. Next scan in 10s.")
    except Exception as e:
        print(f"❌ Scan Failed: {e}")

if __name__ == "__main__":
    print("🚀 AXON Passive Collection Service Started...")
    
    # RUN ONCE IMMEDIATELY so you don't wait 10s for the first auth check
    job() 

    # Set the 10-second timer
    schedule.every(10).seconds.do(job)

    while True:
        try:
            schedule.run_pending()
        except KeyboardInterrupt:
            print("\n🛑 Stopping Service...")
            sys.exit()
        except Exception as e:
            print(f"⚠️ Loop Error: {e}")
        
        time.sleep(1)