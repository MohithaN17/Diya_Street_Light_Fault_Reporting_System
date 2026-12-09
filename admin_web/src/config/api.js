export const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8000';

export const FALLBACK_COMPLAINTS = [
  {
    id: 'DYA-1042',
    citizen_name: 'Ananya Rao',
    citizen_contact: '+91 98450 11223',
    area: 'MG Road / School Zone',
    latitude: 12.9756,
    longitude: 77.6066,
    description: '3 consecutive LED street lights completely out outside St. Joseph School gate. Pitch dark during evening pickup.',
    photo_url: 'https://images.unsplash.com/photo-1513828583688-c52646db42da?auto=format&fit=crop&w=600&q=80',
    priority: 'HIGH',
    is_duplicate: false,
    duplicate_of_id: null,
    status: 'PENDING',
    assigned_technician: null,
    created_at: '2026-12-08T08:15:00Z',
  },
  {
    id: 'DYA-1043',
    citizen_name: 'Rohan Kulkarni',
    citizen_contact: '+91 99001 44556',
    area: 'Rajarajeshwari Nagar / Outskirts',
    latitude: 12.9141,
    longitude: 77.5208,
    description: 'Flickering sodium vapor pole near NICE road junction access point. Isolated stretch.',
    photo_url: 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?auto=format&fit=crop&w=600&q=80',
    priority: 'HIGH',
    is_duplicate: false,
    duplicate_of_id: null,
    status: 'ASSIGNED',
    assigned_technician: 'Suresh K. (Zone West)',
    created_at: '2026-12-08T07:40:00Z',
  },
  {
    id: 'DYA-1044',
    citizen_name: 'Meera Nair',
    citizen_contact: '+91 98802 77889',
    area: 'Indiranagar Residential',
    latitude: 12.9784,
    longitude: 77.6408,
    description: 'Single pole dim/blinking on 12th Main, 4th Cross residential lane.',
    photo_url: 'https://images.unsplash.com/photo-1542621334-a254cf47733d?auto=format&fit=crop&w=600&q=80',
    priority: 'MODERATE',
    is_duplicate: false,
    duplicate_of_id: null,
    status: 'PENDING',
    assigned_technician: null,
    created_at: '2026-12-08T06:50:00Z',
  },
  {
    id: 'DYA-1045',
    citizen_name: 'Karthik Shetty',
    citizen_contact: '+91 97411 33445',
    area: 'MG Road / School Zone',
    latitude: 12.9759,
    longitude: 77.6069,
    description: 'Street light pole not working right in front of St. Joseph High School entrance.',
    photo_url: 'https://images.unsplash.com/photo-1513828583688-c52646db42da?auto=format&fit=crop&w=600&q=80',
    priority: 'HIGH',
    is_duplicate: true,
    duplicate_of_id: 'DYA-1042',
    status: 'PENDING',
    assigned_technician: null,
    created_at: '2026-12-08T08:29:00Z',
  },
  {
    id: 'DYA-1046',
    citizen_name: 'Divya Hegde',
    citizen_contact: '+91 96320 99887',
    area: 'Vijayanagar',
    latitude: 12.9719,
    longitude: 77.5331,
    description: 'Pole #VN-88 near Metro station feeder lane has a broken cover and dead bulb.',
    photo_url: 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?auto=format&fit=crop&w=600&q=80',
    priority: 'MODERATE',
    is_duplicate: false,
    duplicate_of_id: null,
    status: 'RESOLVED',
    assigned_technician: 'Mahesh R. (Central)',
    created_at: '2026-12-07T19:10:00Z',
  },
  {
    id: 'DYA-1047',
    citizen_name: 'Prashanth M.',
    citizen_contact: '+91 98455 66778',
    area: 'Rajarajeshwari Nagar / Outskirts',
    latitude: 12.9152,
    longitude: 77.5215,
    description: 'Dark stretch near warehouse factory gate #4, 2 poles non-functional.',
    photo_url: 'https://images.unsplash.com/photo-1542621334-a254cf47733d?auto=format&fit=crop&w=600&q=80',
    priority: 'HIGH',
    is_duplicate: false,
    duplicate_of_id: null,
    status: 'PENDING',
    assigned_technician: null,
    created_at: '2026-12-08T09:05:00Z',
  },
  {
    id: 'DYA-1048',
    citizen_name: 'Sneha Joshi',
    citizen_contact: '+91 99800 12345',
    area: 'Vijayanagar',
    latitude: 12.9721,
    longitude: 77.5334,
    description: 'Light pole near Vijayanagar Metro exit road is completely off.',
    photo_url: 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?auto=format&fit=crop&w=600&q=80',
    priority: 'MODERATE',
    is_duplicate: true,
    duplicate_of_id: 'DYA-1046',
    status: 'PENDING',
    assigned_technician: null,
    created_at: '2026-12-08T09:12:00Z',
  },
];

export const FALLBACK_AREA_ANALYTICS = [
  {
    area: 'Rajarajeshwari Nagar / Outskirts',
    total_cases: 14,
    high_priority_cases: 11,
    moderate_priority_cases: 3,
  },
  {
    area: 'MG Road / School Zone',
    total_cases: 9,
    high_priority_cases: 7,
    moderate_priority_cases: 2,
  },
  {
    area: 'Vijayanagar',
    total_cases: 11,
    high_priority_cases: 3,
    moderate_priority_cases: 8,
  },
  {
    area: 'Indiranagar Residential',
    total_cases: 6,
    high_priority_cases: 1,
    moderate_priority_cases: 5,
  },
];

export async function fetchComplaints() {
  try {
    const res = await fetch(`${BASE_URL}/api/complaints`);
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

export async function closeDuplicateTicket(complaintId) {
  const res = await fetch(`${BASE_URL}/api/complaints/${complaintId}/close-duplicate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  });
  if (!res.ok) throw new Error(`Failed to close duplicate ticket ${complaintId}`);
  return res.json();
}