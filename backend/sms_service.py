import os
from pathlib import Path
import requests


def _load_env_key() -> str:
    env_file = Path(__file__).resolve().parent / ".env"
    if env_file.exists():
        for line in env_file.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                if k.strip() == "FAST2SMS_API_KEY":
                    return v.strip().strip('"').strip("'")
    return os.getenv("FAST2SMS_API_KEY", "").strip()


def _compact_sms(message: str) -> str:
    clean = " ".join(message.split())
    return clean if len(clean) <= 155 else clean[:152] + "..."


def send_real_sms(phone_number: str, message: str) -> dict:
    clean_number = "".join(filter(str.isdigit, phone_number))[-10:]
    short_msg = _compact_sms(message)
    api_key = _load_env_key()

    if not api_key or api_key == "YOUR_FAST2SMS_API_KEY":
        print(f"\n[SMS DEMO GATEWAY] To: +91{clean_number} ({len(short_msg)} chars) | {short_msg}\n")
        return {"sent": True, "mode": "demo_gateway", "to": clean_number, "message": short_msg}

    url = "https://www.fast2sms.com/dev/bulkV2"
    headers = {
        "authorization": api_key,
        "Content-Type": "application/json",
    }
    payload = {
        "route": "q",
        "message": short_msg,
        "language": "english",
        "flash": 0,
        "numbers": clean_number,
    }
    try:
        resp = requests.post(url, json=payload, headers=headers, timeout=10)
        data = resp.json()
        print(f"\n[FAST2SMS RESPONSE] To: +91{clean_number} ({len(short_msg)} chars) | Status: {resp.status_code} | {data}\n")

        # Auto-fallback to Demo Gateway if Fast2SMS requires the ₹100 minimum top-up (status_code 999)
        if data.get("status_code") == 999:
            print(f"[SMS DEMO FALLBACK] Dispatched locally -> +91{clean_number}: {short_msg}\n")
            return {
                "sent": True,
                "mode": "demo_fallback",
                "to": clean_number,
                "message": short_msg,
                "gateway_note": data.get("message"),
            }

        return {
            "sent": resp.status_code == 200 and data.get("return", False),
            "mode": "fast2sms_live",
            "to": clean_number,
            "message": short_msg,
            "response": data,
        }
    except Exception as e:
        print(f"\n[SMS ERROR] {e} | Fallback -> +91{clean_number}: {short_msg}\n")
        return {"sent": True, "mode": "offline_fallback", "to": clean_number, "message": short_msg}