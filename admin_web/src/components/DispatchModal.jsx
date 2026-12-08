import React, { useEffect, useMemo, useState } from "react";
import { BASE_URL } from "../config/api";
import { TECHNICIANS } from "../config/technicians";

const LIFECYCLE_STEPS = ["PENDING", "ASSIGNED", "RESOLVED", "CLOSED"];

function normalizeStatus(status) {
  const upper = (status || "PENDING").toUpperCase();
  if (upper === "REOPENED" || upper === "RE-OPENED") return "RE-OPENED";
  return LIFECYCLE_STEPS.includes(upper) ? upper : "PENDING";
}

function buildDefaultMessage(complaint, tech) {
  if (!complaint) return "";
  const lat = complaint.lat ?? complaint.latitude ?? "";
  const lng = complaint.lng ?? complaint.longitude ?? "";
  const mapsUrl =
    lat !== "" && lng !== ""
      ? `https://www.google.com/maps?q=${lat},${lng}`
      : "GPS coordinates pending";

  return [
    `[DIYA FAULT ALERT - ${complaint.id}]`,
    `Priority: ${(complaint.priority || "MODERATE").toUpperCase()}`,
    `Area: ${complaint.area || "Unknown Area"}`,
    `Landmark: ${complaint.landmark || "N/A"}`,
    `Issue: ${complaint.summary || complaint.description || "Street light fault"}`,
    `Map: ${mapsUrl}`,
    tech ? `Assigned To: ${tech.name}` : "",
  ]
    .filter(Boolean)
    .join("\n");
}

export default function DispatchModal({
  complaint,
  onClose,
  onStatusUpdated,
}) {
  const [selectedTechId, setSelectedTechId] = useState(
    TECHNICIANS[0]?.id || ""
  );
  const [message, setMessage] = useState("");
  const [status, setStatus] = useState("PENDING");
  const [assignedTech, setAssignedTech] = useState(null);
  const [loadingAction, setLoadingAction] = useState(null); // 'dispatch' | 'resolve' | 'close' | null
  const [toast, setToast] = useState(null); // { type: 'success' | 'error', title: string, detail: string }

  const selectedTech = useMemo(
    () => TECHNICIANS.find((t) => t.id === selectedTechId) || TECHNICIANS[0],
    [selectedTechId]
  );

  useEffect(() => {
    if (!complaint) return;
    const currentStatus = normalizeStatus(complaint.status);
    setStatus(currentStatus);
    setAssignedTech(
      complaint.assigned_technician ||
        (complaint.technician_name
          ? {
              name: complaint.technician_name,
              phone: complaint.technician_phone || "",
            }
          : null)
    );
    const matchingTech = TECHNICIANS.find(
      (t) =>
        t.name === complaint.technician_name ||
        t.phone === complaint.technician_phone
    );
    const initialTech = matchingTech || TECHNICIANS[0];
    if (matchingTech) setSelectedTechId(matchingTech.id);
    setMessage(buildDefaultMessage(complaint, initialTech));
    setToast(null);
  }, [complaint]);

  if (!complaint) return null;

  const lat = complaint.lat ?? complaint.latitude;
  const lng = complaint.lng ?? complaint.longitude;
  const hasCoords =
    lat !== undefined && lat !== null && lng !== undefined && lng !== null;
  const googleMapsLink = hasCoords
    ? `https://www.google.com/maps?q=${encodeURIComponent(lat)},${encodeURIComponent(lng)}`
    : null;

  const isHighPriority = (complaint.priority || "").toUpperCase() === "HIGH";

  const quickSmsHref = selectedTech?.phone
    ? `sms:${encodeURIComponent(selectedTech.phone)}?body=${encodeURIComponent(message)}`
    : "#";

  const showToast = (type, title, detail) => {
    setToast({ type, title, detail });
  };

  const handleTechnicianChange = (e) => {
    const nextId = e.target.value;
    setSelectedTechId(nextId);
    const nextTech = TECHNICIANS.find((t) => t.id === nextId);
    setMessage(buildDefaultMessage(complaint, nextTech));
  };

  async function handleDispatchSms(e) {
    e.preventDefault();
    if (!selectedTech) return;
    setLoadingAction("dispatch");
    setToast(null);

    const payload = {
      technician_name: selectedTech.name,
      technician_phone: selectedTech.phone,
      message,
    };

    try {
      const res = await fetch(
        `${BASE_URL}/api/complaints/${complaint.id}/dispatch`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        }
      );

      if (!res.ok) {
        const errText = await res.text();
        throw new Error(errText || `HTTP ${res.status}`);
      }

      setStatus("ASSIGNED");
      setAssignedTech(selectedTech);
      showToast(
        "success",
        "SMS Alert Sent & Technician Assigned",
        `Dispatched to ${selectedTech.name} (${selectedTech.phone}). Complaint #${complaint.id} is now ASSIGNED.`
      );
      onStatusUpdated?.({
        ...complaint,
        status: "ASSIGNED",
        technician_name: selectedTech.name,
        technician_phone: selectedTech.phone,
      });
    } catch (err) {
      showToast(
        "error",
        "Could Not Send SMS via Backend",
        `${err.message}. You can still use Quick Mobile SMS Fallback below during offline testing.`
      );
    } finally {
      setLoadingAction(null);
    }
  }

  async function handleResolve() {
    setLoadingAction("resolve");
    setToast(null);
    try {
      const res = await fetch(
        `${BASE_URL}/api/complaints/${complaint.id}/resolve`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
        }
      );
      if (!res.ok) {
        const errText = await res.text();
        throw new Error(errText || `HTTP ${res.status}`);
      }

      setStatus("RESOLVED");
      showToast(
        "success",
        "Marked as Resolved",
        `Repair confirmed for Complaint #${complaint.id}. Ready for citizen closure.`
      );
      onStatusUpdated?.({ ...complaint, status: "RESOLVED" });
    } catch (err) {
      showToast("error", "Failed to Mark Resolved", err.message);
    } finally {
      setLoadingAction(null);
    }
  }

  async function handleCloseCase() {
    setLoadingAction("close");
    setToast(null);
    try {
      const res = await fetch(
        `${BASE_URL}/api/complaints/${complaint.id}/close`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json" },
        }
      );
      if (!res.ok) {
        const errText = await res.text();
        throw new Error(errText || `HTTP ${res.status}`);
      }

      setStatus("CLOSED");
      showToast(
        "success",
        "Case Closed & Citizen Notified",
        `Complaint #${complaint.id} is now CLOSED and confirmation was sent to ${complaint.citizenName || "the citizen"}.`
      );
      onStatusUpdated?.({ ...complaint, status: "CLOSED" });
    } catch (err) {
      showToast("error", "Failed to Close Case", err.message);
    } finally {
      setLoadingAction(null);
    }
  }

  const activeStepIndex = LIFECYCLE_STEPS.indexOf(status);

  return (
    <div
      className="fixed inset-0 z-50 flex justify-end bg-slate-950/70 backdrop-blur-xs"
      role="dialog"
      aria-modal="true"
      aria-label={`Complaint ${complaint.id} details`}
    >
      <div className="relative flex h-full w-full max-w-2xl flex-col overflow-y-auto border-l border-slate-800 bg-slate-900 text-slate-100 shadow-2xl">
        {/* Header */}
        <div className="sticky top-0 z-10 flex items-center justify-between border-b border-slate-800 bg-slate-900/95 px-6 py-4 backdrop-blur-xs">
          <div className="flex items-center gap-3">
            <span className="rounded-md bg-slate-800 px-2.5 py-1 font-mono text-xs font-semibold text-cyan-300">
              {complaint.id}
            </span>
            <span
              className={`rounded-full px-3 py-1 text-xs font-bold tracking-wide uppercase ${
                isHighPriority
                  ? "bg-red-500/20 text-red-300 ring-1 ring-red-500/50"
                  : "bg-emerald-500/20 text-emerald-300 ring-1 ring-emerald-500/50"
              }`}
            >
              {isHighPriority ? "HIGH PRIORITY" : "MODERATE PRIORITY"}
            </span>
            <span className="rounded-full bg-cyan-500/15 px-2.5 py-0.5 text-xs font-semibold text-cyan-300">
              {status}
            </span>
          </div>

          <button
            type="button"
            onClick={onClose}
            className="rounded-lg border border-slate-700 bg-slate-800 px-3 py-1.5 text-xs font-medium text-slate-300 transition hover:bg-slate-700 hover:text-white"
          >
            Close Drawer
          </button>
        </div>

        {/* Crisp Live Demo Toast / Feedback Banner */}
        {toast && (
          <div className="mx-6 mt-4">
            <div
              className={`flex items-start justify-between gap-3 rounded-xl border p-4 shadow-lg ${
                toast.type === "success"
                  ? "border-emerald-500/50 bg-emerald-950/70 text-emerald-100"
                  : "border-rose-500/50 bg-rose-950/70 text-rose-100"
              }`}
              role="status"
            >
              <div>
                <p className="text-sm font-bold">
                  {toast.type === "success" ? "✓ " : "⚠ "}
                  {toast.title}
                </p>
                <p className="mt-1 text-xs opacity-90">{toast.detail}</p>
              </div>
              <button
                type="button"
                onClick={() => setToast(null)}
                className="text-xs font-semibold opacity-75 hover:opacity-100"
              >
                Dismiss
              </button>
            </div>
          </div>
        )}

        <div className="space-y-6 p-6">
          {/* Visual Status Timeline */}
          <section className="rounded-xl border border-slate-800 bg-slate-950/60 p-4">
            <div className="mb-3 flex items-center justify-between">
              <h3 className="text-xs font-semibold tracking-wider text-slate-400 uppercase">
                Case Lifecycle Timeline
              </h3>
              {status === "RE-OPENED" && (
                <span className="rounded-md bg-amber-500/20 px-2 py-0.5 text-xs font-semibold text-amber-300 ring-1 ring-amber-500/40">
                  Re-opened by Citizen Recase
                </span>
              )}
            </div>

            <div className="grid grid-cols-4 gap-2">
              {LIFECYCLE_STEPS.map((step, idx) => {
                const isCompleted =
                  status !== "RE-OPENED" &&
                  activeStepIndex >= 0 &&
                  idx <= activeStepIndex;
                return (
                  <div
                    key={step}
                    className={`rounded-lg border px-2.5 py-2 text-center transition ${
                      isCompleted
                        ? "border-cyan-500/50 bg-cyan-500/15 text-cyan-200"
                        : "border-slate-800 bg-slate-900/70 text-slate-500"
                    }`}
                  >
                    <div className="text-[11px] font-bold tracking-wide">
                      {step}
                    </div>
                  </div>
                );
              })}
            </div>

            {assignedTech && (
              <p className="mt-3 text-xs text-slate-300">
                Currently assigned:{" "}
                <span className="font-semibold text-cyan-300">
                  {assignedTech.name}
                </span>{" "}
                ({assignedTech.phone})
              </p>
            )}
          </section>

          {/* Citizen Report Details */}
          <section className="space-y-4 rounded-xl border border-slate-800 bg-slate-950/60 p-4">
            <h3 className="text-xs font-semibold tracking-wider text-slate-400 uppercase">
              Citizen Fault Report
            </h3>

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <div>
                <p className="text-xs text-slate-400">Area / Ward</p>
                <p className="text-sm font-semibold text-white">
                  {complaint.area || "—"}
                </p>
              </div>

              <div>
                <p className="text-xs text-slate-400">GPS Coordinates</p>
                <div className="flex flex-wrap items-center gap-2">
                  <span className="font-mono text-xs text-slate-200">
                    {hasCoords ? `${lat}, ${lng}` : "Not provided"}
                  </span>
                  {googleMapsLink && (
                    <a
                      href={googleMapsLink}
                      target="_blank"
                      rel="noreferrer"
                      className="text-xs font-semibold text-cyan-400 underline hover:text-cyan-300"
                    >
                      View on Google Maps
                    </a>
                  )}
                </div>
              </div>

              <div>
                <p className="text-xs text-slate-400">Citizen Name & Contact</p>
                <p className="text-sm font-medium text-slate-200">
                  {complaint.citizenName || "Anonymous Citizen"}
                  {complaint.citizenPhone ? ` • ${complaint.citizenPhone}` : ""}
                </p>
              </div>

              <div>
                <p className="text-xs text-slate-400">Nearby Landmark</p>
                <p className="text-sm text-slate-200">
                  {complaint.landmark || "—"}
                </p>
              </div>
            </div>

            <div>
              <p className="text-xs text-slate-400">Fault Description</p>
              <p className="mt-1 text-sm text-slate-200">
                {complaint.summary ||
                  complaint.description ||
                  "No description provided."}
              </p>
            </div>

            {complaint.photoUrl && (
              <div>
                <p className="mb-2 text-xs text-slate-400">
                  Uploaded Fault Photo
                </p>
                <img
                  src={complaint.photoUrl}
                  alt={`Fault photo for ${complaint.id}`}
                  className="max-h-56 w-full rounded-lg border border-slate-800 object-cover"
                />
              </div>
            )}
          </section>

          {/* Technician Dispatch & Real SMS Trigger */}
          <form
            onSubmit={handleDispatchSms}
            className="space-y-4 rounded-xl border border-slate-800 bg-slate-950/60 p-4"
          >
            <h3 className="text-xs font-semibold tracking-wider text-slate-400 uppercase">
              Technician Dispatch & SMS Alert
            </h3>

            <div>
              <label
                htmlFor="technician-select"
                className="mb-1.5 block text-xs font-medium text-slate-300"
              >
                Select Technician
              </label>
              <select
                id="technician-select"
                value={selectedTechId}
                onChange={handleTechnicianChange}
                className="w-full rounded-lg border border-slate-700 bg-slate-900 px-3 py-2 text-sm text-white focus:border-cyan-400 focus:outline-hidden"
              >
                {TECHNICIANS.map((tech) => (
                  <option key={tech.id} value={tech.id}>
                    {tech.name} ({tech.phone}) — {tech.zone}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label
                htmlFor="dispatch-sms-box"
                className="mb-1.5 block text-xs font-medium text-slate-300"
              >
                Dispatch SMS Message
              </label>
              <textarea
                id="dispatch-sms-box"
                rows={5}
                value={message}
                onChange={(e) => setMessage(e.target.value)}
                className="w-full rounded-lg border border-slate-700 bg-slate-900 p-3 font-mono text-xs text-slate-100 focus:border-cyan-400 focus:outline-hidden"
              />
            </div>

            <div className="flex flex-wrap items-center gap-3">
              <button
                type="submit"
                disabled={loadingAction !== null}
                className="inline-flex items-center justify-center rounded-lg bg-cyan-500 px-4 py-2.5 text-sm font-bold text-slate-950 transition hover:bg-cyan-400 disabled:cursor-not-allowed disabled:opacity-50"
              >
                {loadingAction === "dispatch"
                  ? "Sending SMS..."
                  : "Send SMS Alert & Assign"}
              </button>

              <a
                href={quickSmsHref}
                className="inline-flex items-center justify-center rounded-lg border border-slate-700 bg-slate-800 px-3.5 py-2.5 text-xs font-semibold text-cyan-300 transition hover:bg-slate-700"
              >
                Quick Mobile SMS Fallback
              </a>
            </div>
          </form>

          {/* Resolution & Case Closure Actions */}
          <section className="space-y-3 rounded-xl border border-slate-800 bg-slate-950/60 p-4">
            <h3 className="text-xs font-semibold tracking-wider text-slate-400 uppercase">
              Resolution & Case Closure
            </h3>
            <p className="text-xs text-slate-400">
              Update case status once field repair is complete, then close the
              ticket to notify the citizen.
            </p>

            <div className="flex flex-wrap gap-3 pt-1">
              <button
                type="button"
                disabled={loadingAction !== null || status === "CLOSED"}
                onClick={handleResolve}
                className="rounded-lg border border-emerald-500/40 bg-emerald-500/15 px-4 py-2 text-xs font-bold text-emerald-300 transition hover:bg-emerald-500/25 disabled:cursor-not-allowed disabled:opacity-40"
              >
                {loadingAction === "resolve"
                  ? "Updating..."
                  : "Mark as Resolved"}
              </button>

              <button
                type="button"
                disabled={loadingAction !== null || status === "CLOSED"}
                onClick={handleCloseCase}
                className="rounded-lg border border-slate-600 bg-slate-800 px-4 py-2 text-xs font-bold text-white transition hover:bg-slate-700 disabled:cursor-not-allowed disabled:opacity-40"
              >
                {loadingAction === "close"
                  ? "Closing..."
                  : "Close Complaint & Notify Citizen"}
              </button>
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}