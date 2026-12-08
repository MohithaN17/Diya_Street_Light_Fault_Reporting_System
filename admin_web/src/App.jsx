import React, { useState } from "react";
import DispatchModal from "./components/DispatchModal";

const SAMPLE_COMPLAINTS = [
  {
    id: "CMP-1042",
    priority: "HIGH",
    status: "PENDING",
    area: "MG Road Junction",
    lat: 12.9756,
    lng: 77.6066,
    citizenName: "Meera Krishnan",
    citizenPhone: "+919845011223",
    landmark: "Near Metro Station Gate 2",
    summary: "Two overhead street lights flickering and dark at main crossing.",
    photoUrl:
      "https://images.unsplash.com/photo-1519501025264-65ba15a82390?auto=format&fit=crop&w=900&q=60",
  },
  {
    id: "CMP-1043",
    priority: "MODERATE",
    status: "ASSIGNED",
    area: "Indiranagar 12th Main",
    lat: 12.9784,
    lng: 77.6408,
    citizenName: "Siddharth Rao",
    citizenPhone: "+919845099887",
    landmark: "Opposite Park View Bakery",
    summary: "Single pole lamp dim after evening rain.",
    technician_name: "Ananya Nair",
    technician_phone: "+919876543211",
    photoUrl: "",
  },
];

export default function App() {
  const [complaints, setComplaints] = useState(SAMPLE_COMPLAINTS);
  const [selectedComplaint, setSelectedComplaint] = useState(
    SAMPLE_COMPLAINTS[0]
  );

  const handleStatusUpdated = (updated) => {
    setComplaints((prev) =>
      prev.map((item) => (item.id === updated.id ? updated : item))
    );
    setSelectedComplaint(updated);
  };

  return (
    <div className="min-h-screen bg-slate-950 p-6 text-slate-100">
      <div className="mx-auto max-w-4xl space-y-6">
        <header className="rounded-2xl border border-slate-800 bg-slate-900 p-5">
          <p className="text-xs font-semibold tracking-wider text-cyan-400 uppercase">
            Diya Admin Web • Standalone Harness
          </p>
          <h1 className="mt-1 text-2xl font-bold text-white">
            Technician Dispatch & Case Closure Tester
          </h1>
          <p className="mt-1 text-sm text-slate-400">
            Click any sample complaint below to open{" "}
            <code className="text-cyan-300">DispatchModal</code>.
          </p>
        </header>

        <div className="overflow-hidden rounded-2xl border border-slate-800 bg-slate-900">
          <table className="w-full text-left text-sm">
            <thead className="border-b border-slate-800 bg-slate-950/70 text-xs text-slate-400 uppercase">
              <tr>
                <th className="px-4 py-3">ID</th>
                <th className="px-4 py-3">Area</th>
                <th className="px-4 py-3">Priority</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800">
              {complaints.map((item) => (
                <tr key={item.id} className="hover:bg-slate-800/40">
                  <td className="px-4 py-3 font-mono text-xs text-cyan-300">
                    {item.id}
                  </td>
                  <td className="px-4 py-3">{item.area}</td>
                  <td className="px-4 py-3">
                    <span
                      className={`rounded-full px-2.5 py-0.5 text-xs font-bold ${
                        item.priority === "HIGH"
                          ? "bg-red-500/20 text-red-300"
                          : "bg-emerald-500/20 text-emerald-300"
                      }`}
                    >
                      {item.priority}
                    </span>
                  </td>
                  <td className="px-4 py-3 text-xs font-semibold text-slate-300">
                    {item.status}
                  </td>
                  <td className="px-4 py-3">
                    <button
                      type="button"
                      onClick={() => setSelectedComplaint(item)}
                      className="rounded-lg bg-cyan-500 px-3 py-1.5 text-xs font-bold text-slate-950 hover:bg-cyan-400"
                    >
                      Inspect & Dispatch
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      <DispatchModal
        complaint={selectedComplaint}
        onClose={() => setSelectedComplaint(null)}
        onStatusUpdated={handleStatusUpdated}
      />
    </div>
  );
}