import re
from ..database.chroma_db import collection

def clean_content(text):
    """Removes HTML junk and extra whitespace for a clean UI view."""
    text = text.replace('&quot;', '"').replace('&amp;', '&').replace('&lt;', '<').replace('&gt;', '>')
    # Remove common email headers if they exist in the snippet
    text = re.sub(r"Hi Team,|Regards,.*", "", text, flags=re.IGNORECASE | re.DOTALL)
    return text.strip()
def get_answer(question):
    # 1. Search ChromaDB
    results = collection.query(query_texts=[question], n_results=1)
    
    # 2. Check if we actually found anything
    if results['documents'] and results['documents'][0]:
        content = results['documents'][0][0]
        metadata = results['metadatas'][0][0]
        
        return {
            "answer": content,
            "logic": metadata.get("logic", "Strategic reasoning validated."),
            "source": f"{metadata.get('source', 'Unknown').upper()}: {metadata.get('file', 'N/A')}"
        }
    
    # 🔥 FALLBACK: If no internal record is found
    else:
        return {
            "answer": "I couldn't find a specific internal document regarding this query in the current Decision Memory Bank.",
            "logic": "No direct 'Because' or 'Reasoning' statement identified in indexed Gmail or PDF records.",
            "source": "AXON SYSTEM: N/A"
        }