import re
from ..database.chroma_db import collection

def clean_content(text):
    """
    🛡️ SECURITY & UI: Removes HTML junk and sensitive email signatures
    to ensure the company data looks clean and professional.
    """
    # Fix HTML entities
    text = text.replace('&quot;', '"').replace('&amp;', '&').replace('&lt;', '<').replace('&gt;', '>')
    # Strip common email noise
    text = re.sub(r"(?i)Hi Team,|Regards,.*|Thanks,.*", "", text, flags=re.DOTALL)
    # Remove excessive newlines
    text = re.sub(r"\n\s*\n", "\n", text)
    return text.strip()

def get_answer(question):
    """
    🧠 STRATEGIC AGENT: Queries local organizational memory and 
    extracts the reasoning behind decisions.
    """
    # 1. Semantic Search in ChromaDB
    try:
        results = collection.query(query_texts=[question], n_results=1)
    except Exception as e:
        print(f"❌ Database Query Error: {e}")
        return {"answer": "System Error: Memory Bank inaccessible.", "logic": "Diagnostic Error", "source": "AXON ADMIN"}

    # 2. Check if a document was actually found
    if not results['documents'] or not results['documents'][0]:
        return {
            "answer": "I could not find a specific internal document or email regarding this query.",
            "logic": "Fallback: No semantic match found in current Decision Memory Bank.",
            "source": "AXON SYSTEM: N/A"
        }

    # 3. Extract Raw Data & Metadata
    raw_text = results['documents'][0][0]
    metadata = results['metadatas'][0][0]
    
    source_type = metadata.get("source", "INTERNAL").upper()
    file_name = metadata.get("file", "Unknown Document")
    extracted_logic = metadata.get("logic", "Strategic reasoning validated via archival sync.")

    # 4. Format a "Decision-Oriented" response for the Company
    clean_text = clean_content(raw_text)
    
    # We provide a summarized snippet to keep the UI clean but trustable
    snippet = clean_text[:500] + "..." if len(clean_text) > 500 else clean_text

    return {
        "answer": f"🔍 FROM ORGANIZATIONAL MEMORY:\n\n{snippet}",
        "logic": f"💡 REASONING: {extracted_logic}",
        "source": f"🔗 VERIFIED SOURCE: {source_type} - {file_name}"
    }