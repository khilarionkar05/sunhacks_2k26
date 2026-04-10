import os
import chromadb

DB_PATH = r"C:\SUNHACKS_2K26\sunhacks_2k26\chroma_storage"

if not os.path.exists(DB_PATH):
    os.makedirs(DB_PATH)

client = chromadb.PersistentClient(path=DB_PATH)
collection = client.get_or_create_collection(name="axon_memory")

print(f"✅ ChromaDB Initialized at: {DB_PATH}")