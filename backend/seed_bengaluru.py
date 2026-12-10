import sqlite3
from datetime import datetime, timedelta
import random

DB_PATH = "diya_streetlights.db"

SUB_DIVISIONS = [
    ("Jayanagar 4th Block & Cool Joint Circle", 12.9299, 77.5838),
    ("Jayanagar 9th Block & East End Main Road", 12.9182, 77.5931),
    ("JP Nagar 2nd Phase & 24th Main Road", 12.9096, 77.5866),
    ("Banashankari 2nd Stage & Monotype Road", 12.9255, 77.5672),
    ("Indiranagar 100 Feet Road & CMH Road", 12.9784, 77.6408),
    ("HAL 2nd Stage & 12th Main", 12.9716, 77.6387),
    ("Domlur Layout & Inner Ring Road", 12.9609, 77.6387),
    ("Ulsoor Lake & Cambridge Layout", 12.9776, 77.6246),
    ("Koramangala 4th Block & Sony World Junction", 12.9352, 77.6245),
    ("Koramangala 8th Block & Forum Nexus Road", 12.9345, 77.6112),
    ("BTM Layout 2nd Stage & Udupi Garden Signal", 12.9166, 77.6101),
    ("Madiwala Market & Hosur Main Road", 12.9226, 77.6174),
    ("Malleshwaram 8th Cross & Sampige Road", 13.0031, 77.5712),
    ("Malleshwaram 18th Cross & Margosa Road", 13.0086, 77.5689),
    ("Sadashivanagar & Sankey Tank Bund Road", 13.0075, 77.5778),
    ("Seshadripuram & Platform Road", 12.9918, 77.5752),
    ("Rajajinagar 1st Block & Dr. Rajkumar Road", 12.9982, 77.5530),
    ("Basaveshwaranagar & 8th Main Road", 12.9896, 77.5418),
    ("Mahalakshmi Layout & Chord Road", 13.0094, 77.5449),
    ("ITPL Main Road & Hope Farm Junction", 12.9850, 77.7490),
    ("Brookefield & Kundalahalli Gate", 12.9662, 77.7168),
    ("Marathahalli Bridge & Outer Ring Road", 12.9592, 77.6974),
    ("Varthur Main Road & Kadugodi", 12.9964, 77.7614),
    ("Yelahanka New Town & 16th A Cross", 13.0977, 77.5812),
    ("Yelahanka Old Town & BB Road", 13.1007, 77.5963),
    ("Sahakarnagar & Kodigehalli Gate", 13.0623, 77.5871),
    ("Channasandra & RNSIT Campus Main Road", 12.9022, 77.5186),
    ("RR Nagar Arch & Jawaharlal Nehru Road", 12.9279, 77.5194),
    ("Kengeri Satellite Town & Mysore Road", 12.9177, 77.4833),
    ("Uttarahalli Main Road & Turahalli Junction", 12.9068, 77.5412),
    ("HSR Sector 1 & 27th Main Road", 12.9121, 77.6446),
    ("HSR Sector 2 & Parangipalya Main Road", 12.9081, 77.6476),
    ("Agara Junction & Sarjapur Outer Ring Road", 12.9237, 77.6518),
    ("Vijayanagar 1st Stage & Chord Road Service Lane", 12.9719, 77.5331),
    ("Chandra Layout & 80 Feet Road", 12.9585, 77.5269),
    ("Attiguppe & RPC Layout Main Road", 12.9634, 77.5356),
]

TEMPLATES = [
    ("HIGH", "PENDING", "High-mast LED completely dark outside government school & pedestrian crossing; exposed feeder box.", "Government High School Gate"),
    ("MODERATE", "PENDING", "Single sodium-vapor street lamp flickering intermittently along residential cross road.", "Near Ward Bus Shelter"),
    ("HIGH", "ASSIGNED", "Sparking overhead service cable and tilted pole near primary health clinic entrance.", "Primary Health Center"),
    ("MODERATE", "RESOLVED", "Dim luminaire replaced with 90W LED fitting after evening voltage drop.", "Main Circle Signal"),
]

CITIZENS = [
    ("Ramesh Kumar", "+919845011223"),
    ("Ananya Rao", "+919900122334"),
    ("Suresh Gowda", "+919741233445"),
    ("Divya Sharma", "+919611344556"),
]

TECHS = ["Mohitha", "madhura", "kusuma r", "kavya m"]


def seed():
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    cur.execute("SELECT name FROM sqlite_master WHERE type='table' AND name='complaints'")
    if not cur.fetchone():
        print("Table 'complaints' not found. Start FastAPI once first, then run this script.")
        conn.close()
        return

    cur.execute("PRAGMA table_info(complaints)")
    cols = {row[1] for row in cur.fetchall()}

    now = datetime.now()
    inserted = 0

    for idx, (area, base_lat, base_lng) in enumerate(SUB_DIVISIONS):
        # 3 complaints per sub-division (2 active + 1 resolved/assigned)
        chosen = [
            TEMPLATES[0],
            TEMPLATES[1],
            TEMPLATES[2] if idx % 2 == 0 else TEMPLATES[3],
        ]
        for j, (priority, status, desc, landmark) in enumerate(chosen):
            lat = round(base_lat + random.uniform(-0.0025, 0.0025), 6)
            lng = round(base_lng + random.uniform(-0.0025, 0.0025), 6)
            citizen_name, citizen_contact = CITIZENS[(idx + j) % len(CITIZENS)]
            tech = TECHS[(idx + j) % len(TECHS)] if status in ("ASSIGNED", "RESOLVED") else None
            created_at = (now - timedelta(hours=(idx * 2 + j * 3))).isoformat(timespec="seconds")

            row_data = {
                "area": area,
                "latitude": lat,
                "longitude": lng,
                "description": desc,
                "landmark": landmark,
                "priority": priority,
                "status": status,
                "citizen_name": citizen_name,
                "citizen_contact": citizen_contact,
                "assigned_technician": tech,
                "is_duplicate": 0,
                "duplicate_of_id": None,
                "created_at": created_at,
                "updated_at": created_at,
            }

            valid_keys = [k for k in row_data if k in cols]
            placeholders = ", ".join(["?"] * len(valid_keys))
            col_names = ", ".join(valid_keys)
            cur.execute(
                f"INSERT INTO complaints ({col_names}) VALUES ({placeholders})",
                [row_data[k] for k in valid_keys],
            )
            inserted += 1

    conn.commit()
    conn.close()
    print(f"Successfully seeded {inserted} Bengaluru BESCOM street light records across {len(SUB_DIVISIONS)} sub-divisions!")


if __name__ == "__main__":
    seed()