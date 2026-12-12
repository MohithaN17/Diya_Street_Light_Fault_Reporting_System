import json
import os
import shutil
from datetime import datetime
from typing import List, Optional
from fastapi import FastAPI, File, Form, HTTPException, Query, UploadFile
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
    ai_merge_suggestion = Column(String, nullable=True)
    merged_count = Column(Integer, default=1)
    merged_reporters = Column(String, default="[]")
    is_verified_merged = Column(Boolean, default=False)
    status = Column(String, default="PENDING")
    assigned_technician = Column(String, nullable=True)
    technician_phone = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class Notification(Base):
    __tablename__ = "notifications"
    id = Column(Integer, primary_key=True, index=True)
    complaint_id = Column(Integer, nullable=False)
    area = Column(String, nullable=False)
    title = Column(String, nullable=False)
    message = Column(String, nullable=False)
    alert_type = Column(String, default="NEW_COMPLAINT")  # NEW_COMPLAINT | AI_DUPLICATE | RECASE
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow)


Base.metadata.create_all(bind=engine)

app = FastAPI(title="Diya Street Light Fault Reporting API")


@app.on_event("startup")
def _auto_seed_on_empty_db():
    db = SessionLocal()
    try:
        has_new_seed = (
            db.query(Complaint)
            .filter(Complaint.area == "Jayanagar 4th Block & Cool Joint Circle")
            .first()
        )
        if not has_new_seed:
            db.query(Notification).delete()
            db.query(Complaint).delete()
            db.commit()
            from seed_bengaluru import seed
            seed()
    finally:
        db.close()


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


class VerifyMergeRequest(BaseModel):
    duplicate_ids: List[int]


def _log_notification(db, complaint_id: int, area: str, title: str, message: str, alert_type: str = "NEW_COMPLAINT"):
    notif = Notification(
        complaint_id=complaint_id,
        area=area,
        title=title,
        message=message,
        alert_type=alert_type,
        is_read=False,
    )
    db.add(notif)


def _sync_merged_children(db, primary_case: Complaint):
    """Propagate status & assigned technician from the unified primary ticket to every merged citizen ticket."""
    children = (
        db.query(Complaint)
        .filter(
            Complaint.duplicate_of_id == primary_case.id,
            Complaint.is_verified_merged == True,
        )
        .all()
    )
    for child in children:
        child.status = primary_case.status
        child.assigned_technician = primary_case.assigned_technician
        child.technician_phone = primary_case.technician_phone
    return children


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

        open_cases = (
            db.query(Complaint)
            .filter(Complaint.status != "CLOSED", Complaint.is_verified_merged == False)
            .all()
        )
        area_count = sum(1 for c in open_cases if c.area.lower() == area.lower())

        priority = classify_priority(area, description, area_count)
        is_dup, dup_id = detect_duplicate(latitude, longitude, description, open_cases)

        ai_suggestion = None
        if is_dup and dup_id:
            related_count = (
                db.query(Complaint)
                .filter(
                    (Complaint.id == dup_id) | (Complaint.duplicate_of_id == dup_id),
                    Complaint.status != "CLOSED",
                )
                .count()
            ) + 1
            ai_suggestion = (
                f"AI Match: Probably these {related_count} reports belong to the same streetlight "
                f"near Ticket #{dup_id}. Officer verification required to merge."
            )

        initial_reporters = json.dumps([
            {
                "name": citizen_name,
                "contact": citizen_contact,
                "time": datetime.utcnow().strftime("%H:%M"),
            }
        ])

        new_case = Complaint(
            citizen_name=citizen_name,
            citizen_contact=citizen_contact,
            area=area,
            latitude=latitude,
            longitude=longitude,
            description=description,
            photo_url=photo_url,
            priority="HIGH" if is_dup else priority,
            is_duplicate=is_dup,
            duplicate_of_id=dup_id,
            ai_merge_suggestion=ai_suggestion,
            merged_count=1,
            merged_reporters=initial_reporters,
            is_verified_merged=False,
            status="PENDING",
        )
        db.add(new_case)
        db.commit()
        db.refresh(new_case)

        if is_dup and dup_id:
            primary_case = db.query(Complaint).filter(Complaint.id == dup_id).first()
            if primary_case:
                cluster_total = (
                    db.query(Complaint)
                    .filter(
                        (Complaint.id == dup_id) | (Complaint.duplicate_of_id == dup_id),
                        Complaint.status != "CLOSED",
                    )
                    .count()
                )
                primary_case.ai_merge_suggestion = (
                    f"AI Match: Probably these {cluster_total} reports at {area} belong to the same "
                    f"streetlight. Verify & merge into Ticket #{dup_id}."
                )
            _log_notification(
                db,
                complaint_id=new_case.id,
                area=area,
                title=f"AI Duplicate Alert • {area}",
                message=f"New report #{new_case.id} by {citizen_name} matches Ticket #{dup_id}. AI suggests verifying & merging.",
                alert_type="AI_DUPLICATE",
            )
        else:
            _log_notification(
                db,
                complaint_id=new_case.id,
                area=area,
                title=f"New Complaint #{new_case.id} • {area}",
                message=f"{citizen_name} reported: {description[:60]}",
                alert_type="NEW_COMPLAINT",
            )

        db.commit()
        db.refresh(new_case)
        return new_case
    finally:
        db.close()


@app.get("/api/complaints")
def get_all_complaints(area: Optional[str] = Query(None)):
    db = SessionLocal()
    try:
        query = db.query(Complaint).filter(Complaint.is_verified_merged == False)
        if area and area.lower() not in ("all", "all bengaluru", "all bengaluru (bescom zones)"):
            query = query.filter(Complaint.area.ilike(f"%{area}%"))
        return query.order_by(Complaint.created_at.desc()).all()
    finally:
        db.close()


@app.get("/api/complaints/user/{citizen_contact}")
def get_user_complaints(citizen_contact: str):
    db = SessionLocal()
    try:
        user_cases = (
            db.query(Complaint)
            .filter(Complaint.citizen_contact == citizen_contact)
            .order_by(Complaint.created_at.desc())
            .all()
        )
        # Ensure any merged child ticket reflects the live status & technician of its primary ticket
        for c in user_cases:
            if c.is_verified_merged and c.duplicate_of_id:
                parent = db.query(Complaint).filter(Complaint.id == c.duplicate_of_id).first()
                if parent:
                    c.status = parent.status
                    c.assigned_technician = parent.assigned_technician
                    c.technician_phone = parent.technician_phone
        return user_cases
    finally:
        db.close()


@app.get("/api/notifications")
def get_notifications(area: Optional[str] = Query(None)):
    db = SessionLocal()
    try:
        query = db.query(Notification)
        if area and area.lower() not in ("all", "all bengaluru", "all bengaluru (bescom zones)"):
            query = query.filter(Notification.area.ilike(f"%{area}%"))
        return query.order_by(Notification.created_at.desc()).limit(30).all()
    finally:
        db.close()


@app.post("/api/notifications/mark-read")
def mark_notifications_read(area: Optional[str] = Query(None)):
    db = SessionLocal()
    try:
        query = db.query(Notification).filter(Notification.is_read == False)
        if area and area.lower() not in ("all", "all bengaluru", "all bengaluru (bescom zones)"):
            query = query.filter(Notification.area.ilike(f"%{area}%"))
        for n in query.all():
            n.is_read = True
        db.commit()
        return {"status": "ok"}
    finally:
        db.close()


@app.post("/api/complaints/{primary_id}/verify-merge")
def verify_and_merge_cluster(primary_id: int, req: VerifyMergeRequest):
    db = SessionLocal()
    try:
        primary = db.query(Complaint).filter(Complaint.id == primary_id).first()
        if not primary:
            raise HTTPException(status_code=404, detail="Primary ticket not found")

        try:
            reporters = json.loads(primary.merged_reporters or "[]")
        except Exception:
            reporters = [{"name": primary.citizen_name, "contact": primary.citizen_contact}]

        selected_set = set(req.duplicate_ids)
        merged_now = 0
        for dup_id in req.duplicate_ids:
            if dup_id == primary_id:
                continue
            dup_case = db.query(Complaint).filter(Complaint.id == dup_id).first()
            if dup_case and not dup_case.is_verified_merged:
                reporters.append({
                    "name": dup_case.citizen_name,
                    "contact": dup_case.citizen_contact,
                    "ticket_id": dup_case.id,
                    "time": dup_case.created_at.strftime("%H:%M") if dup_case.created_at else "",
                })
                dup_case.is_verified_merged = True
                dup_case.duplicate_of_id = primary_id
                dup_case.status = primary.status
                dup_case.assigned_technician = primary.assigned_technician
                dup_case.technician_phone = primary.technician_phone
                merged_now += 1

        # Any unselected sibling tickets remain independent open tickets
        unselected_siblings = (
            db.query(Complaint)
            .filter(
                Complaint.duplicate_of_id == primary_id,
                Complaint.is_verified_merged == False,
                Complaint.status != "CLOSED",
            )
            .all()
        )
        for sib in unselected_siblings:
            if sib.id not in selected_set:
                sib.is_duplicate = False
                sib.duplicate_of_id = None
                sib.ai_merge_suggestion = None

        primary.merged_count = (primary.merged_count or 1) + merged_now
        primary.merged_reporters = json.dumps(reporters)
        primary.priority = "HIGH"
        primary.ai_merge_suggestion = None
        primary.is_duplicate = False
        db.commit()
        db.refresh(primary)
        return primary
    finally:
        db.close()


@app.get("/api/analytics/areas")
def get_area_analytics():
    db = SessionLocal()
    try:
        cases = db.query(Complaint).filter(Complaint.is_verified_merged == False).all()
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
        _sync_merged_children(db, case)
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
        children = _sync_merged_children(db, case)
        db.commit()
        db.refresh(case)

        # Notify primary citizen + all merged citizens via SMS
        contacts = {case.citizen_contact}
        for child in children:
            if child.citizen_contact:
                contacts.add(child.citizen_contact)
        for phone in contacts:
            if phone and any(ch.isdigit() for ch in phone):
                send_real_sms(
                    phone,
                    f"BESCOM DIYA: Streetlight issue at {case.area} (Ticket #{case.id}) is RESOLVED. Thank you!",
                )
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
        children = _sync_merged_children(db, case)
        db.commit()
        db.refresh(case)

        contacts = {case.citizen_contact}
        for child in children:
            if child.citizen_contact:
                contacts.add(child.citizen_contact)
        for phone in contacts:
            if phone and any(ch.isdigit() for ch in phone):
                send_real_sms(
                    phone,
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
        target = case
        if case.is_verified_merged and case.duplicate_of_id:
            parent = db.query(Complaint).filter(Complaint.id == case.duplicate_of_id).first()
            if parent:
                target = parent

        target.status = "RE-OPENED"
        target.priority = "HIGH"
        _sync_merged_children(db, target)
        _log_notification(
            db,
            complaint_id=target.id,
            area=target.area,
            title=f"Re-Case Escalation #{target.id} • {target.area}",
            message=f"{case.citizen_name} re-opened Ticket #{target.id}: issue unresolved.",
            alert_type="RECASE",
        )
        db.commit()
        db.refresh(target)
        return target
    finally:
        db.close()