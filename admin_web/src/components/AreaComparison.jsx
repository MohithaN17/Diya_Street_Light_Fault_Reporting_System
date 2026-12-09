import React from 'react';
import { Flame, MapPin } from 'lucide-react';

export default function AreaComparison({ areas, selectedArea, onSelectArea }) {
  const maxTotal = Math.max(...areas.map((a) => a.total_cases), 1);

  return (
    <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-4 flex flex-col h-[480px]">
      <div className="flex items-center justify-between mb-3 pb-3 border-b border-slate-100">
        <div>
          <h2 className="text-sm font-semibold text-slate-900">Area-Wise Fault Comparison</h2>
          <p className="text-xs text-slate-500">Click a zone to filter map & queue</p>
        </div>
        {selectedArea && (
          <button
            type="button"
            onClick={() => onSelectArea(null)}
            className="text-xs font-medium text-indigo-600 hover:text-indigo-800"
          >
            Clear filter
          </button>
        )}
      </div>

      <div className="space-y-3 overflow-y-auto pr-1 flex-1">
        {areas.map((zone) => {
          const highRatio = zone.total_cases > 0 ? zone.high_priority_cases / zone.total_cases : 0;
          const isSurge = zone.high_priority_cases >= 5 || highRatio >= 0.6;
          const isSelected = selectedArea === zone.area;

          const highWidth = (zone.high_priority_cases / maxTotal) * 100;
          const modWidth = (zone.moderate_priority_cases / maxTotal) * 100;

          return (
            <button
              key={zone.area}
              type="button"
              onClick={() => onSelectArea(isSelected ? null : zone.area)}
              className={`w-full text-left p-3 rounded-lg border transition ${
                isSelected
                  ? 'border-indigo-500 bg-indigo-50/50 ring-1 ring-indigo-500'
                  : isSurge
                  ? 'border-red-200 bg-red-50/40 hover:bg-red-50/70'
                  : 'border-slate-200 hover:bg-slate-50'
              }`}
            >
              <div className="flex items-start justify-between gap-2 mb-1.5">
                <div className="flex items-center gap-1.5">
                  <MapPin className="w-3.5 h-3.5 text-slate-500 shrink-0" />
                  <span className="text-xs font-semibold text-slate-900 leading-tight">
                    {zone.area}
                  </span>
                </div>

                {isSurge && (
                  <span className="inline-flex items-center gap-1 text-[10px] font-bold uppercase tracking-wider bg-red-100 text-red-700 px-2 py-0.5 rounded-full shrink-0">
                    <Flame className="w-3 h-3" />
                    High Surge
                  </span>
                )}
              </div>

              {/* Stacked Horizontal Bar */}
              <div className="w-full h-2.5 bg-slate-100 rounded-full overflow-hidden flex my-2">
                <div
                  style={{ width: `${highWidth}%` }}
                  className="bg-red-500 h-full transition-all duration-300"
                  title={`High Priority: ${zone.high_priority_cases}`}
                />
                <div
                  style={{ width: `${modWidth}%` }}
                  className="bg-emerald-500 h-full transition-all duration-300"
                  title={`Moderate Priority: ${zone.moderate_priority_cases}`}
                />
              </div>

              <div className="flex items-center justify-between text-[11px] text-slate-600">
                <span>
                  Total: <strong className="text-slate-900">{zone.total_cases}</strong>
                </span>
                <div className="flex items-center gap-3">
                  <span className="text-red-600 font-medium">
                    {zone.high_priority_cases} High
                  </span>
                  <span className="text-emerald-600 font-medium">
                    {zone.moderate_priority_cases} Mod
                  </span>
                </div>
              </div>
            </button>
          );
        })}
      </div>
    </div>
  );
}