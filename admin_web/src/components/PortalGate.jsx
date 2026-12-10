import React, { useMemo, useState } from 'react';
import {
  ArrowRight,
  Building2,
  CheckCircle2,
  ChevronLeft,
  KeyRound,
  Lock,
  MapPin,
  ShieldCheck,
} from 'lucide-react';
import {
  ALL_SUB_DIVISIONS,
  BENGALURU_CHIEF_ACCOUNT,
  BESCOM_DIVISIONS,
  DEMO_PASSWORD,
} from '../config/bescomZones';

function KarnatakaEmblem() {
  return (
    <div className="flex flex-col items-center">
      <div className="w-16 h-16 rounded-full bg-gradient-to-b from-amber-300 via-amber-400 to-red-600 p-0.5 shadow-lg shadow-amber-500/20">
        <div className="w-full h-full rounded-full bg-slate-950 flex items-center justify-center border border-amber-300/60">
          <svg
            viewBox="0 0 64 64"
            className="w-10 h-10 text-amber-400"
            fill="currentColor"
            aria-label="Government of Karnataka Emblem"
          >
            {/* Stylized Gandaberunda / State Crest Silhouette */}
            <path d="M32 6l4 7h8l-5 6 2 8-9-4-9 4 2-8-5-6h8l4-7z" />
            <path d="M16 26c-5 2-8 7-7 13 3-3 6-4 10-3l4 8 9-3 9 3 4-8c4-1 7 0 10 3 1-6-2-11-7-13-4-2-9-1-12 2h-8c-3-3-8-4-12-2z" />
            <rect x="20" y="48" width="24" height="3.5" rx="1.5" />
            <rect x="24" y="53.5" width="16" height="3" rx="1.5" />
          </svg>
        </div>
      </div>
      <span className="mt-2 text-[11px] font-bold tracking-[0.22em] uppercase text-amber-300">
        Government of Karnataka
      </span>
    </div>
  );
}

export default function PortalGate({ onAuthenticated }) {
  const [step, setStep] = useState('WELCOME'); // 'WELCOME' | 'AUTH'
  const [roleMode, setRoleMode] = useState('AREA'); // 'CHIEF' | 'AREA'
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

  const activeDivision = useMemo(
    () =>
      BESCOM_DIVISIONS.find((d) => d.divisionId === selectedDivisionId) ||
      BESCOM_DIVISIONS[0],
    [selectedDivisionId]
  );

  const activeSubDivision = useMemo(
    () =>
      activeDivision.subDivisions.find((s) => s.id === selectedSubId) ||
      activeDivision.subDivisions[0],
    [activeDivision, selectedSubId]
  );

  const handleRoleSwitch = (nextRole) => {
    setRoleMode(nextRole);
    setErrorMsg('');
    if (nextRole === 'CHIEF') {
      setOfficerIdInput(BENGALURU_CHIEF_ACCOUNT.id);
    } else {
      setOfficerIdInput(activeSubDivision.id);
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

    const matchedSub = ALL_SUB_DIVISIONS.find((s) => s.id === cleanId);
    if (!matchedSub) {
      setErrorMsg(
        `Invalid Area ID "${cleanId}". Select a sub-division from the list above.`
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

  if (step === 'WELCOME') {
    return (
      <div className="min-h-screen bg-slate-950 text-white flex flex-col justify-between relative overflow-hidden">
        {/* Karnataka Yellow-Red Accent Top Ribbon */}
        <div className="h-2 w-full bg-gradient-to-r from-amber-400 via-yellow-400 to-red-600" />

        {/* Subtle Radial Glow */}
        <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top,rgba(251,191,36,0.12),transparent_60%)]" />

        <main className="relative z-10 max-w-3xl mx-auto px-6 py-12 flex flex-col items-center text-center my-auto">
          <KarnatakaEmblem />

          {/* Highlighted BESCOM / BBMP Authority Banner */}
          <div className="mt-5 px-5 py-2.5 rounded-2xl bg-gradient-to-r from-amber-500/20 via-yellow-500/15 to-red-500/20 border border-amber-400/40 shadow-md">
            <p className="text-xs sm:text-sm font-extrabold tracking-wide uppercase text-amber-200">
              BESCOM &amp; BBMP Electrical Street Lighting Wing — Bengaluru
            </p>
            <p className="text-[11px] text-slate-300 mt-0.5">
              Bangalore Electricity Supply Company Limited • Urban Infrastructure Operations
            </p>
          </div>

          {/* DIYA Logo Card */}
          <div className="mt-8 bg-white rounded-3xl p-5 shadow-2xl shadow-amber-500/10 border-2 border-amber-300/60">
            <img
              src="/diya-logo.png"
              alt="DIYA — Street Light Fault Reporting System"
              className="w-44 h-44 sm:w-52 sm:h-52 object-contain mx-auto"
            />
          </div>

          <h1 className="mt-7 text-2xl sm:text-4xl font-extrabold tracking-tight text-white">
            Bengaluru Smart Street Light Command Portal
          </h1>
          <p className="mt-3 text-sm sm:text-base text-slate-300 max-w-xl leading-relaxed">
            Centralized GIS fault triage, AI safety prioritization, and rapid field
            technician dispatch across Bengaluru BESCOM divisions.
          </p>

          <button
            type="button"
            onClick={() => setStep('AUTH')}
            className="mt-8 inline-flex items-center gap-3 px-8 py-4 rounded-2xl bg-gradient-to-r from-amber-400 to-yellow-500 hover:from-amber-300 hover:to-yellow-400 text-slate-950 font-extrabold text-base shadow-xl shadow-amber-500/25 transition transform hover:-translate-y-0.5 cursor-pointer"
          >
            Enter Command Portal
            <ArrowRight className="w-5 h-5" />
          </button>
        </main>

        <footer className="relative z-10 border-t border-slate-800/80 py-4 px-6 text-center text-xs text-slate-400">
          DIYA Municipal Operations • Bengaluru Urban District, Karnataka
        </footer>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-slate-950 text-white flex flex-col">
      <div className="h-2 w-full bg-gradient-to-r from-amber-400 via-yellow-400 to-red-600" />

      <div className="max-w-4xl w-full mx-auto px-4 sm:px-6 py-8 my-auto">
        <button
          type="button"
          onClick={() => setStep('WELCOME')}
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-slate-400 hover:text-amber-300 mb-6 cursor-pointer"
        >
          <ChevronLeft className="w-4 h-4" />
          Back to Official Welcome Screen
        </button>

        {/* Top Authority Strip */}
        <div className="flex flex-wrap items-center justify-between gap-4 bg-slate-900 border border-slate-800 rounded-2xl p-4 mb-6">
          <div className="flex items-center gap-3.5">
            <img
              src="/diya-logo.png"
              alt="DIYA Logo"
              className="w-12 h-12 rounded-xl bg-white p-1 object-contain"
            />
            <div>
              <p className="text-[11px] font-bold uppercase tracking-wider text-amber-300">
                Government of Karnataka • BESCOM Bengaluru
              </p>
              <h2 className="text-lg font-bold text-white">
                Select Jurisdiction &amp; Authenticate
              </h2>
            </div>
          </div>

          <span className="text-xs bg-slate-800 text-slate-300 border border-slate-700 px-3 py-1.5 rounded-lg font-mono">
            Demo Password: <strong className="text-amber-300">12345678</strong>
          </span>
        </div>

        {/* Two Jurisdiction Mode Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6">
          <button
            type="button"
            onClick={() => handleRoleSwitch('CHIEF')}
            className={`text-left p-5 rounded-2xl border-2 transition cursor-pointer ${
              roleMode === 'CHIEF'
                ? 'bg-amber-500/15 border-amber-400 shadow-lg shadow-amber-500/10'
                : 'bg-slate-900 border-slate-800 hover:border-slate-700'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="p-2.5 rounded-xl bg-amber-400/20 text-amber-300">
                <Building2 className="w-6 h-6" />
              </div>
              <span className="font-mono text-xs font-bold px-2.5 py-1 rounded-md bg-slate-950 text-amber-300 border border-amber-400/40">
                ID: {BENGALURU_CHIEF_ACCOUNT.id}
              </span>
            </div>
            <h3 className="mt-3 text-base font-bold text-white">
              Full Bengaluru In-Charge
            </h3>
            <p className="mt-1 text-xs text-slate-400 leading-relaxed">
              City-wide summary across all 10 BESCOM divisions, zone comparisons,
              and overall Bengaluru fault analytics.
            </p>
          </button>

          <button
            type="button"
            onClick={() => handleRoleSwitch('AREA')}
            className={`text-left p-5 rounded-2xl border-2 transition cursor-pointer ${
              roleMode === 'AREA'
                ? 'bg-cyan-500/15 border-cyan-400 shadow-lg shadow-cyan-500/10'
                : 'bg-slate-900 border-slate-800 hover:border-slate-700'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="p-2.5 rounded-xl bg-cyan-400/20 text-cyan-300">
                <MapPin className="w-6 h-6" />
              </div>
              <span className="text-xs font-semibold px-2.5 py-1 rounded-md bg-slate-950 text-cyan-300 border border-cyan-400/40">
                10 BESCOM Divisions
              </span>
            </div>
            <h3 className="mt-3 text-base font-bold text-white">
              Area / Sub-Division In-Charge
            </h3>
            <p className="mt-1 text-xs text-slate-400 leading-relaxed">
              Select a specific Bengaluru division (Jayanagar, Vijayanagar,
              Whitefield, etc.) and street sub-division to manage local faults.
            </p>
          </button>
        </div>

        {/* Jurisdiction Picker + Login Form */}
        <form
          onSubmit={handleLoginSubmit}
          className="bg-slate-900 border border-slate-800 rounded-2xl p-6 space-y-5 shadow-xl"
        >
          {roleMode === 'AREA' ? (
            <div className="space-y-4">
              <div>
                <label className="block text-xs font-semibold uppercase tracking-wider text-slate-400 mb-2">
                  1. Select BESCOM Division (10 Bengaluru Zones)
                </label>
                <select
                  value={selectedDivisionId}
                  onChange={(e) => handleDivisionChange(e.target.value)}
                  className="w-full rounded-xl bg-slate-950 border border-slate-700 px-3.5 py-2.5 text-sm text-white focus:border-cyan-400 focus:outline-hidden"
                >
                  {BESCOM_DIVISIONS.map((div) => (
                    <option key={div.divisionId} value={div.divisionId}>
                      {div.divisionName} ({div.circle})
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-xs font-semibold uppercase tracking-wider text-slate-400 mb-2">
                  2. Select Sub-Division / Street Jurisdiction (Unique ID Shown)
                </label>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                  {activeDivision.subDivisions.map((sub) => {
                    const isPicked = sub.id === selectedSubId;
                    return (
                      <button
                        key={sub.id}
                        type="button"
                        onClick={() => handleSubDivisionChange(sub.id)}
                        className={`flex items-start justify-between gap-2 p-3 rounded-xl border text-left transition cursor-pointer ${
                          isPicked
                            ? 'bg-cyan-500/15 border-cyan-400 text-white'
                            : 'bg-slate-950/80 border-slate-800 text-slate-300 hover:border-slate-700'
                        }`}
                      >
                        <div className="text-xs font-medium leading-snug">
                          {sub.name}
                        </div>
                        <span className="shrink-0 font-mono text-[11px] font-bold px-2 py-0.5 rounded bg-slate-800 text-cyan-300 border border-slate-700">
                          {sub.id}
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>
            </div>
          ) : (
            <div className="p-4 rounded-xl bg-amber-500/10 border border-amber-400/30 flex items-center justify-between gap-3">
              <div>
                <p className="text-xs font-bold text-amber-300 uppercase">
                  Bengaluru Metropolitan Headquarters Access
                </p>
                <p className="text-sm font-semibold text-white mt-0.5">
                  {BENGALURU_CHIEF_ACCOUNT.title}
                </p>
              </div>
              <span className="font-mono text-xs font-bold px-3 py-1.5 rounded-lg bg-slate-950 text-amber-300 border border-amber-400/40">
                {BENGALURU_CHIEF_ACCOUNT.id}
              </span>
            </div>
          )}

          {/* Officer ID + Password Inputs */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2 border-t border-slate-800">
            <div>
              <label className="block text-xs font-semibold text-slate-300 mb-1.5">
                Jurisdiction Unique ID
              </label>
              <div className="relative">
                <KeyRound className="w-4 h-4 text-slate-400 absolute left-3.5 top-3" />
                <input
                  type="text"
                  required
                  value={officerIdInput}
                  onChange={(e) => setOfficerIdInput(e.target.value)}
                  placeholder="e.g. BLR-JYN-01"
                  className="w-full rounded-xl bg-slate-950 border border-slate-700 pl-10 pr-3.5 py-2.5 font-mono text-sm text-white focus:border-amber-400 focus:outline-hidden"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-300 mb-1.5">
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
                  className="w-full rounded-xl bg-slate-950 border border-slate-700 pl-10 pr-3.5 py-2.5 text-sm text-white focus:border-amber-400 focus:outline-hidden"
                />
              </div>
              <button
                type="button"
                onClick={() => setPasswordInput(DEMO_PASSWORD)}
                className="mt-1.5 text-[11px] font-semibold text-amber-300 hover:underline cursor-pointer"
              >
                Auto-fill demo password (12345678)
              </button>
            </div>
          </div>

          {errorMsg && (
            <div className="p-3 rounded-xl bg-red-500/15 border border-red-500/40 text-xs font-medium text-red-200">
              {errorMsg}
            </div>
          )}

          <button
            type="submit"
            className="w-full py-3 rounded-xl bg-gradient-to-r from-amber-400 to-yellow-500 hover:from-amber-300 hover:to-yellow-400 text-slate-950 font-extrabold text-sm shadow-lg transition flex items-center justify-center gap-2 cursor-pointer"
          >
            <ShieldCheck className="w-4 h-4" />
            Access DIYA Dashboard
          </button>
        </form>
      </div>
    </div>
  );
}