import React, { useEffect, useMemo, useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  ClipboardList,
  Copy,
  Lightbulb,
  RefreshCw,
  ShieldAlert,
  Wrench,
} from 'lucide-react';
import {
  closeDuplicateTicket,
  fetchAreaAnalytics,
  fetchComplaints,
} from './config/api';
import PriorityMap from './components/PriorityMap';
import AreaComparison from './components/AreaComparison';
import DuplicateAlertBanner from './components/DuplicateAlertBanner';

// Teammate 3 will uncomment this import once DispatchModal.jsx is pushed:
// import DispatchModal from './components/DispatchModal';

const TABS = [
  { id: 'ALL', label: 'All Cases' },
  { id: 'HIGH', label: 'High Priority (Red)' },
  { id: 'MODERATE', label: 'Moderate Priority (Green)' },
  { id: 'DUPLICATES', label: 'AI Flagged Duplicates' },
];

export default function App() {
  const [complaints, setComplaints] = useState([]);
  const [areaAnalytics, setAreaAnalytics] = useState([]);
  const [activeTab, setActiveTab] = useState('ALL');
  const [selectedArea, setSelectedArea] = useState(null);
  const [selectedComplaint, setSelectedComplaint] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isDemoMode, setIsDemoMode] = useState(false);

  const loadDashboardData = async () => {
    setIsLoading(true);
    const [complaintsRes, areasRes] = await Promise.all([
      fetchComplaints(),
      fetchAreaAnalytics(),
    ]);
    setComplaints(complaintsRes.data);
    setAreaAnalytics(areasRes.data);
    setIsDemoMode(complaintsRes.isOfflineFallback || areasRes.isOfflineFallback);
    setIsLoading(false);
  };

  useEffect(() => {
    loadDashboardData();
  }, []);

  // Derived KPI metrics
  const kpis = useMemo(() => {
    const activeComplaints = complaints.filter((c) => c.status !== 'CLOSED');
    return {
      total: activeComplaints.length,
      high: activeComplaints.filter((c) => c.priority === 'HIGH').length,
      moderate: activeComplaints.filter((c) => c.priority === 'MODERATE').length,
      resolved: complaints.filter((c) => c.status === 'RESOLVED').length,
    };
  }, [complaints]);

  // Open AI-flagged duplicates
  const openDuplicates = useMemo(
    () => complaints.filter((c) => c.is_duplicate && c.status !== 'CLOSED'),
    [complaints]
  );

  // Filtered complaints for Map & Table
  const filteredComplaints = useMemo(() => {
    return complaints.filter((c) => {
      if (selectedArea && c.area !== selectedArea) return false;
      if (activeTab === 'HIGH') return c.priority === 'HIGH' && c.status !== 'CLOSED';
      if (activeTab === 'MODERATE') return c.priority === 'MODERATE' && c.status !== 'CLOSED';
      if (activeTab === 'DUPLICATES') return c.is_duplicate && c.status !== 'CLOSED';
      return c.status !== 'CLOSED';
    });
  }, [complaints, activeTab, selectedArea]);

  // Handler for closing duplicate tickets (works both against live API and offline fallback)
  const handleCloseDuplicate = async (complaintId) => {
    try {
      if (!isDemoMode) {
        await closeDuplicateTicket(complaintId);
      }
      setComplaints((prev) =>
        prev.map((item) =>
          item.id === complaintId ? { ...item, status: 'CLOSED' } : item
        )
      );
      if (selectedComplaint?.id === complaintId) {
        setSelectedComplaint(null);
      }
    } catch (err) {
      console.error(err);
      alert('Could not close duplicate ticket. Check backend connection.');
    }
  };

  // Shared click handler passed to Map pins, Duplicate cards, and Table rows
  const handleSelectComplaint = (complaint) => {
    setSelectedComplaint(complaint);
  };

  return (
    <div className="min-h-screen bg-slate-100 text-slate-900">
      {/* Top Municipal Command Bar */}
      <header className="bg-slate-900 text-white border-b border-slate-800 sticky top-0 z-30">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 py-3.5 flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-3">
            <div className="p-2 bg-amber-500/20 border border-amber-400/40 rounded-lg text-amber-400">
              <Lightbulb className="w-5 h-5" />
            </div>
            <div>
              <div className="flex items-center gap-2">
                <h1 className="text-base font-bold tracking-tight">
                  DIYA — Municipal Street Light Command Center
                </h1>
                {isDemoMode && (
                  <span className="text-[10px] font-semibold uppercase tracking-wider bg-amber-500/20 text-amber-300 border border-amber-500/40 px-2 py-0.5 rounded-full">
                    Offline Fallback Data
                  </span>
                )}
              </div>
              <p className="text-xs text-slate-400">
                GIS Priority Triage, Zone Surge Analytics &amp; AI Deduplication
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={loadDashboardData}
            className="inline-flex items-center gap-1.5 text-xs font-medium bg-slate-800 hover:bg-slate-700 text-slate-200 px-3 py-2 rounded-lg border border-slate-700 transition"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isLoading ? 'animate-spin' : ''}`} />
            Sync Feed
          </button>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 py-6 space-y-6">
        {/* Top KPI Strip */}
        <section className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="bg-white rounded-xl border border-slate-200 p-4 shadow-sm flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-slate-500 uppercase tracking-wider">
                Total Active Reports
              </p>
              <p className="text-2xl font-bold text-slate-900 mt-1">{kpis.total}</p>
            </div>
            <div className="p-3 bg-indigo-50 text-indigo-600 rounded-xl">
              <ClipboardList className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-red-200 p-4 shadow-sm flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-red-600 uppercase tracking-wider">
                High Priority (Critical)
              </p>
              <p className="text-2xl font-bold text-red-700 mt-1">{kpis.high}</p>
            </div>
            <div className="p-3 bg-red-50 text-red-600 rounded-xl">
              <ShieldAlert className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-emerald-200 p-4 shadow-sm flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-emerald-700 uppercase tracking-wider">
                Moderate Priority
              </p>
              <p className="text-2xl font-bold text-emerald-700 mt-1">{kpis.moderate}</p>
            </div>
            <div className="p-3 bg-emerald-50 text-emerald-600 rounded-xl">
              <AlertTriangle className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-slate-200 p-4 shadow-sm flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-slate-500 uppercase tracking-wider">
                Resolved Cases
              </p>
              <p className="text-2xl font-bold text-slate-900 mt-1">{kpis.resolved}</p>
            </div>
            <div className="p-3 bg-teal-50 text-teal-600 rounded-xl">
              <CheckCircle2 className="w-6 h-6" />
            </div>
          </div>
        </section>

        {/* AI Duplicate Complaint Review Banner */}
        <DuplicateAlertBanner
          duplicates={openDuplicates}
          onCloseDuplicate={handleCloseDuplicate}
          onInspectComplaint={handleSelectComplaint}
        />

        {/* Navigation / Filter Tabs */}
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 pb-3">
          <div className="flex flex-wrap items-center gap-2">
            {TABS.map((tab) => {
              const isActive = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setActiveTab(tab.id)}
                  className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold transition flex items-center gap-1.5 ${
                    isActive
                      ? 'bg-slate-900 text-white shadow-xs'
                      : 'bg-white text-slate-600 border border-slate-200 hover:bg-slate-50'
                  }`}
                >
                  {tab.label}
                  {tab.id === 'DUPLICATES' && openDuplicates.length > 0 && (
                    <span className="bg-amber-500 text-white text-[10px] px-1.5 py-0.2 rounded-full">
                      {openDuplicates.length}
                    </span>
                  )}
                </button>
              );
            })}
          </div>

          {selectedArea && (
            <span className="text-xs bg-indigo-100 text-indigo-800 font-medium px-3 py-1 rounded-full">
              Zone Filter: {selectedArea}
            </span>
          )}
        </div>

        {/* Main Split Grid: GIS Priority Map (Left 8 cols) + Area Comparison (Right 4 cols) */}
        <section className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-8">
            <PriorityMap
              complaints={filteredComplaints}
              selectedComplaint={selectedComplaint}
              onSelectComplaint={handleSelectComplaint}
            />
          </div>

          <div className="lg:col-span-4">
            <AreaComparison
              areas={areaAnalytics}
              selectedArea={selectedArea}
              onSelectArea={setSelectedArea}
            />
          </div>
        </section>

        {/* Active Fault Queue Table */}
        <section className="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-200 bg-slate-50 flex items-center justify-between">
            <h2 className="text-sm font-semibold text-slate-900">
              Filtered Fault Queue ({filteredComplaints.length})
            </h2>
            <span className="text-xs text-slate-500">
              Select any row to open Technician Dispatch Controls
            </span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="border-b border-slate-200 text-[11px] font-semibold uppercase tracking-wider text-slate-500 bg-slate-50/50">
                  <th className="py-3 px-4">Ticket ID</th>
                  <th className="py-3 px-4">Priority</th>
                  <th className="py-3 px-4">Area / Zone</th>
                  <th className="py-3 px-4">Fault Description</th>
                  <th className="py-3 px-4">Status</th>
                  <th className="py-3 px-4">Technician</th>
                  <th className="py-3 px-4 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 text-xs">
                {filteredComplaints.length === 0 ? (
                  <tr>
                    <td colSpan={7} className="py-8 text-center text-slate-500">
                      No complaints match the current filter criteria.
                    </td>
                  </tr>
                ) : (
                  filteredComplaints.map((item) => {
                    const isSelected = selectedComplaint?.id === item.id;
                    return (
                      <tr
                        key={item.id}
                        onClick={() => handleSelectComplaint(item)}
                        className={`cursor-pointer transition ${
                          isSelected ? 'bg-indigo-50/70' : 'hover:bg-slate-50'
                        }`}
                      >
                        <td className="py-3 px-4 font-bold text-slate-900 whitespace-nowrap">
                          <div className="flex items-center gap-1.5">
                            {item.id}
                            {item.is_duplicate && (
                              <span
                                title={`AI Duplicate of ${item.duplicate_of_id}`}
                                className="inline-flex items-center gap-0.5 text-[10px] font-semibold bg-amber-100 text-amber-800 px-1.5 py-0.5 rounded"
                              >
                                <Copy className="w-2.5 h-2.5" />
                                DUP
                              </span>
                            )}
                          </div>
                        </td>
                        <td className="py-3 px-4 whitespace-nowrap">
                          <span
                            className={`inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-semibold ${
                              item.priority === 'HIGH'
                                ? 'bg-red-100 text-red-700'
                                : 'bg-emerald-100 text-emerald-700'
                            }`}
                          >
                            <span
                              className={`w-1.5 h-1.5 rounded-full ${
                                item.priority === 'HIGH' ? 'bg-red-600' : 'bg-emerald-600'
                              }`}
                            />
                            {item.priority}
                          </span>
                        </td>
                        <td className="py-3 px-4 font-medium text-slate-800 whitespace-nowrap">
                          {item.area}
                        </td>
                        <td className="py-3 px-4 text-slate-600 max-w-md truncate">
                          {item.description}
                        </td>
                        <td className="py-3 px-4 whitespace-nowrap">
                          <span
                            className={`px-2 py-0.5 rounded text-[11px] font-semibold ${
                              item.status === 'RESOLVED'
                                ? 'bg-teal-100 text-teal-800'
                                : item.status === 'ASSIGNED'
                                ? 'bg-blue-100 text-blue-800'
                                : 'bg-slate-100 text-slate-700'
                            }`}
                          >
                            {item.status}
                          </span>
                        </td>
                        <td className="py-3 px-4 text-slate-600 whitespace-nowrap">
                          {item.assigned_technician || '—'}
                        </td>
                        <td className="py-3 px-4 text-right whitespace-nowrap">
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              handleSelectComplaint(item);
                            }}
                            className="inline-flex items-center gap-1 font-semibold text-indigo-600 hover:text-indigo-800"
                          >
                            <Wrench className="w-3.5 h-3.5" />
                            Dispatch
                          </button>
                        </td>
                      </tr>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </section>
      </main>

      {/* =====================================================================
          TEAMMATE 3 INTEGRATION HOOK (Part B: DispatchModal.jsx)
          Replace this placeholder drawer with:
          {selectedComplaint && (
            <DispatchModal
              complaint={selectedComplaint}
              onClose={() => setSelectedComplaint(null)}
              onUpdateComplaint={(updated) => {
                setComplaints((prev) =>
                  prev.map((c) => (c.id === updated.id ? updated : c))
                );
                setSelectedComplaint(null);
              }}
            />
          )}
      ===================================================================== */}
      {selectedComplaint && (
        <div className="fixed inset-0 z-50 bg-slate-900/40 backdrop-blur-[1px] flex justify-end">
          <div className="bg-white w-full max-w-md h-full shadow-2xl border-l border-slate-200 p-6 flex flex-col justify-between overflow-y-auto">
            <div className="space-y-4">
              <div className="flex items-center justify-between border-b border-slate-200 pb-3">
                <div>
                  <span className="text-[11px] font-bold uppercase tracking-wider text-indigo-600">
                    Dispatch Hook Ready (Part B Slot)
                  </span>
                  <h3 className="text-lg font-bold text-slate-900">
                    Ticket {selectedComplaint.id}
                  </h3>
                </div>
                <button
                  type="button"
                  onClick={() => setSelectedComplaint(null)}
                  className="text-xs font-semibold text-slate-500 hover:text-slate-900 px-2.5 py-1 rounded border border-slate-200"
                >
                  Close ✕
                </button>
              </div>

              {selectedComplaint.photo_url && (
                <img
                  src={selectedComplaint.photo_url}
                  alt="Reported fault"
                  className="w-full h-44 object-cover rounded-lg border border-slate-200"
                />
              )}

              <div className="space-y-2 text-xs">
                <p>
                  <strong className="text-slate-700">Zone:</strong> {selectedComplaint.area}
                </p>
                <p>
                  <strong className="text-slate-700">Coordinates:</strong>{' '}
                  {selectedComplaint.latitude}, {selectedComplaint.longitude}
                </p>
                <p>
                  <strong className="text-slate-700">Citizen:</strong>{' '}
                  {selectedComplaint.citizen_name} ({selectedComplaint.citizen_contact})
                </p>
                <p className="text-slate-600 bg-slate-50 p-3 rounded-lg border border-slate-200">
                  {selectedComplaint.description}
                </p>
              </div>
            </div>

            <div className="pt-4 border-t border-slate-200 text-xs text-slate-500">
              Teammate 3: Mount <code>&lt;DispatchModal /&gt;</code> here to render Technician Dropdown, SMS Alert trigger, and Case Closure controls.
            </div>
          </div>
        </div>
      )}
    </div>
  );
}