import React, { useState } from 'react';
import { CopyCheck, Sparkles, XCircle, Eye } from 'lucide-react';

export default function DuplicateAlertBanner({
  duplicates,
  onCloseDuplicate,
  onInspectComplaint,
}) {
  const [closingIds, setClosingIds] = useState({});

  if (!duplicates || duplicates.length === 0) return null;

  const handleDismiss = async (e, id) => {
    e.stopPropagation();
    setClosingIds((prev) => ({ ...prev, [id]: true }));
    try {
      await onCloseDuplicate(id);
    } finally {
      setClosingIds((prev) => ({ ...prev, [id]: false }));
    }
  };

  return (
    <div className="bg-amber-50 border border-amber-300 rounded-xl p-4 shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-2 mb-3">
        <div className="flex items-center gap-2">
          <div className="p-1.5 bg-amber-100 rounded-lg text-amber-700">
            <Sparkles className="w-4 h-4" />
          </div>
          <div>
            <h3 className="text-sm font-semibold text-amber-950">
              AI Duplicate Detection ({duplicates.length} Flagged{' '}
              {duplicates.length === 1 ? 'Report' : 'Reports'})
            </h3>
            <p className="text-xs text-amber-800">
              Matched via GPS proximity radius &amp; landmark NLP similarity. Close redundant tickets to prevent double dispatch.
            </p>
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
        {duplicates.map((dup) => {
          const isClosing = Boolean(closingIds[dup.id]);
          return (
            <div
              key={dup.id}
              onClick={() => onInspectComplaint(dup)}
              className="bg-white border border-amber-200 rounded-lg p-3 flex flex-col justify-between gap-2.5 hover:border-amber-400 cursor-pointer transition"
            >
              <div>
                <div className="flex items-center justify-between gap-2 mb-1">
                  <span className="text-xs font-bold text-slate-900">
                    {dup.id}{' '}
                    <span className="font-normal text-slate-500">
                      → Duplicate of{' '}
                      <strong className="text-indigo-700">
                        {dup.duplicate_of_id || 'Primary Ticket'}
                      </strong>
                    </span>
                  </span>
                  <span className="text-[11px] font-medium px-2 py-0.5 rounded bg-amber-100 text-amber-800">
                    {dup.area}
                  </span>
                </div>
                <p className="text-xs text-slate-600 line-clamp-2">{dup.description}</p>
              </div>

              <div className="flex items-center justify-between pt-2 border-t border-slate-100">
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    onInspectComplaint(dup);
                  }}
                  className="inline-flex items-center gap-1 text-xs font-medium text-slate-600 hover:text-slate-900"
                >
                  <Eye className="w-3.5 h-3.5" />
                  Locate on Map
                </button>

                <button
                  type="button"
                  disabled={isClosing}
                  onClick={(e) => handleDismiss(e, dup.id)}
                  className="inline-flex items-center gap-1.5 text-xs font-semibold bg-amber-600 text-white px-3 py-1.5 rounded-md hover:bg-amber-700 disabled:opacity-50 transition"
                >
                  {isClosing ? (
                    <>
                      <CopyCheck className="w-3.5 h-3.5 animate-pulse" />
                      Closing...
                    </>
                  ) : (
                    <>
                      <XCircle className="w-3.5 h-3.5" />
                      Close Duplicate Ticket
                    </>
                  )}
                </button>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}