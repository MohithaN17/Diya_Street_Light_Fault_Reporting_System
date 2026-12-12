import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  AlertTriangle,
  Bell,
  CheckCheck,
  CheckCircle2,
  ClipboardList,
  Copy,
  Layers,
  LogOut,
  RefreshCw,
  ShieldAlert,
  Sparkles,
  Sun,
  Wrench,
  X,
} from 'lucide-react';
import {
  fetchAreaAnalytics,
  fetchComplaints,
  fetchNotifications,
  markNotificationsRead,
  verifyAndMergeCluster,
} from './config/api';
import PriorityMap from './components/PriorityMap';
import AreaComparison from './components/AreaComparison';
import DispatchModal from './components/DispatchModal';
import PortalGate from './components/PortalGate';

const TABS = [
  { id: 'ALL', label: 'All Active Cases' },
  { id: 'NEW_CASES', label: 'New Cases & Live Alerts' },
  { id: 'HIGH', label: 'High Priority (Red)' },
  { id: 'MODERATE', label: 'Moderate Priority' },
  { id: 'DUPLICATES', label: 'AI Merge Candidates' },
];

export default function App() {
  const [session, setSession] = useState(null);
  const [complaints, setComplaints] = useState([]);
  const [areaAnalytics, setAreaAnalytics] = useState([]);
  const [notifications, setNotifications] = useState([]);
  const [activeTab, setActiveTab] = useState('ALL');
  const [selectedArea, setSelectedArea] = useState(null);
  const [selectedComplaint, setSelectedComplaint] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const [newCasePopup, setNewCasePopup] = useState(null);
  const [isNotifDrawerOpen, setIsNotifDrawerOpen] = useState(false);
  const [mergingClusterId, setMergingClusterId] = useState(null);
  const [selectedDupByCluster, setSelectedDupByCluster] = useState({});

  const lastMaxComplaintIdRef = useRef(null);

  const loadDashboardData = useCallback(
    async (silent = false) => {
      if (!session) return;
      if (!silent) setIsLoading(true);

      const zoneFilter =
        session.role === 'AREA' ? session.subDivisionName : selectedArea;

      const [complaintsRes, areasRes, notifsRes] = await Promise.all([
        fetchComplaints(),
        fetchAreaAnalytics(),
        fetchNotifications(zoneFilter),
      ]);

      const incoming = complaintsRes.data || [];
      setComplaints(incoming);
      setAreaAnalytics(areasRes.data || []);
      setNotifications(notifsRes || []);

      if (!complaintsRes.isOfflineFallback && incoming.length > 0) {
        const maxId = Math.max(...incoming.map((c) => Number(c.id) || 0));
        if (
          lastMaxComplaintIdRef.current !== null &&
          maxId > lastMaxComplaintIdRef.current
        ) {
          const newestCase = incoming.find((c) => Number(c.id) === maxId);
          if (newestCase) {
            setNewCasePopup(newestCase);
          }
        }
        lastMaxComplaintIdRef.current = maxId;
      } else if (lastMaxComplaintIdRef.current === null) {
        lastMaxComplaintIdRef.current = 0;
      }

      if (!silent) setIsLoading(false);
    },
    [session, selectedArea]
  );

  // Initial load + automatic 3-second real-time sync
  useEffect(() => {
    if (!session) return;
    lastMaxComplaintIdRef.current = null;
    loadDashboardData(false);

    const interval = setInterval(() => {
      loadDashboardData(true);
    }, 3000);

    return () => clearInterval(interval);
  }, [session, loadDashboardData]);

  const handleAuthenticated = (authSession) => {
    setSession(authSession);
    setActiveTab('ALL');
    setSelectedComplaint(null);
    setNewCasePopup(null);
    setSelectedArea(
      authSession.role === 'AREA' ? authSession.subDivisionName : null
    );
  };

  const handleLogout = () => {
    setSession(null);
    setSelectedArea(null);
    setSelectedComplaint(null);
    setNewCasePopup(null);
  };

  // Scope complaints to logged-in Area In-Charge (or entire Bengaluru for Chief)
  const jurisdictionComplaints = useMemo(() => {
    if (!session || session.role === 'CHIEF') return complaints;
    return complaints.filter((c) => {
      const cArea = (c.area || '').toLowerCase();
      const sArea = (session.subDivisionName || '').toLowerCase();
      const firstToken = sArea.split(/[/&]/)[0].trim();
      return (
        cArea === sArea ||
        cArea.includes(firstToken) ||
        sArea.includes(cArea.split(/[/&]/)[0].trim())
      );
    });
  }, [complaints, session]);

  const unreadNotifications = useMemo(
    () => notifications.filter((n) => !n.is_read),
    [notifications]
  );

  // Group AI-flagged duplicate clusters for Human-in-the-Loop Officer Selection & Merge
  const aiDuplicateClusters = useMemo(() => {
    const active = jurisdictionComplaints.filter(
      (c) => c.status !== 'CLOSED' && !c.is_verified_merged
    );
    const dupChildren = active.filter((c) => c.is_duplicate && c.duplicate_of_id);

    const groups = {};
    dupChildren.forEach((child) => {
      const rootId = child.duplicate_of_id;
      if (!groups[rootId]) {
        const primary = active.find((p) => p.id === rootId);
        if (primary) {
          groups[rootId] = {
            primary,
            duplicates: [],
          };
        }
      }
      if (groups[rootId]) {
        groups[rootId].duplicates.push(child);
      }
    });

    return Object.values(groups);
  }, [jurisdictionComplaints]);

  // Keep all AI-matched duplicates checked by default whenever new matches arrive
  useEffect(() => {
    setSelectedDupByCluster((prev) => {
      const next = { ...prev };
      aiDuplicateClusters.forEach((cluster) => {
        const pid = cluster.primary.id;
        if (!next[pid]) {
          next[pid] = cluster.duplicates.map((d) => d.id);
        } else {
          // Auto-select newly arriving duplicate IDs while preserving manual unchecks
          const existingSet = new Set(next[pid]);
          cluster.duplicates.forEach((d) => {
            if (!existingSet.has(d.id) && !prev[`_unchecked_${pid}`]?.includes(d.id)) {
              existingSet.add(d.id);
            }
          });
          next[pid] = Array.from(existingSet);
        }
      });
      return next;
    });
  }, [aiDuplicateClusters]);

  const toggleDuplicateSelection = (primaryId, dupId) => {
    setSelectedDupByCluster((prev) => {
      const current = prev[primaryId] || [];
      const unchecked = prev[`_unchecked_${primaryId}`] || [];
      const isChecked = current.includes(dupId);
      return {
        ...prev,
        [primaryId]: isChecked
          ? current.filter((id) => id !== dupId)
          : [...current, dupId],
        [`_unchecked_${primaryId}`]: isChecked
          ? [...unchecked, dupId]
          : unchecked.filter((id) => id !== dupId),
      };
    });
  };

  const toggleSelectAllInCluster = (cluster) => {
    const pid = cluster.primary.id;
    const allIds = cluster.duplicates.map((d) => d.id);
    const current = selectedDupByCluster[pid] || [];
    const allSelected = current.length === allIds.length;
    setSelectedDupByCluster((prev) => ({
      ...prev,
      [pid]: allSelected ? [] : allIds,
      [`_unchecked_${pid}`]: allSelected ? allIds : [],
    }));
  };

  const kpis = useMemo(() => {
    const activeComplaints = jurisdictionComplaints.filter(
      (c) => c.status !== 'CLOSED' && !c.is_verified_merged
    );
    return {
      total: activeComplaints.length,
      high: activeComplaints.filter((c) => c.priority === 'HIGH').length,
      moderate: activeComplaints.filter((c) => c.priority === 'MODERATE').length,
      resolved: jurisdictionComplaints.filter((c) => c.status === 'RESOLVED').length,
    };
  }, [jurisdictionComplaints]);

  const filteredComplaints = useMemo(() => {
    return jurisdictionComplaints.filter((c) => {
      if (c.is_verified_merged) return false;
      if (session?.role === 'CHIEF' && selectedArea && c.area !== selectedArea) {
        return false;
      }
      if (activeTab === 'NEW_CASES') {
        return (c.status === 'PENDING' || c.status === 'RE-OPENED') && c.status !== 'CLOSED';
      }
      if (activeTab === 'HIGH') {
        return c.priority === 'HIGH' && c.status !== 'CLOSED';
      }
      if (activeTab === 'MODERATE') {
        return c.priority === 'MODERATE' && c.status !== 'CLOSED';
      }
      if (activeTab === 'DUPLICATES') {
        return (
          (c.is_duplicate ||
            aiDuplicateClusters.some((g) => g.primary.id === c.id)) &&
          c.status !== 'CLOSED'
        );
      }
      return c.status !== 'CLOSED';
    });
  }, [jurisdictionComplaints, session, activeTab, selectedArea, aiDuplicateClusters]);

  const handleVerifyAndMerge = async (cluster) => {
    const pid = cluster.primary.id;
    const chosenIds = selectedDupByCluster[pid] || [];
    if (chosenIds.length === 0) {
      alert('Select at least one AI-matched case to merge into Ticket #' + pid);
      return;
    }
    setMergingClusterId(pid);
    try {
      await verifyAndMergeCluster(pid, chosenIds);
      await loadDashboardData(true);
    } catch (err) {
      console.error(err);
      alert('Could not merge selected cases. Check FastAPI connection.');
    } finally {
      setMergingClusterId(null);
    }
  };

  const handleOpenNotifications = async () => {
    setIsNotifDrawerOpen((prev) => !prev);
    const zoneFilter =
      session?.role === 'AREA' ? session.subDivisionName : selectedArea;
    await markNotificationsRead(zoneFilter);
    setNotifications((prev) => prev.map((n) => ({ ...n, is_read: true })));
  };

  if (!session) {
    return <PortalGate onAuthenticated={handleAuthenticated} />;
  }

  return (
    <div className="min-h-screen bg-slate-50 text-slate-900">
      {/* Separate Floating "New Case Registered" Pop-Up Banner */}
      {newCasePopup && (
        <div className="fixed top-5 right-5 z-50 w-full max-w-md px-4 sm:px-0">
          <div className="bg-slate-900 text-white border-2 border-amber-400 rounded-2xl p-4 shadow-2xl">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-center gap-2.5">
                <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-amber-500 text-slate-950 font-extrabold">
                  <Bell className="w-5 h-5" />
                </span>
                <div>
                  <div className="flex items-center gap-2">
                    <span className="inline-block w-2 h-2 rounded-full bg-red-500 animate-ping" />
                    <p className="text-[11px] font-extrabold uppercase tracking-wider text-amber-400">
                      New Case Registered • Ticket #{newCasePopup.id}
                    </p>
                  </div>
                  <p className="text-sm font-extrabold text-white mt-0.5">
                    {newCasePopup.area}
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setNewCasePopup(null)}
                className="p-1 text-slate-400 hover:text-white cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="mt-2.5 bg-slate-800/90 rounded-xl p-2.5 text-xs space-y-1 border border-slate-700">
              <p className="text-slate-200">
                <span className="text-slate-400">Citizen:</span>{' '}
                <strong className="text-amber-300">
                  {newCasePopup.citizen_name || 'Citizen'}
                </strong>{' '}
                ({newCasePopup.citizen_contact})
              </p>
              <p className="text-slate-300 line-clamp-2">
                {newCasePopup.description}
              </p>
            </div>

            <div className="mt-3 flex items-center justify-end gap-2">
              <button
                type="button"
                onClick={() => setNewCasePopup(null)}
                className="px-3 py-1.5 rounded-lg text-xs font-semibold text-slate-300 hover:text-white cursor-pointer"
              >
                Dismiss
              </button>
              <button
                type="button"
                onClick={() => {
                  setSelectedComplaint(newCasePopup);
                  setActiveTab('NEW_CASES');
                  setNewCasePopup(null);
                }}
                className="px-3.5 py-1.5 rounded-lg bg-amber-400 hover:bg-amber-300 text-slate-950 text-xs font-extrabold cursor-pointer"
              >
                Inspect &amp; Dispatch
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Karnataka Amber-Red Top Accent Bar */}
      <div className="h-1.5 w-full bg-gradient-to-r from-amber-400 via-amber-500 to-red-600" />

      {/* Daylight White Municipal Command Bar */}
      <header className="bg-white text-slate-900 border-b border-slate-200 sticky top-0 z-30 shadow-2xs">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 py-3 flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-3.5">
            <img
              src="/diya-logo.png"
              alt="DIYA Logo"
              className="w-11 h-11 rounded-xl bg-amber-50 p-1 object-contain border border-amber-200"
            />
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="text-[10px] font-extrabold uppercase tracking-widest text-amber-800">
                  Govt. of Karnataka • BESCOM Bengaluru
                </span>
                <span className="font-mono text-[10px] font-bold bg-slate-100 text-slate-800 border border-slate-200 px-2 py-0.5 rounded">
                  ID: {session.id}
                </span>
                <span className="inline-flex items-center gap-1 text-[10px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200 px-2 py-0.5 rounded-full">
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
                  Live 3s Sync
                </span>
              </div>
              <h1 className="text-sm sm:text-base font-extrabold tracking-tight text-slate-900 mt-0.5">
                {session.title}
              </h1>
              <p className="text-[11px] text-slate-500">{session.subtitle}</p>
            </div>
          </div>

          <div className="flex items-center gap-2.5">
            <button
              type="button"
              onClick={handleOpenNotifications}
              className="relative inline-flex items-center gap-1.5 text-xs font-bold bg-amber-50 hover:bg-amber-100 text-amber-900 px-3 py-2 rounded-lg border border-amber-200 transition cursor-pointer"
            >
              <Bell className="w-4 h-4 text-amber-600" />
              <span>Alerts</span>
              {unreadNotifications.length > 0 && (
                <span className="bg-red-600 text-white text-[10px] font-extrabold px-1.5 py-0.2 rounded-full">
                  {unreadNotifications.length}
                </span>
              )}
            </button>

            <button
              type="button"
              onClick={() => loadDashboardData(false)}
              className="inline-flex items-center gap-1.5 text-xs font-semibold bg-white hover:bg-slate-50 text-slate-700 px-3 py-2 rounded-lg border border-slate-200 transition cursor-pointer"
            >
              <RefreshCw
                className={`w-3.5 h-3.5 ${isLoading ? 'animate-spin' : ''}`}
              />
              Sync
            </button>

            <button
              type="button"
              onClick={handleLogout}
              className="inline-flex items-center gap-1.5 text-xs font-bold bg-slate-900 hover:bg-amber-600 text-white px-3 py-2 rounded-lg transition cursor-pointer"
            >
              <LogOut className="w-3.5 h-3.5" />
              Switch Location
            </button>
          </div>
        </div>
      </header>

      {/* Collapsible Live Zone Notification Feed */}
      {isNotifDrawerOpen && (
        <div className="max-w-7xl mx-auto px-4 sm:px-6 pt-4">
          <div className="bg-white rounded-xl border border-slate-200 p-4 shadow-sm">
            <div className="flex items-center justify-between pb-2.5 border-b border-slate-100">
              <h3 className="text-xs font-extrabold uppercase tracking-wider text-slate-800 flex items-center gap-1.5">
                <Bell className="w-4 h-4 text-amber-600" />
                Live Zone Notification Log ({notifications.length})
              </h3>
              <button
                type="button"
                onClick={() => setIsNotifDrawerOpen(false)}
                className="text-xs text-slate-500 hover:text-slate-900 cursor-pointer"
              >
                Close
              </button>
            </div>
            {notifications.length === 0 ? (
              <p className="text-xs text-slate-500 py-4 text-center">
                No new alerts yet for this location. Submit a report from the mobile app to see it appear live.
              </p>
            ) : (
              <div className="divide-y divide-slate-100 max-h-56 overflow-y-auto">
                {notifications.map((n) => (
                  <div key={n.id} className="py-2.5 flex items-start justify-between gap-3 text-xs">
                    <div>
                      <span className="font-bold text-slate-900">{n.title}</span>
                      <p className="text-slate-600 mt-0.5">{n.message}</p>
                    </div>
                    <span className="text-[11px] font-mono text-slate-400 shrink-0">
                      #{n.complaint_id}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      <main className="max-w-7xl mx-auto px-4 sm:px-6 py-6 space-y-6">
        {/* Daylight White Streetlight Hero Context Banner */}
        <div className="bg-white rounded-2xl border border-slate-200 p-5 shadow-2xs flex flex-col md:flex-row items-center justify-between gap-6">
          <div className="space-y-1.5">
            <div className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-amber-50 border border-amber-200 text-amber-800 text-[11px] font-bold">
              <Sun className="w-3.5 h-3.5 text-amber-500" />
              <span>BESCOM Smart Streetlight Operations</span>
            </div>
            <h2 className="text-lg sm:text-xl font-extrabold text-slate-900">
              {session.role === 'CHIEF'
                ? 'All 10 Bengaluru BESCOM Divisions — City-Wide Command'
                : `${session.subDivisionName} — ${session.divisionName}`}
            </h2>
            <p className="text-xs text-slate-600 max-w-2xl">
              Live mobile citizen reports sync every 3 seconds. Select AI-matched reports below to merge them into one unified case—assigning or resolving that single case updates every merged citizen&apos;s phone automatically.
            </p>
          </div>

          <div className="shrink-0 bg-amber-50/70 border border-amber-200/80 rounded-xl px-5 py-3 flex items-center gap-4">
            <svg viewBox="0 0 80 72" className="w-16 h-14" fill="none">
              <circle cx="52" cy="28" r="20" fill="#FDE68A" fillOpacity="0.65" />
              <path d="M22 66V20C22 14 27 10 33 10H50" stroke="#0F172A" strokeWidth="3.5" strokeLinecap="round" />
              <path d="M44 8H60L57 14H47L44 8Z" fill="#0F172A" />
              <ellipse cx="52" cy="15" rx="6" ry="2" fill="#F59E0B" />
              <polygon points="46,17 58,17 68,66 36,66" fill="#F59E0B" fillOpacity="0.22" />
            </svg>
            <div className="text-xs">
              <p className="font-extrabold text-slate-900">AI + Officer Triage</p>
              <p className="text-slate-600 mt-0.5">50m Spatial Clustering</p>
              <p className="text-amber-700 font-semibold mt-0.5">Multi-Phone Status Sync</p>
            </div>
          </div>
        </div>

        {/* Top KPI Strip */}
        <section className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="bg-white rounded-xl border border-slate-200 p-4 shadow-2xs flex items-center justify-between">
            <div>
              <p className="text-xs font-bold text-slate-500 uppercase tracking-wider">
                Total Active Reports
              </p>
              <p className="text-2xl font-extrabold text-slate-900 mt-1">
                {kpis.total}
              </p>
            </div>
            <div className="p-3 bg-amber-50 text-amber-700 rounded-xl border border-amber-100">
              <ClipboardList className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-red-200 p-4 shadow-2xs flex items-center justify-between">
            <div>
              <p className="text-xs font-bold text-red-600 uppercase tracking-wider">
                High Priority (Critical)
              </p>
              <p className="text-2xl font-extrabold text-red-700 mt-1">{kpis.high}</p>
            </div>
            <div className="p-3 bg-red-50 text-red-600 rounded-xl">
              <ShieldAlert className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-amber-200 p-4 shadow-2xs flex items-center justify-between">
            <div>
              <p className="text-xs font-bold text-amber-700 uppercase tracking-wider">
                Moderate Priority
              </p>
              <p className="text-2xl font-extrabold text-amber-800 mt-1">
                {kpis.moderate}
              </p>
            </div>
            <div className="p-3 bg-amber-50 text-amber-600 rounded-xl">
              <AlertTriangle className="w-6 h-6" />
            </div>
          </div>

          <div className="bg-white rounded-xl border border-emerald-200 p-4 shadow-2xs flex items-center justify-between">
            <div>
              <p className="text-xs font-bold text-emerald-700 uppercase tracking-wider">
                Resolved Cases
              </p>
              <p className="text-2xl font-extrabold text-emerald-800 mt-1">
                {kpis.resolved}
              </p>
            </div>
            <div className="p-3 bg-emerald-50 text-emerald-600 rounded-xl">
              <CheckCircle2 className="w-6 h-6" />
            </div>
          </div>
        </section>

        {/* Human-in-the-Loop AI Duplicate Selection & Unified Merge Banner */}
        {aiDuplicateClusters.length > 0 && (
          <section className="bg-amber-50 border-2 border-amber-400 rounded-2xl p-4 sm:p-5 space-y-4 shadow-xs">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center gap-2.5">
                <div className="p-2 rounded-lg bg-amber-500 text-white">
                  <Sparkles className="w-4 h-4" />
                </div>
                <div>
                  <h3 className="text-sm font-extrabold text-slate-900">
                    AI Spatial Similarity Alert — Select Reports to Consider as One Case
                  </h3>
                  <p className="text-xs text-slate-700">
                    Check the AI-matched reports you want to combine into one single case. Assigning or resolving that single case updates all selected citizens&apos; phones automatically.
                  </p>
                </div>
              </div>
            </div>

            <div className="space-y-3">
              {aiDuplicateClusters.map((cluster) => {
                const pid = cluster.primary.id;
                const chosenIds = selectedDupByCluster[pid] || [];
                const totalUnified = 1 + chosenIds.length;
                const allSelected = chosenIds.length === cluster.duplicates.length;

                return (
                  <div
                    key={pid}
                    className="bg-white rounded-xl border border-amber-300 p-4 space-y-3"
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2 pb-2.5 border-b border-slate-100">
                      <div className="space-y-0.5">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="px-2 py-0.5 rounded bg-slate-900 text-amber-300 font-mono font-bold text-[11px]">
                            Base Ticket #{pid}
                          </span>
                          <span className="text-xs font-extrabold text-slate-900">
                            {cluster.primary.citizen_name} ({cluster.primary.citizen_contact})
                          </span>
                          <span className="text-[11px] font-semibold text-amber-800 bg-amber-100 px-2 py-0.5 rounded">
                            {cluster.primary.area}
                          </span>
                        </div>
                        <p className="text-xs text-slate-600">
                          “{cluster.primary.description}”
                        </p>
                      </div>

                      <div className="flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => toggleSelectAllInCluster(cluster)}
                          className="px-3 py-1.5 rounded-lg border border-slate-300 bg-slate-50 hover:bg-slate-100 text-xs font-bold text-slate-800 cursor-pointer"
                        >
                          {allSelected ? 'Unselect All' : `Select All (${cluster.duplicates.length})`}
                        </button>
                        <button
                          type="button"
                          disabled={mergingClusterId === pid || chosenIds.length === 0}
                          onClick={() => handleVerifyAndMerge(cluster)}
                          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-lg bg-slate-900 hover:bg-amber-600 text-white text-xs font-extrabold shadow-xs cursor-pointer disabled:opacity-50"
                        >
                          <CheckCheck className="w-4 h-4 text-amber-400" />
                          {mergingClusterId === pid
                            ? 'Merging...'
                            : `Consider ${totalUnified} Selected as One Case (#${pid})`}
                        </button>
                      </div>
                    </div>

                    {/* Checkboxes for every AI-matched duplicate report */}
                    <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-2.5">
                      {cluster.duplicates.map((dup) => {
                        const checked = chosenIds.includes(dup.id);
                        return (
                          <label
                            key={dup.id}
                            className={`flex items-start gap-2.5 p-3 rounded-xl border cursor-pointer transition ${
                              checked
                                ? 'bg-amber-50/90 border-amber-500 text-slate-900'
                                : 'bg-slate-50 border-slate-200 text-slate-600'
                            }`}
                          >
                            <input
                              type="checkbox"
                              checked={checked}
                              onChange={() => toggleDuplicateSelection(pid, dup.id)}
                              className="mt-0.5 h-4 w-4 accent-amber-600 cursor-pointer"
                            />
                            <div className="min-w-0 flex-1 text-xs">
                              <div className="flex items-center justify-between gap-1">
                                <span className="font-mono font-extrabold text-slate-900">
                                  #{dup.id} • {dup.citizen_name}
                                </span>
                                <button
                                  type="button"
                                  onClick={(e) => {
                                    e.preventDefault();
                                    setSelectedComplaint(dup);
                                  }}
                                  className="text-[10px] font-bold text-amber-700 hover:underline"
                                >
                                  View
                                </button>
                              </div>
                              <p className="text-[11px] font-mono text-slate-500">
                                {dup.citizen_contact}
                              </p>
                              <p className="text-[11px] text-slate-700 truncate mt-0.5">
                                {dup.description}
                              </p>
                            </div>
                          </label>
                        );
                      })}
                    </div>
                  </div>
                );
              })}
            </div>
          </section>
        )}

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
                  className={`px-3.5 py-1.5 rounded-lg text-xs font-bold transition flex items-center gap-1.5 cursor-pointer ${
                    isActive
                      ? 'bg-slate-900 text-white shadow-2xs'
                      : 'bg-white text-slate-700 border border-slate-200 hover:bg-amber-50'
                  }`}
                >
                  {tab.label}
                  {tab.id === 'DUPLICATES' && aiDuplicateClusters.length > 0 && (
                    <span className="bg-amber-500 text-white text-[10px] px-1.5 py-0.2 rounded-full">
                      {aiDuplicateClusters.length}
                    </span>
                  )}
                  {tab.id === 'NEW_CASES' && unreadNotifications.length > 0 && (
                    <span className="bg-red-600 text-white text-[10px] px-1.5 py-0.2 rounded-full">
                      {unreadNotifications.length}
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
              className="text-xs bg-amber-100 hover:bg-amber-200 text-amber-900 font-bold px-3 py-1 rounded-full cursor-pointer"
            >
              Zone Filter: {selectedArea} ×
            </button>
          )}
        </div>

        {/* Main Split Grid: GIS Priority Map + Area Comparison */}
        <section className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          <div className="lg:col-span-8">
            <PriorityMap
              complaints={filteredComplaints}
              selectedComplaint={selectedComplaint}
              onSelectComplaint={setSelectedComplaint}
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
        <section className="bg-white rounded-xl border border-slate-200 shadow-2xs overflow-hidden">
          <div className="px-4 py-3 border-b border-slate-200 bg-white flex items-center justify-between">
            <h2 className="text-sm font-extrabold text-slate-900">
              Filtered Fault Queue ({filteredComplaints.length})
            </h2>
            <span className="text-xs text-slate-500">
              Click any ticket to Assign Technician or Resolve Case (syncs to all merged phones in 3s)
            </span>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="border-b border-slate-200 text-[11px] font-bold uppercase tracking-wider text-slate-500 bg-slate-50">
                  <th className="py-3 px-4">Ticket ID</th>
                  <th className="py-3 px-4">Priority</th>
                  <th className="py-3 px-4">Citizen / Merged Group</th>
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
                    let mergedNames = '';
                    try {
                      const parsed = JSON.parse(item.merged_reporters || '[]');
                      if (parsed.length > 1) {
                        mergedNames = Array.from(
                          new Set(parsed.map((r) => r.name).filter(Boolean))
                        ).join(', ');
                      }
                    } catch {
                      mergedNames = '';
                    }

                    return (
                      <tr
                        key={item.id}
                        onClick={() => setSelectedComplaint(item)}
                        className={`cursor-pointer transition ${
                          isSelected ? 'bg-amber-50/80' : 'hover:bg-slate-50'
                        }`}
                      >
                        <td className="py-3 px-4 font-extrabold text-slate-900 whitespace-nowrap">
                          <div className="flex items-center gap-1.5">
                            #{item.id}
                            {item.merged_count > 1 && (
                              <span className="inline-flex items-center gap-1 text-[10px] font-bold bg-amber-100 text-amber-900 border border-amber-300 px-1.5 py-0.5 rounded">
                                <Layers className="w-2.5 h-2.5" />
                                {item.merged_count} Merged
                              </span>
                            )}
                            {item.is_duplicate && (
                              <span className="inline-flex items-center gap-0.5 text-[10px] font-bold bg-red-50 text-red-700 border border-red-200 px-1.5 py-0.5 rounded">
                                <Copy className="w-2.5 h-2.5" />
                                AI Match
                              </span>
                            )}
                          </div>
                        </td>
                        <td className="py-3 px-4 whitespace-nowrap">
                          <span
                            className={`inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-bold ${
                              item.priority === 'HIGH'
                                ? 'bg-red-100 text-red-700'
                                : 'bg-amber-100 text-amber-800'
                            }`}
                          >
                            <span
                              className={`w-1.5 h-1.5 rounded-full ${
                                item.priority === 'HIGH'
                                  ? 'bg-red-600'
                                  : 'bg-amber-600'
                              }`}
                            />
                            {item.priority}
                          </span>
                        </td>
                        <td className="py-3 px-4 font-semibold text-slate-800">
                          <div>{mergedNames || item.citizen_name}</div>
                        </td>
                        <td className="py-3 px-4 text-slate-600 max-w-md truncate">
                          {item.description}
                        </td>
                        <td className="py-3 px-4 whitespace-nowrap">
                          <span
                            className={`px-2.5 py-0.5 rounded text-[11px] font-bold ${
                              item.status === 'RESOLVED'
                                ? 'bg-emerald-100 text-emerald-800'
                                : item.status === 'ASSIGNED'
                                ? 'bg-amber-100 text-amber-900'
                                : item.status === 'RE-OPENED'
                                ? 'bg-red-100 text-red-800'
                                : 'bg-slate-100 text-slate-700'
                            }`}
                          >
                            {item.status}
                          </span>
                        </td>
                        <td className="py-3 px-4 text-slate-700 font-medium whitespace-nowrap">
                          {item.assigned_technician || '—'}
                        </td>
                        <td className="py-3 px-4 text-right whitespace-nowrap">
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              setSelectedComplaint(item);
                            }}
                            className="inline-flex items-center gap-1 font-bold text-amber-700 hover:text-slate-900 cursor-pointer"
                          >
                            <Wrench className="w-3.5 h-3.5" />
                            Manage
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