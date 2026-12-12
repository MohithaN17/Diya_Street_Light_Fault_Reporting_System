import math
from difflib import SequenceMatcher

HIGH_PRIORITY_KEYWORDS = [
    "school", "college", "clg", "university", "rnsit",
    "factory", "factories", "industrial", "hospital",
    "outskirt", "outskirts", "highway", "dark alley", "isolated", "bus stop",
]

def haversine_meters(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    R = 6371000
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lon2 - lon1)
    a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2) ** 2
    return 2 * R * math.atan2(math.sqrt(a), math.sqrt(1 - a))

def classify_priority(area: str, description: str, existing_area_count: int) -> str:
    combined_text = f"{area} {description}".lower()
    if any(word in combined_text for word in HIGH_PRIORITY_KEYWORDS):
        return "HIGH"
    if existing_area_count >= 3:
        return "HIGH"
    return "MODERATE"

def detect_duplicate(lat: float, lon: float, description: str, open_complaints: list) -> tuple[bool, int | None]:
    for comp in open_complaints:
        dist = haversine_meters(lat, lon, comp.latitude, comp.longitude)
        text_sim = SequenceMatcher(None, description.lower(), comp.description.lower()).ratio()
        if dist <= 50 or (dist <= 150 and text_sim >= 0.55):
            return True, comp.id
    return False, None
