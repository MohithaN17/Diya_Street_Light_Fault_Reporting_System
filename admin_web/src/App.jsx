import React, { useEffect, useMemo, useState } from 'react';
import {
  AlertTriangle,
  Building2,
  CheckCircle2,
  ClipboardList,
  Copy,
  LogOut,
  MapPin,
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
import DispatchModal from './components/DispatchModal';
import PortalGate from './components/PortalGate';

const TABS = [
  { id: 'ALL', label: 'All Cases' },
  { id: 'HIGH', label: 'High Priority (Red)' },
  { id: 'MODERATE', label: 'Moderate Priority (Green)' },
  { id: 'DUPLICATES', label: 'AI Flagged Duplicates' },
];

export default function App() {
  const [session, setSession] = useState(null); // null -> shows Official Landing & Login Gate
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
    if (session) {
      loadDashboardData();
    }
  }, [session]);

  const handleAuthenticated = (authSession) => {
    setSession(authSession);
    setActiveTab('ALL');
    setSelectedComplaint(null);
    setSelectedArea(
      authSession.role === 'AREA' ? authSession.subDivisionName : null
    );
  };

  const handleLogout = () => {
    setSession(null);
    setSelectedArea(null);
    setSelectedComplaint(null);
  };

  // Scope complaints to logged-in Area In-Charge (or entire Bengaluru for Chief Engineer)
  const jurisdictionComplaints = useMemo(() => {
    if (!session || session.role === 'CHIEF') return complaints;
    return complaints.filter(
      (c) =>
        (c.area || '').toLowerCase() ===
        (session.subDivisionName || '').toLowerCase()
    );
  }, [complaints, session]);

  // Derived KPI metrics scoped to current jurisdiction
  const kpis = useMemo(() => {
    const activeComplaints = jurisdictionComplaints.filter(
      (c) => c.status !== 'CLOSED'
    );
    return {
      total: activeComplaints.length,
      high: activeComplaints.filter((c) => c.priority === 'HIGH').length,
      moderate: activeComplaints.filter((c) => c.priority === 'MODERATE').length,
      resolved: jurisdictionComplaints.filter((c) => c.status === 'RESOLVED')
        .length,
    };
  }, [jurisdictionComplaints]);

  // Open AI-flagged duplicates scoped to current jurisdiction
  const openDuplicates = useMemo(
    () =>
      jurisdictionComplaints.filter(
        (c) => c.is_duplicate && c.status !== 'CLOSED'
      ),
    [jurisdictionComplaints]
  );

  // Filtered complaints for Map & Table
  const filteredComplaints = useMemo(() => {
    return jurisdictionComplaints.filter((c) => {
      if (session?.role === 'CHIEF' && selectedArea && c.area !== selectedArea) {
        return false;
      }
      if (activeTab === 'HIGH') {
        return c.priority === 'HIGH' && c.status !== 'CLOSED';
      }
      if (activeTab === 'MODERATE') {
        return c.priority === 'MODERATE' && c.status !== 'CLOSED';
      }
      if (activeTab === 'DUPLICATES') {
        return c.is_duplicate && c.status !== 'CLOSED';
      }
      return c.status !== 'CLOSED';
    });
  }, [jurisdictionComplaints, session, activeTab, selectedArea]);

  // Handler for closing duplicate tickets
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

  const handleSelectComplaint = (complaint) => {
    setSelectedComplaint(complaint);
  };

  // Show Official Karnataka / BESCOM Landing & Login Gate first
  if (!session) {
    return <PortalGate onAuthenticated={handleAuthenticated} />;
  }

  return (
    <div className="min-h-screen bg-slate-100 text-slate-900">
      {/* Karnataka Yellow-Red Top Accent Bar */}
      <div className="h-1.5 w-full bg-gradient-to-r from-amber-400 via-yellow-400 to-red-600" />

      {/* Top Municipal Command Bar */}
      <header className="bg-slate-900 text-white border-b border-slate-800 sticky top-0 z-30">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 py-3 flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-3.5">
            <img
              src="/diya-logo.png"
              alt="DIYA Logo"
              className="w-11 h-11 rounded-xl bg-white p-1 object-contain border border-amber-400/50 shadow-sm"
            />
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="text-[10px] font-extrabold uppercase tracking-widest text-amber-300">
                  Govt. of Karnataka • BESCOM Bengaluru
                </span>
                <span className="font-mono text-[10px] font-bold bg-slate-800 text-cyan-300 border border-slate-700 px-2 py-0.5 rounded">
                  ID: {session.id}
                </span>
                {isDemoMode && (
                  <span className="text-[10px] font-semibold uppercase tracking-wider bg-amber-500/20 text-amber-300 border border-amber-500/40 px-2 py-0.5 rounded-full">
                    Offline Fallback Data
                  </span>
                )}
              </div>
              <h1 className="text-sm sm:text-base font-bold tracking-tight text-white mt-0.5">
                {session.title}
              </h1>
              <p className="text-[11px] text-slate-400">{session.subtitle}</p>
            </div>
          </div>

          <div className="flex items-center gap-2.5">
            <button
              type="button"
              onClick={loadDashboardData}
              className="inline-flex items-center gap-1.5 text-xs font-medium bg-slate-800 hover:bg-slate-700 text-slate-200 px-3 py-2 rounded-lg border border-slate-700 transition cursor-pointer"
            >
              <RefreshCw
                className={`w-3.5 h-3.5 ${isLoading ? 'animate-spin' : ''}`}
              />
              Sync Feed
            </button>

            <button
              type="button"
              onClick={handleLogout}
              className="inline-flex items-center gap-1.5 text-xs font-semibold bg-amber-500/15 hover:bg-amber-500/25 text-amber-300 px-3 py-2 rounded-lg border border-amber-400/40 transition cursor-pointer"
            >
              <LogOut className="w-3.5 h-3.5" />
              Switch Zone
            </button>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 py-6 space-y-6">
        {/* Jurisdiction Context Banner */}
        <div className="bg-white rounded-xl border border-slate-200 px-4 py-3 shadow-xs flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2 text-xs text-slate-700">
            {session.role === 'CHIEF' ? (
              <Building2 className="w-4 h-4 text-amber-600" />
            ) : (
              <MapPin className="w-4 h-4 text-cyan-600" />
            )}
            <span>
              Viewing:{' '}
              <strong className="text-slate-900">
                {session.role === 'CHIEF'
                  ? 'All 10 Bengaluru BESCOM Divisions (City-Wide Executive Summary)'
                  : `${session.subDivisionName} — ${session.divisionName}`}
              </strong>
            </span>
          </div>
          <span className="text-[11px] font-medium text-slate-500">
            Live citizen mobile reports &amp; pre-seeded BESCOM audit records
          </span>
        </div>

        {/* Top KPI Strip */}
        <section className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="bg-white rounded-xl border border-slate-200 p-4 shadow-sm flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-slate-500 uppercase tracking-wider">
                Total Active Reports
              </p>
              <p className="text-2xl font-bold text-slate-900 mt-1">
                {kpis.total}
              </p>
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
              <p className="text-2xl font-bold text-emerald-700 mt-1">
                {kpis.moderate}
              </p>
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
              <p className="text-2xl font-bold text-slate-900 mt-1">
                {kpis.resolved}
              </p>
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
                  className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold transition flex items-center gap-1.5 cursor-pointer ${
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

          {session.role === 'CHIEF' && selectedArea && (
            <button
              type="button"
              onClick={() => setSelectedArea(null)}
              className="text-xs bg-indigo-100 hover:bg-indigo-200 text-indigo-800 font-medium px-3 py-1 rounded-full cursor-pointer"
            >
              Zone Filter: {selectedArea} ×
            </button>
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
              onSelectArea={
                session.role === 'CHIEF' ? setSelectedArea : () => {}
              }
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
                  <th className="py-3 px-4">Area / Sub-Division</th>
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
                                item.priority === 'HIGH'
                                  ? 'bg-red-600'
                                  : 'bg-emerald-600'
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
                            className="inline-flex items-center gap-1 font-semibold text-indigo-600 hover:text-indigo-800 cursor-pointer"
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

      {/* Technician Dispatch & Case Closure Drawer */}
      {selectedComplaint && (
        <DispatchModal
          complaint={selectedComplaint}
          onClose={() => setSelectedComplaint(null)}
          onStatusUpdated={(updated) => {
            setComplaints((prev) =>
              prev.map((c) =>
                c.id === updated.id
                  ? {
                      ...c,
                      ...updated,
                      assigned_technician:
                        updated.technician_name || c.assigned_technician,
                    }
                  : c
              )
            );
          }}
        />
      )}
    </div>
  );
}