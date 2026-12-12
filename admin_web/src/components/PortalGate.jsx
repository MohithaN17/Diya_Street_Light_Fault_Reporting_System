import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowRight,
  Bell,
  BellRing,
  Building2,
  ChevronLeft,
  KeyRound,
  Lock,
  MapPin,
  Radio,
  ShieldCheck,
  Sun,
  X,
} from 'lucide-react';
import {
  ALL_SUB_DIVISIONS,
  BENGALURU_CHIEF_ACCOUNT,
  BESCOM_DIVISIONS,
  DEMO_PASSWORD,
} from '../config/bescomZones';
import { fetchComplaints } from '../config/api';

function KarnatakaEmblem() {
  return (
    <div className="flex flex-col items-center">
      <div className="w-16 h-16 rounded-full bg-gradient-to-b from-amber-400 via-amber-500 to-red-600 p-0.5 shadow-md">
        <div className="w-full h-full rounded-full bg-white flex items-center justify-center border border-amber-200">
          <svg
            viewBox="0 0 64 64"
            className="w-10 h-10 text-amber-600"
            fill="currentColor"
            aria-label="Government of Karnataka Emblem"
          >
            <path d="M32 6l4 7h8l-5 6 2 8-9-4-9 4 2-8-5-6h8l4-7z" />
            <path d="M16 26c-5 2-8 7-7 13 3-3 6-4 10-3l4 8 9-3 9 3 4-8c4-1 7 0 10 3 1-6-2-11-7-13-4-2-9-1-12 2h-8c-3-3-8-4-12-2z" />
            <rect x="20" y="48" width="24" height="3.5" rx="1.5" />
            <rect x="24" y="53.5" width="16" height="3" rx="1.5" />
          </svg>
        </div>
      </div>
      <span className="mt-2.5 text-[11px] font-extrabold tracking-[0.2em] uppercase text-amber-800">
        Government of Karnataka
      </span>
    </div>
  );
}

function StreetlightIllustration() {
  return (
    <svg
      viewBox="0 0 260 120"
      className="w-60 h-28 mx-auto"
      fill="none"
      aria-hidden="true"
    >
      <circle cx="155" cy="48" r="42" fill="#FEF3C7" />
      <circle cx="155" cy="48" r="24" fill="#FDE68A" />
      <rect x="20" y="104" width="220" height="6" rx="3" fill="#E2E8F0" />
      <path
        d="M84 104V34C84 23 93 16 104 16H148"
        stroke="#1E293B"
        strokeWidth="5"
        strokeLinecap="round"
      />
      <rect x="78" y="92" width="12" height="12" rx="2" fill="#334155" />
      <path d="M138 12H172L166 24H144L138 12Z" fill="#0F172A" />
      <ellipse cx="155" cy="25" rx="11" ry="3.5" fill="#F59E0B" />
      <polygon points="145,27 165,27 192,104 118,104" fill="url(#lampBeam)" />
      <defs>
        <linearGradient id="lampBeam" x1="155" y1="27" x2="155" y2="104" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#F59E0B" stopOpacity="0.32" />
          <stop offset="100%" stopColor="#FEF3C7" stopOpacity="0.0" />
        </linearGradient>
      </defs>
    </svg>
  );
}

export default function PortalGate({ onAuthenticated }) {
  const [step, setStep] = useState('WELCOME');
  const [roleMode, setRoleMode] = useState('AREA');
  const [selectedDivisionId, setSelectedDivisionId] = useState(
    BESCOM_DIVISIONS[0].divisionId
  );
  const [selectedSubId, setSelectedSubId] = useState(
    BESCOM_DIVISIONS[0].subDivisions[0].id
  );
  const [officerIdInput, setOfficerIdInput] = useState(
    BESCOM_DIVISIONS[0].subDivisions[0].id
  );
  const [passwordInput, setPasswordInput] = useState('');
  const [errorMsg, setErrorMsg] = useState('');
  const [liveComplaints, setLiveComplaints] = useState([]);
  const [gateNewCasePopup, setGateNewCasePopup] = useState(null);

  const seenIdsRef = useRef(null);

  // Poll live backend complaints every 3s so newly reported locations & floating alerts appear on the gate
  useEffect(() => {
    let active = true;
    const syncLiveLocations = async () => {
      try {
        const res = await fetchComplaints();
        // Ignore offline fallback (id: 1042) so it never blocks real Render ticket IDs
        if (!active || res.isOfflineFallback || !Array.isArray(res.data)) return;

        const activeList = res.data.filter(
          (c) => c.status !== 'CLOSED' && !c.is_verified_merged
        );
        setLiveComplaints(activeList);

        if (seenIdsRef.current === null) {
          seenIdsRef.current = new Set(activeList.map((c) => Number(c.id)));
          // Also pop up immediately if a mobile case arrived within the last 3 minutes
          if (activeList.length > 0) {
            const newest = [...activeList].sort(
              (a, b) => Number(b.id) - Number(a.id)
            )[0];
            const createdMs = Date.parse(
              newest.created_at?.endsWith('Z')
                ? newest.created_at
                : `${newest.created_at}Z`
            );
            if (!Number.isNaN(createdMs) && Date.now() - createdMs < 3 * 60 * 1000) {
              setGateNewCasePopup(newest);
            }
          }
          return;
        }

        // Trigger popup for any brand-new ticket ID arriving while PortalGate is open
        const brandNew = activeList
          .filter((c) => !seenIdsRef.current.has(Number(c.id)))
          .sort((a, b) => Number(b.id) - Number(a.id));

        activeList.forEach((c) => seenIdsRef.current.add(Number(c.id)));

        if (brandNew.length > 0) {
          setGateNewCasePopup(brandNew[0]);
        }
      } catch {
        // Ignore transient network errors on login screen
      }
    };
    syncLiveLocations();
    const timer = setInterval(syncLiveLocations, 3000);
    return () => {
      active = false;
      clearInterval(timer);
    };
  }, []);

  // Build dynamic location entries for any newly reported areas outside the hardcoded Bengaluru list
  const dynamicLocations = useMemo(() => {
    const grouped = {};
    liveComplaints.forEach((c) => {
      const rawArea = (c.area || '').trim();
      if (!rawArea) return;
      const matchesStatic = ALL_SUB_DIVISIONS.some(
        (s) =>
          s.name.toLowerCase() === rawArea.toLowerCase() ||
          rawArea.toLowerCase().includes(s.name.split('&')[0].trim().toLowerCase())
      );
      if (matchesStatic) return;

      const key = rawArea.toLowerCase();
      if (!grouped[key]) {
        const slug = rawArea
          .toUpperCase()
          .replace(/[^A-Z0-9]+/g, '-')
          .replace(/^-|-$/g, '')
          .slice(0, 14);
        grouped[key] = {
          id: `LIVE-${slug || 'CAMPUS'}`,
          name: rawArea,
          divisionName: 'Live Field / Campus Zone',
          circle: 'Auto-Discovered GPS',
          lat: c.latitude || 12.9716,
          lng: c.longitude || 77.5946,
          count: 0,
          isDynamic: true,
        };
      }
      grouped[key].count += 1;
    });
    return Object.values(grouped);
  }, [liveComplaints]);

  // Count active cases per static sub-division to display "NEW CASE FOUND" badges
  const staticCaseCounts = useMemo(() => {
    const counts = {};
    ALL_SUB_DIVISIONS.forEach((s) => {
      const prefix = s.name.split('&')[0].trim().toLowerCase();
      counts[s.id] = liveComplaints.filter((c) => {
        const a = (c.area || '').toLowerCase();
        return a === s.name.toLowerCase() || a.includes(prefix);
      }).length;
    });
    return counts;
  }, [liveComplaints]);

  const activeDivision = useMemo(
    () =>
      BESCOM_DIVISIONS.find((d) => d.divisionId === selectedDivisionId) ||
      BESCOM_DIVISIONS[0],
    [selectedDivisionId]
  );

  const handleJumpToPopupLocation = (complaint) => {
    const rawArea = (complaint.area || '').trim().toLowerCase();
    setStep('AUTH');
    setRoleMode('AREA');
    setErrorMsg('');

    // 1. Check static BESCOM sub-divisions
    const matchedStatic = ALL_SUB_DIVISIONS.find(
      (s) =>
        s.name.toLowerCase() === rawArea ||
        rawArea.includes(s.name.split('&')[0].trim().toLowerCase())
    );
    if (matchedStatic) {
      const parentDiv = BESCOM_DIVISIONS.find((d) =>
        d.subDivisions.some((sub) => sub.id === matchedStatic.id)
      );
      if (parentDiv) setSelectedDivisionId(parentDiv.divisionId);
      setSelectedSubId(matchedStatic.id);
      setOfficerIdInput(matchedStatic.id);
      setPasswordInput(DEMO_PASSWORD);
      setGateNewCasePopup(null);
      return;
    }

    // 2. Check live auto-discovered locations
    const matchedDynamic = dynamicLocations.find(
      (d) => d.name.toLowerCase() === rawArea
    );
    if (matchedDynamic) {
      setSelectedSubId(matchedDynamic.id);
      setOfficerIdInput(matchedDynamic.id);
      setPasswordInput(DEMO_PASSWORD);
      setGateNewCasePopup(null);
      return;
    }

    // 3. Fallback to Full Bengaluru Chief view if area name is brand new
    setRoleMode('CHIEF');
    setOfficerIdInput(BENGALURU_CHIEF_ACCOUNT.id);
    setPasswordInput(DEMO_PASSWORD);
    setGateNewCasePopup(null);
  };

  const handleRoleSwitch = (nextRole) => {
    setRoleMode(nextRole);
    setErrorMsg('');
    if (nextRole === 'CHIEF') {
      setOfficerIdInput(BENGALURU_CHIEF_ACCOUNT.id);
    } else {
      setOfficerIdInput(selectedSubId);
    }
  };

  const handleDivisionChange = (divId) => {
    setSelectedDivisionId(divId);
    setErrorMsg('');
    const foundDiv = BESCOM_DIVISIONS.find((d) => d.divisionId === divId);
    const firstSub = foundDiv?.subDivisions[0];
    if (firstSub) {
      setSelectedSubId(firstSub.id);
      setOfficerIdInput(firstSub.id);
    }
  };

  const handleSubDivisionChange = (subId) => {
    setSelectedSubId(subId);
    setOfficerIdInput(subId);
    setErrorMsg('');
  };

  const handleLoginSubmit = (e) => {
    e.preventDefault();
    setErrorMsg('');

    const cleanId = officerIdInput.trim().toUpperCase();
    if (passwordInput !== DEMO_PASSWORD) {
      setErrorMsg('Invalid password. Enter the demo password: 12345678');
      return;
    }

    if (roleMode === 'CHIEF') {
      if (cleanId !== BENGALURU_CHIEF_ACCOUNT.id) {
        setErrorMsg(
          `Invalid Bengaluru Chief ID. Expected: ${BENGALURU_CHIEF_ACCOUNT.id}`
        );
        return;
      }
      onAuthenticated({
        role: 'CHIEF',
        id: BENGALURU_CHIEF_ACCOUNT.id,
        title: BENGALURU_CHIEF_ACCOUNT.title,
        subtitle: BENGALURU_CHIEF_ACCOUNT.officer,
        subDivisionName: null,
        centerLat: 12.9716,
        centerLng: 77.5946,
      });
      return;
    }

    // Match either a static BESCOM sub-division OR a live auto-discovered location
    const matchedDynamic = dynamicLocations.find((d) => d.id === cleanId);
    if (matchedDynamic) {
      onAuthenticated({
        role: 'AREA',
        id: matchedDynamic.id,
        title: matchedDynamic.name,
        subtitle: `${matchedDynamic.divisionName} (${matchedDynamic.circle})`,
        subDivisionName: matchedDynamic.name,
        divisionName: matchedDynamic.divisionName,
        centerLat: matchedDynamic.lat,
        centerLng: matchedDynamic.lng,
      });
      return;
    }

    const matchedSub = ALL_SUB_DIVISIONS.find((s) => s.id === cleanId);
    if (!matchedSub) {
      setErrorMsg(
        `Invalid Area ID "${cleanId}". Select a location from the list above.`
      );
      return;
    }

    onAuthenticated({
      role: 'AREA',
      id: matchedSub.id,
      title: matchedSub.name,
      subtitle: `${matchedSub.divisionName} (${matchedSub.circle})`,
      subDivisionName: matchedSub.name,
      divisionName: matchedSub.divisionName,
      centerLat: matchedSub.lat,
      centerLng: matchedSub.lng,
    });
  };

  const renderFloatingBanner = () =>
    gateNewCasePopup ? (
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
                    New Case Registered • Ticket #{gateNewCasePopup.id}
                  </p>
                </div>
                <p className="text-sm font-extrabold text-white mt-0.5">
                  {gateNewCasePopup.area}
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => setGateNewCasePopup(null)}
              className="p-1 text-slate-400 hover:text-white cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          </div>

          <div className="mt-2.5 bg-slate-800/90 rounded-xl p-2.5 text-xs space-y-1 border border-slate-700">
            <p className="text-slate-200">
              <span className="text-slate-400">Citizen:</span>{' '}
              <strong className="text-amber-300">
                {gateNewCasePopup.citizen_name || 'Citizen'}
              </strong>{' '}
              ({gateNewCasePopup.citizen_contact})
            </p>
            <p className="text-slate-300 line-clamp-2">
              {gateNewCasePopup.description}
            </p>
          </div>

          <div className="mt-3 flex items-center justify-end gap-2">
            <button
              type="button"
              onClick={() => setGateNewCasePopup(null)}
              className="px-3 py-1.5 rounded-lg text-xs font-semibold text-slate-300 hover:text-white cursor-pointer"
            >
              Dismiss
            </button>
            <button
              type="button"
              onClick={() => handleJumpToPopupLocation(gateNewCasePopup)}
              className="px-3.5 py-1.5 rounded-lg bg-amber-400 hover:bg-amber-300 text-slate-950 text-xs font-extrabold cursor-pointer"
            >
              Select Location &amp; Auto-Fill
            </button>
          </div>
        </div>
      </div>
    ) : null;

  if (step === 'WELCOME') {
    return (
      <div className="min-h-screen bg-white text-slate-900 flex flex-col justify-between relative overflow-hidden">
        {renderFloatingBanner()}
        <div className="h-2 w-full bg-gradient-to-r from-amber-400 via-amber-500 to-red-600" />
        <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top,rgba(251,191,36,0.14),transparent_62%)]" />

        <main className="relative z-10 max-w-3xl mx-auto px-6 py-10 flex flex-col items-center text-center my-auto">
          <KarnatakaEmblem />

          <div className="mt-4 px-5 py-2.5 rounded-2xl bg-amber-50 border border-amber-200 shadow-xs">
            <p className="text-xs sm:text-sm font-extrabold tracking-wide uppercase text-amber-900">
              BESCOM &amp; BBMP Electrical Street Lighting Wing • Bengaluru
            </p>
            <p className="text-[11px] text-slate-600 mt-0.5">
              Bangalore Electricity Supply Company Limited • Civic Illumination Command
            </p>
          </div>

          <div className="mt-6 bg-white rounded-3xl p-6 shadow-lg border border-slate-200 flex flex-col sm:flex-row items-center gap-6">
            <img
              src="/diya-logo.png"
              alt="DIYA — Street Light Fault Reporting System"
              className="w-36 h-36 object-contain"
            />
            <div className="border-t sm:border-t-0 sm:border-l border-slate-200 pt-4 sm:pt-0 sm:pl-6 text-left">
              <StreetlightIllustration />
              <div className="mt-2 flex items-center gap-1.5 text-xs font-bold text-amber-700">
                <Sun className="w-4 h-4 text-amber-500" />
                <span>Smart Grid &amp; Citizen Geotag Triage</span>
              </div>
            </div>
          </div>

          <h1 className="mt-7 text-2xl sm:text-4xl font-extrabold tracking-tight text-slate-900">
            Bengaluru Smart Street Light Command Portal
          </h1>
          <p className="mt-3 text-sm sm:text-base text-slate-600 max-w-xl leading-relaxed">
            Real-time GIS fault triage, human-verified AI duplicate clustering,
            and instant Fast2SMS field technician dispatch across Bengaluru &amp; live campus zones.
          </p>

          <button
            type="button"
            onClick={() => setStep('AUTH')}
            className="mt-8 inline-flex items-center gap-3 px-8 py-4 rounded-2xl bg-slate-900 hover:bg-amber-600 text-white font-bold text-base shadow-lg transition transform hover:-translate-y-0.5 cursor-pointer"
          >
            Enter Command Portal
            <ArrowRight className="w-5 h-5" />
          </button>
        </main>

        <footer className="relative z-10 border-t border-slate-200 bg-slate-50 py-4 px-6 text-center text-xs text-slate-500">
          DIYA Municipal Operations • Bengaluru Urban District, Karnataka
        </footer>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-50 text-slate-900 flex flex-col">
      {renderFloatingBanner()}
      <div className="h-2 w-full bg-gradient-to-r from-amber-400 via-amber-500 to-red-600" />

      <div className="max-w-4xl w-full mx-auto px-4 sm:px-6 py-8 my-auto">
        <button
          type="button"
          onClick={() => setStep('WELCOME')}
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-slate-600 hover:text-amber-700 mb-6 cursor-pointer"
        >
          <ChevronLeft className="w-4 h-4" />
          Back to Official Welcome Screen
        </button>

        <div className="flex flex-wrap items-center justify-between gap-4 bg-white border border-slate-200 rounded-2xl p-4 mb-6 shadow-xs">
          <div className="flex items-center gap-3.5">
            <img
              src="/diya-logo.png"
              alt="DIYA Logo"
              className="w-12 h-12 rounded-xl bg-amber-50 p-1 object-contain border border-amber-200"
            />
            <div>
              <p className="text-[11px] font-bold uppercase tracking-wider text-amber-700">
                Government of Karnataka • BESCOM Bengaluru
              </p>
              <h2 className="text-lg font-bold text-slate-900">
                Select Location &amp; Authenticate
              </h2>
            </div>
          </div>

          <span className="text-xs bg-amber-50 text-amber-900 border border-amber-200 px-3 py-1.5 rounded-lg font-mono">
            Demo Password: <strong>12345678</strong>
          </span>
        </div>

        {/* Two Jurisdiction Mode Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
          <button
            type="button"
            onClick={() => handleRoleSwitch('CHIEF')}
            className={`text-left p-5 rounded-2xl border-2 transition cursor-pointer bg-white ${
              roleMode === 'CHIEF'
                ? 'border-amber-500 ring-2 ring-amber-500/15 shadow-sm'
                : 'border-slate-200 hover:border-slate-300'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="p-2.5 rounded-xl bg-amber-100 text-amber-700">
                <Building2 className="w-6 h-6" />
              </div>
              <span className="font-mono text-xs font-bold px-2.5 py-1 rounded-md bg-slate-100 text-slate-800 border border-slate-200">
                ID: {BENGALURU_CHIEF_ACCOUNT.id}
              </span>
            </div>
            <h3 className="mt-3 text-base font-bold text-slate-900">
              Full Bengaluru &amp; All Zones In-Charge
            </h3>
            <p className="mt-1 text-xs text-slate-600 leading-relaxed">
              City-wide summary across all 10 BESCOM divisions and live auto-discovered locations.
            </p>
          </button>

          <button
            type="button"
            onClick={() => handleRoleSwitch('AREA')}
            className={`text-left p-5 rounded-2xl border-2 transition cursor-pointer bg-white ${
              roleMode === 'AREA'
                ? 'border-slate-900 ring-2 ring-slate-900/10 shadow-sm'
                : 'border-slate-200 hover:border-slate-300'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="p-2.5 rounded-xl bg-slate-900 text-amber-400">
                <MapPin className="w-6 h-6" />
              </div>
              <span className="text-xs font-semibold px-2.5 py-1 rounded-md bg-amber-50 text-amber-800 border border-amber-200">
                10 Divisions + Live GPS
              </span>
            </div>
            <h3 className="mt-3 text-base font-bold text-slate-900">
              Area / Sub-Division In-Charge
            </h3>
            <p className="mt-1 text-xs text-slate-600 leading-relaxed">
              Select a specific location (or any newly reported college/campus area) to inspect live alerts &amp; AI clusters.
            </p>
          </button>
        </div>

        {/* Jurisdiction Picker + Login Form */}
        <form
          onSubmit={handleLoginSubmit}
          className="bg-white border border-slate-200 rounded-2xl p-6 space-y-5 shadow-sm"
        >
          {roleMode === 'AREA' ? (
            <div className="space-y-4">
              <div>
                <label className="block text-xs font-bold uppercase tracking-wider text-slate-600 mb-2">
                  1. Select BESCOM Division (10 Bengaluru Zones)
                </label>
                <select
                  value={selectedDivisionId}
                  onChange={(e) => handleDivisionChange(e.target.value)}
                  className="w-full rounded-xl bg-white border border-slate-300 px-3.5 py-2.5 text-sm font-medium text-slate-900 focus:border-amber-500 focus:outline-hidden"
                >
                  {BESCOM_DIVISIONS.map((div) => (
                    <option key={div.divisionId} value={div.divisionId}>
                      {div.divisionName} ({div.circle})
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-xs font-bold uppercase tracking-wider text-slate-600 mb-2">
                  2. Select Specific Location / Sub-Division
                </label>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                  {activeDivision.subDivisions.map((sub) => {
                    const isPicked = sub.id === selectedSubId;
                    const count = staticCaseCounts[sub.id] || 0;
                    return (
                      <button
                        key={sub.id}
                        type="button"
                        onClick={() => handleSubDivisionChange(sub.id)}
                        className={`flex items-start justify-between gap-2 p-3 rounded-xl border text-left transition cursor-pointer ${
                          isPicked
                            ? 'bg-amber-50 border-amber-500 text-slate-900 shadow-2xs'
                            : 'bg-white border-slate-200 text-slate-700 hover:bg-slate-50'
                        }`}
                      >
                        <div>
                          <div className="text-xs font-semibold leading-snug">
                            {sub.name}
                          </div>
                          {count > 0 && (
                            <span className="mt-1 inline-flex items-center gap-1 text-[10px] font-extrabold text-red-700 bg-red-50 border border-red-200 px-2 py-0.5 rounded-full">
                              <BellRing className="w-2.5 h-2.5" />
                              NEW CASE FOUND ({count})
                            </span>
                          )}
                        </div>
                        <span className="shrink-0 font-mono text-[11px] font-bold px-2 py-0.5 rounded bg-slate-900 text-amber-300">
                          {sub.id}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Dynamic Live Locations Discovered from Mobile Reports */}
              {dynamicLocations.length > 0 && (
                <div className="pt-3 border-t border-amber-200">
                  <div className="flex items-center gap-2 mb-2.5">
                    <Radio className="w-4 h-4 text-red-600 animate-pulse" />
                    <span className="text-xs font-extrabold uppercase tracking-wider text-red-700">
                      Live New Locations Detected from Mobile Reports
                    </span>
                  </div>
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    {dynamicLocations.map((loc) => {
                      const isPicked = loc.id === selectedSubId;
                      return (
                        <button
                          key={loc.id}
                          type="button"
                          onClick={() => handleSubDivisionChange(loc.id)}
                          className={`flex items-start justify-between gap-2 p-3.5 rounded-xl border-2 text-left transition cursor-pointer ${
                            isPicked
                              ? 'bg-amber-100/80 border-amber-600 text-slate-900 shadow-xs'
                              : 'bg-amber-50/50 border-amber-300 text-slate-800 hover:bg-amber-50'
                          }`}
                        >
                          <div>
                            <div className="text-xs font-extrabold text-slate-900 leading-snug">
                              {loc.name}
                            </div>
                            <span className="mt-1 inline-flex items-center gap-1 text-[10px] font-extrabold text-white bg-red-600 px-2 py-0.5 rounded-full">
                              <BellRing className="w-2.5 h-2.5" />
                              NEW CASE FOUND ({loc.count})
                            </span>
                          </div>
                          <span className="shrink-0 font-mono text-[11px] font-bold px-2 py-0.5 rounded bg-slate-900 text-amber-300">
                            {loc.id}
                          </span>
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>
          ) : (
            <div className="p-4 rounded-xl bg-amber-50 border border-amber-200 flex items-center justify-between gap-3">
              <div>
                <p className="text-xs font-bold text-amber-800 uppercase">
                  Bengaluru Metropolitan Headquarters Access
                </p>
                <p className="text-sm font-bold text-slate-900 mt-0.5">
                  {BENGALURU_CHIEF_ACCOUNT.title}
                </p>
              </div>
              <span className="font-mono text-xs font-bold px-3 py-1.5 rounded-lg bg-slate-900 text-amber-300">
                {BENGALURU_CHIEF_ACCOUNT.id}
              </span>
            </div>
          )}

          {/* Officer ID + Password Inputs */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-3 border-t border-slate-200">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1.5">
                Jurisdiction Unique ID
              </label>
              <div className="relative">
                <KeyRound className="w-4 h-4 text-slate-400 absolute left-3.5 top-3" />
                <input
                  type="text"
                  required
                  value={officerIdInput}
                  onChange={(e) => setOfficerIdInput(e.target.value)}
                  placeholder="e.g. BLR-JYN-01 or LIVE-RNSIT"
                  className="w-full rounded-xl bg-white border border-slate-300 pl-10 pr-3.5 py-2.5 font-mono text-sm text-slate-900 focus:border-amber-500 focus:outline-hidden"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1.5">
                Officer Password
              </label>
              <div className="relative">
                <Lock className="w-4 h-4 text-slate-400 absolute left-3.5 top-3" />
                <input
                  type="password"
                  required
                  value={passwordInput}
                  onChange={(e) => setPasswordInput(e.target.value)}
                  placeholder="Enter 12345678"
                  className="w-full rounded-xl bg-white border border-slate-300 pl-10 pr-3.5 py-2.5 text-sm text-slate-900 focus:border-amber-500 focus:outline-hidden"
                />
              </div>
              <button
                type="button"
                onClick={() => setPasswordInput(DEMO_PASSWORD)}
                className="mt-1.5 text-[11px] font-bold text-amber-700 hover:underline cursor-pointer"
              >
                Auto-fill demo password (12345678)
              </button>
            </div>
          </div>

          {errorMsg && (
            <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-xs font-semibold text-red-700">
              {errorMsg}
            </div>
          )}

          <button
            type="submit"
            className="w-full py-3.5 rounded-xl bg-slate-900 hover:bg-amber-600 text-white font-bold text-sm shadow-md transition flex items-center justify-center gap-2 cursor-pointer"
          >
            <ShieldCheck className="w-4 h-4 text-amber-400" />
            Access DIYA Dashboard
          </button>
        </form>
      </div>
    </div>
  );
}