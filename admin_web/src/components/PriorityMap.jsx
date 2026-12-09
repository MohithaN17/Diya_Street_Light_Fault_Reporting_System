import React, { useEffect } from 'react';
import { MapContainer, TileLayer, Marker, Popup, useMap } from 'react-leaflet';
import L from 'leaflet';

// Fix default Leaflet marker icon paths broken by Vite bundling
import markerIcon2x from 'leaflet/dist/images/marker-icon-2x.png';
import markerIcon from 'leaflet/dist/images/marker-icon.png';
import markerShadow from 'leaflet/dist/images/marker-shadow.png';

delete L.Icon.Default.prototype._getIconUrl;
L.Icon.Default.mergeOptions({
  iconRetinaUrl: markerIcon2x,
  iconUrl: markerIcon,
  shadowUrl: markerShadow,
});

// Custom SVG DivIcons for High (Red) and Moderate (Green) priority faults
const createPriorityIcon = (priority, isSelected) => {
  const isHigh = priority === 'HIGH';
  const fill = isHigh ? '#ef4444' : '#10b981'; // red-500 vs emerald-500
  const ring = isHigh ? 'rgba(239, 68, 68, 0.35)' : 'rgba(16, 185, 129, 0.35)';
  const scale = isSelected ? 'scale(1.25)' : 'scale(1)';

  return L.divIcon({
    className: 'custom-diya-pin',
    html: `
      <div style="position:relative; width:32px; height:32px; display:flex; align-items:center; justify-content:center; transform:${scale}; transition:transform 0.2s ease;">
        <span style="position:absolute; width:30px; height:30px; border-radius:9999px; background:${ring}; ${isHigh ? 'animation: ping 1.8s cubic-bezier(0, 0, 0.2, 1) infinite;' : ''}"></span>
        <svg width="28" height="28" viewBox="0 0 24 24" fill="${fill}" stroke="#ffffff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="filter: drop-shadow(0 2px 4px rgba(0,0,0,0.35)); position:relative; z-index:2;">
          <path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/>
          <circle cx="12" cy="10" r="3" fill="#ffffff"/>
        </svg>
      </div>
    `,
    iconSize: [32, 32],
    iconAnchor: [16, 30],
    popupAnchor: [0, -28],
  });
};

function MapFocusController({ selectedComplaint }) {
  const map = useMap();

  useEffect(() => {
    if (selectedComplaint?.latitude && selectedComplaint?.longitude) {
      map.flyTo([selectedComplaint.latitude, selectedComplaint.longitude], 15, {
        duration: 0.8,
      });
    }
  }, [selectedComplaint, map]);

  return null;
}

export default function PriorityMap({ complaints, selectedComplaint, onSelectComplaint }) {
  // Default center: Bengaluru
  const defaultCenter = [12.955, 77.575];

  return (
    <div className="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden flex flex-col h-[480px]">
      {/* Map Header & Legend */}
      <div className="px-4 py-3 border-b border-slate-200 flex flex-wrap items-center justify-between gap-2 bg-slate-50">
        <div>
          <h2 className="text-sm font-semibold text-slate-900">GIS Fault Priority Map</h2>
          <p className="text-xs text-slate-500">Click any pin to inspect fault & dispatch technician</p>
        </div>
        <div className="flex items-center gap-4 text-xs font-medium">
          <span className="flex items-center gap-1.5 text-red-700 bg-red-50 px-2.5 py-1 rounded-full border border-red-200">
            <span className="w-2.5 h-2.5 rounded-full bg-red-500 inline-block" />
            High Priority (School / Factory / Outskirts)
          </span>
          <span className="flex items-center gap-1.5 text-emerald-700 bg-emerald-50 px-2.5 py-1 rounded-full border border-emerald-200">
            <span className="w-2.5 h-2.5 rounded-full bg-emerald-500 inline-block" />
            Moderate Priority (Residential)
          </span>
        </div>
      </div>

      {/* Leaflet Canvas */}
      <div className="flex-1 relative">
        <MapContainer
          center={defaultCenter}
          zoom={11}
          scrollWheelZoom={true}
          className="h-full w-full"
        >
          <TileLayer
              attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
              url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
          />

          <MapFocusController selectedComplaint={selectedComplaint} />

          {complaints.map((complaint) => {
            const isSelected = selectedComplaint?.id === complaint.id;
            return (
              <Marker
                key={complaint.id}
                position={[complaint.latitude, complaint.longitude]}
                icon={createPriorityIcon(complaint.priority, isSelected)}
                eventHandlers={{
                  click: () => onSelectComplaint(complaint),
                }}
              >
                <Popup>
                  <div className="min-w-[200px] space-y-1.5">
                    <div className="flex items-center justify-between gap-2">
                      <span className="font-bold text-slate-900 text-xs">{complaint.id}</span>
                      <span
                        className={`text-[10px] font-semibold px-2 py-0.5 rounded-full ${
                          complaint.priority === 'HIGH'
                            ? 'bg-red-100 text-red-700'
                            : 'bg-emerald-100 text-emerald-700'
                        }`}
                      >
                        {complaint.priority}
                      </span>
                    </div>
                    <p className="text-xs font-medium text-slate-800">{complaint.area}</p>
                    <p className="text-xs text-slate-600 line-clamp-2">{complaint.description}</p>
                    <button
                      type="button"
                      onClick={() => onSelectComplaint(complaint)}
                      className="w-full mt-1 text-center text-xs font-semibold bg-slate-900 text-white py-1.5 rounded hover:bg-slate-800 transition"
                    >
                      Open Dispatch Drawer →
                    </button>
                  </div>
                </Popup>
              </Marker>
            );
          })}
        </MapContainer>
      </div>
    </div>
  );
}