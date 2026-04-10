import re

def extract_reasoning_metadata(text):
    """
    Analyzes text to extract structured decision logic.
    In a production app, you would send this 'text' to an LLM (like GPT-4 or Llama 3).
    For the hackathon, we use logic to ensure it works fast.
    """
    # Simple Logic to find the 'Who'
    stakeholders = re.findall(r"(?:Approved by|Signed by|Manager:|By:)\s*([A-Z][a-z]+(?:\s[A-Z][a-z]+)*)", text)
    
    # Simple logic to find the 'Decision'
    decision_match = re.search(r"(?:decided to|chose to|selected|approved)\s*(.*?)(?:\.|\s+because)", text, re.IGNORECASE)
    
    # Simple logic to find the 'Reason'
    reason_match = re.search(r"(?:because|due to|reasoning:|since)\s*(.*?)(?:\.|$)", text, re.IGNORECASE)

    return {
        "decision": decision_match.group(1).strip() if decision_match else "General Update",
        "reason": reason_match.group(1).strip() if reason_match else "Standard Procedure",
        "stakeholder": stakeholders[0] if stakeholders else "Team",
    }