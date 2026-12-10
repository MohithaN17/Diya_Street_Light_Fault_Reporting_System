import os
import shutil
from datetime import datetime
from typing import Optional
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from sqlalchemy import Boolean, Column, DateTime, Float, Integer, String, create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

from ai_engine import classify_priority, detect_duplicate
from sms_service import send_real_sms

DATABASE_URL = "sqlite:///./diya_streetlights.db"
engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

class Complaint(Base):
    __tablename__ = "complaints"
    id = Column(Integer, primary_key=True, index=True)
    citizen_name = Column(String, nullable=False)
    citizen_contact = Column(String, nullable=False)
    area = Column(String, default="Bengaluru Zone")
    latitude = Column(Float, nullable=False)
    longitude = Column(Float, nullable=False)
    description = Column(String, nullable=False)
    photo_url = Column(String, nullable=True)
    priority = Column(String, default="MODERATE")
    is_duplicate = Column(Boolean, default=False)
    duplicate_of_id = Column(Integer, nullable=True)
    status = Column(String, default="PENDING")
    assigned_technician = Column(String, nullable=True)
    technician_phone = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

Base.metadata.create_all(bind=engine)

app = FastAPI(title="Diya Street Light Fault Reporting API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

os.makedirs("uploads", exist_ok=True)
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

class DispatchRequest(BaseModel):
    technician_name: str
    technician_phone: str
    message: Optional[str] = None

@app.get("/")
def health_check():
    return {"status": "online", "service": "Diya Street Light Fault Reporting API"}

@app.post("/api/complaints")
async def create_complaint(
    citizen_name: str = Form(...),
    citizen_contact: str = Form(...),
    latitude: float = Form(...),
    longitude: float = Form(...),
    description: str = Form(...),
    area: str = Form("Bengaluru Zone"),
    photo: Optional[UploadFile] = File(None),
):
    db = SessionLocal()
    try:
        photo_url = None
        if photo and photo.filename:
            filename = f"{int(datetime.utcnow().timestamp())}_{photo.filename}"
            filepath = os.path.join("uploads", filename)
            with open(filepath, "wb") as buffer:
                shutil.copyfileobj(photo.file, buffer)
            photo_url = f"/uploads/{filename}"

        open_cases = db.query(Complaint).filter(Complaint.status != "CLOSED").all()
        area_count = sum(1 for c in open_cases if c.area.lower() == area.lower())

        priority = classify_priority(area, description, area_count)
        is_dup, dup_id = detect_duplicate(latitude, longitude, description, open_cases)

        new_case = Complaint(
            citizen_name=citizen_name,
            citizen_contact=citizen_contact,
            area=area,
            latitude=latitude,
            longitude=longitude,
            description=description,
            photo_url=photo_url,
            priority=priority,
            is_duplicate=is_dup,
            duplicate_of_id=dup_id,
            status="PENDING",
        )
        db.add(new_case)
        db.commit()
        db.refresh(new_case)
        return new_case
    finally:
        db.close()

@app.get("/api/complaints")
def get_all_complaints():
    db = SessionLocal()
    try:
        return db.query(Complaint).order_by(Complaint.created_at.desc()).all()
    finally:
        db.close()

@app.get("/api/complaints/user/{citizen_contact}")
def get_user_complaints(citizen_contact: str):
    db = SessionLocal()
    try:
        return (
            db.query(Complaint)
            .filter(Complaint.citizen_contact == citizen_contact)
            .order_by(Complaint.created_at.desc())
            .all()
        )
    finally:
        db.close()

@app.get("/api/analytics/areas")
def get_area_analytics():
    db = SessionLocal()
    try:
        cases = db.query(Complaint).all()
        summary = {}
        for c in cases:
            if c.area not in summary:
                summary[c.area] = {
                    "area": c.area,
                    "total_cases": 0,
                    "high_priority_cases": 0,
                    "moderate_priority_cases": 0,
                }
            summary[c.area]["total_cases"] += 1
            if c.priority == "HIGH":
                summary[c.area]["high_priority_cases"] += 1
            else:
                summary[c.area]["moderate_priority_cases"] += 1
        return list(summary.values())
    finally:
        db.close()

@app.post("/api/complaints/{complaint_id}/dispatch")
def dispatch_technician(complaint_id: int, req: DispatchRequest):
    db = SessionLocal()
    try:
        case = db.query(Complaint).filter(Complaint.id == complaint_id).first()
        if not case:
            raise HTTPException(status_code=404, detail="Complaint not found")

        maps_link = f"https://maps.google.com/?q={case.latitude:.4f},{case.longitude:.4f}"
        short_desc = case.description[:35].strip()
        sms_body = req.message or (
            f"BESCOM DIYA #{case.id} [{case.priority}]: {short_desc} - {case.area}. {maps_link}"
        )
        sms_result = send_real_sms(req.technician_phone, sms_body)

        case.assigned_technician = req.technician_name
        case.technician_phone = req.technician_phone
        case.status = "ASSIGNED"
        db.commit()
        db.refresh(case)
        return {"complaint": case, "sms_status": sms_result}
    finally:
        db.close()

@app.post("/api/complaints/{complaint_id}/resolve")
def resolve_complaint(complaint_id: int):
    db = SessionLocal()
    try:
        case = db.query(Complaint).filter(Complaint.id == complaint_id).first()
        if not case:
            raise HTTPException(status_code=404, detail="Complaint not found")
        case.status = "RESOLVED"
        db.commit()
        db.refresh(case)
        return case
    finally:
        db.close()

@app.post("/api/complaints/{complaint_id}/close")
def close_complaint(complaint_id: int):
    db = SessionLocal()
    try:
        case = db.query(Complaint).filter(Complaint.id == complaint_id).first()
        if not case:
            raise HTTPException(status_code=404, detail="Complaint not found")
        case.status = "CLOSED"
        db.commit()
        db.refresh(case)

        if any(ch.isdigit() for ch in case.citizen_contact):
            send_real_sms(
                case.citizen_contact,
                f"BESCOM DIYA: Ticket #{case.id} ({case.area}) is RESOLVED & CLOSED. Re-open anytime in Diya app.",
            )
        return case
    finally:
        db.close()

@app.post("/api/complaints/{complaint_id}/close-duplicate")
def close_duplicate(complaint_id: int):
    db = SessionLocal()
    try:
        case = db.query(Complaint).filter(Complaint.id == complaint_id).first()
        if not case:
            raise HTTPException(status_code=404, detail="Complaint not found")
        case.status = "CLOSED"
        db.commit()
        db.refresh(case)
        return case
    finally:
        db.close()

@app.post("/api/complaints/{complaint_id}/recase")
def recase_complaint(complaint_id: int):
    db = SessionLocal()
    try:
        case = db.query(Complaint).filter(Complaint.id == complaint_id).first()
        if not case:
            raise HTTPException(status_code=404, detail="Complaint not found")
        case.status = "PENDING"
        case.priority = "HIGH"
        db.commit()
        db.refresh(case)
        return case
    finally:
        db.close()