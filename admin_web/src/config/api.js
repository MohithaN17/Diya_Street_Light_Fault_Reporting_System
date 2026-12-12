export const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'https://diya-street-light-fault-reporting-system.onrender.com';

export const FALLBACK_COMPLAINTS = [
  {
    id: 1042,
    citizen_name: 'Ananya Rao',
    citizen_contact: '+919900122334',
    area: 'Vijayanagar 1st Stage & Chord Road Service Lane',
    latitude: 12.9719,
    longitude: 77.5331,
    description: 'High-mast LED completely dark near Vijayanagar Metro feeder road.',
    photo_url: null,
    priority: 'HIGH',
    is_duplicate: false,
    duplicate_of_id: null,
    ai_merge_suggestion: null,
    merged_count: 1,
    merged_reporters: '[]',
    is_verified_merged: false,
    status: 'PENDING',
    assigned_technician: null,
    created_at: new Date().toISOString(),
  },
];

export const FALLBACK_AREA_ANALYTICS = [
  {
    area: 'Vijayanagar 1st Stage & Chord Road Service Lane',
    total_cases: 11,
    high_priority_cases: 4,
    moderate_priority_cases: 7,
  },
  {
    area: 'ITPL Main Road & Hope Farm Junction',
    total_cases: 9,
    high_priority_cases: 5,
    moderate_priority_cases: 4,
  },
];

export async function fetchComplaints(area = null) {
  try {
    const query = area ? `?area=${encodeURIComponent(area)}` : '';
    const res = await fetch(`${BASE_URL}/api/complaints${query}`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    return { data, isOfflineFallback: false };
  } catch {
    return { data: FALLBACK_COMPLAINTS, isOfflineFallback: true };
  }
}

export async function fetchAreaAnalytics() {
  try {
    const res = await fetch(`${BASE_URL}/api/analytics/areas`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    return { data, isOfflineFallback: false };
  } catch {
    return { data: FALLBACK_AREA_ANALYTICS, isOfflineFallback: true };
  }
}

export async function fetchNotifications(area = null) {
  try {
    const query = area ? `?area=${encodeURIComponent(area)}` : '';
    const res = await fetch(`${BASE_URL}/api/notifications${query}`);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return await res.json();
  } catch {
    return [];
  }
}

export async function markNotificationsRead(area = null) {
  try {
    const query = area ? `?area=${encodeURIComponent(area)}` : '';
    await fetch(`${BASE_URL}/api/notifications/mark-read${query}`, {
      method: 'POST',
    });
  } catch {
    // ignore offline
  }
}

export async function verifyAndMergeCluster(primaryId, duplicateIds) {
  const res = await fetch(`${BASE_URL}/api/complaints/${primaryId}/verify-merge`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ duplicate_ids: duplicateIds }),
  });
  if (!res.ok) throw new Error(`Failed to verify & merge cluster for #${primaryId}`);
  return res.json();
}

export async function closeDuplicateTicket(complaintId) {
  const res = await fetch(`${BASE_URL}/api/complaints/${complaintId}/close-duplicate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  });
  if (!res.ok) throw new Error(`Failed to close duplicate ticket ${complaintId}`);
  return res.json();
}