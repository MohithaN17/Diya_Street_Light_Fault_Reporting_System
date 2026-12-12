class ApiConfig {
  static String baseUrl = 'https://diya-street-light-fault-reporting-system.onrender.com';
  static bool useMockMode = false;

  static String get complaintsUrl => '$baseUrl/api/complaints';
  static String userComplaintsUrl(String contact) =>
      '$baseUrl/api/complaints/user/${Uri.encodeComponent(contact)}';
  static String recaseUrl(String id) => '$baseUrl/api/complaints/$id/recase';
}

class Complaint {
  final String id;
  final String area;
  final String poleId;
  final String faultType;
  final String zone;
  final String description;
  final String priority;
  String status;
  final String createdAt;

  Complaint({
    required this.id,
    required this.area,
    this.poleId = 'POLE-01',
    required this.faultType,
    required this.zone,
    required this.description,
    required this.priority,
    required this.status,
    required this.createdAt,
  });

  factory Complaint.fromJson(Map<String, dynamic> json) {
    return Complaint(
      id: (json['id'] ?? '0').toString(),
      area: (json['area'] ?? 'Unknown Area').toString(),
      poleId: (json['pole_id'] ?? 'POLE-N/A').toString(),
      faultType: (json['fault_type'] ?? 'Streetlight Fault').toString(),
      zone: (json['zone'] ?? 'General Zone').toString(),
      description: (json['description'] ?? '').toString(),
      priority: (json['priority'] ?? 'Moderate').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

class MockComplaintStore {
  static final List<Complaint> complaints = [
    Complaint(
      id: '101',
      area: 'Channasandra / RR Nagar',
      poleId: 'RNS-04',
      faultType: 'Flickering',
      zone: 'School / College',
      description: 'Streetlight flickering near RNSIT main gate, outside school zone.',
      priority: 'High',
      status: 'Closed',
      createdAt: '2026-12-07 19:30',
    ),
    Complaint(
      id: '102',
      area: 'Kengeri Satellite Town',
      poleId: 'KNG-14',
      faultType: 'Light Off',
      zone: 'Main Junction',
      description: 'Pole completely dark near bus stop crossing.',
      priority: 'Moderate',
      status: 'Assigned',
      createdAt: '2026-12-08 08:15',
    ),
    Complaint(
      id: '103',
      area: 'Uttarahalli Main Road',
      poleId: 'UTR-09',
      faultType: 'Damaged Pole',
      zone: 'Hospital',
      description: 'Exposed junction box cover near clinic entrance.',
      priority: 'High',
      status: 'Pending',
      createdAt: '2026-12-08 14:40',
    ),
  ];

  static int get totalCount => complaints.length;
  static int get activeCount =>
      complaints.where((c) => c.status.toLowerCase() != 'closed').length;
  static int get closedCount =>
      complaints.where((c) => c.status.toLowerCase() == 'closed').length;

  static void addComplaint({
    required String area,
    required String poleId,
    required String description,
    required String faultType,
    required String zone,
  }) {
    final newId = (100 + complaints.length + 1).toString();
    final isHighPriority = zone == 'School / College' ||
        zone == 'Hospital' ||
        faultType == 'Damaged Pole' ||
        description.toLowerCase().contains('school') ||
        description.toLowerCase().contains('hospital');

    complaints.insert(
      0,
      Complaint(
        id: newId,
        area: area,
        poleId: poleId.isEmpty ? 'AUTO-GPS' : poleId,
        faultType: faultType,
        zone: zone,
        description: description,
        priority: isHighPriority ? 'High' : 'Moderate',
        status: 'Pending',
        createdAt: DateTime.now().toString().substring(0, 16),
      ),
    );
  }

  static void recaseComplaint(String id) {
    final index = complaints.indexWhere((c) => c.id == id);
    if (index != -1) {
      complaints[index].status = 'Pending';
    }
  }
}
