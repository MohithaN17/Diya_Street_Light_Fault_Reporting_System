import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../l10n/app_strings.dart';

class MyComplaintsScreen extends StatefulWidget {
  const MyComplaintsScreen({super.key});

  @override
  State<MyComplaintsScreen> createState() => _MyComplaintsScreenState();
}

class _MyComplaintsScreenState extends State<MyComplaintsScreen> {
  List<dynamic> _complaints = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _citizenName = 'Citizen';
  Timer? _pollTimer;

  final _filters = <String>['All', 'Pending', 'Assigned', 'Resolved'];

  @override
  void initState() {
    super.initState();
    _loadComplaints(initial: true);
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _loadComplaints(initial: false);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  String _resolvePhotoUrl(Map<String, dynamic> item) {
    final raw = (item['photo_url'] ?? item['image_url'] ?? item['photo'] ?? '')
        .toString()
        .trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final cleanBase = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }

  Future<void> _loadComplaints({bool initial = false}) async {
    if (initial && mounted) setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final contact = prefs.getString('citizen_contact') ?? '';
      final storedName = prefs.getString('citizen_name') ?? 'Citizen';
      if (mounted && storedName.isNotEmpty) {
        setState(() => _citizenName = storedName);
      }
      if (contact.isEmpty) {
        if (mounted) {
          setState(() {
            _complaints = [];
            _isLoading = false;
          });
        }
        return;
      }

      final response = await http
          .get(Uri.parse(ApiConfig.userComplaintsUrl(contact)))
          .timeout(const Duration(seconds: 5));

      if (!mounted) return;
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          _complaints =
              decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _recaseComplaint(String id) async {
    try {
      final response = await http
          .post(Uri.parse(ApiConfig.recaseUrl(id)))
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.t('recase_sent'))),
        );
        _loadComplaints();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not re-open case. Check server.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Server unreachable. Check IP in Profile.')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return const Color(0xFFD97706);
      case 'RE-OPENED':
        return const Color(0xFFDC2626);
      case 'ASSIGNED':
        return const Color(0xFF0F172A);
      case 'RESOLVED':
      case 'CLOSED':
        return const Color(0xFF059669);
      default:
        return const Color(0xFF475569);
    }
  }

  String _localizedStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return AppStrings.t('status_pending');
      case 'ASSIGNED':
        return AppStrings.t('status_assigned');
      case 'RESOLVED':
        return AppStrings.t('status_resolved');
      case 'CLOSED':
        return AppStrings.t('status_closed');
      case 'RE-OPENED':
        return AppStrings.t('status_reopened');
      default:
        return status.toUpperCase();
    }
  }

  int _stepForStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
      case 'RE-OPENED':
        return 1;
      case 'ASSIGNED':
        return 2;
      case 'RESOLVED':
      case 'CLOSED':
        return 3;
      default:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedFilter == 'All'
        ? _complaints
        : _complaints.where((c) {
            final st = (c['status'] ?? '').toString().toUpperCase();
            if (_selectedFilter == 'Resolved') {
              return st == 'RESOLVED' || st == 'CLOSED';
            }
            if (_selectedFilter == 'Pending') {
              return st == 'PENDING' || st == 'RE-OPENED';
            }
            return st == _selectedFilter.toUpperCase();
          }).toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              const Icon(Icons.sync_rounded,
                  size: 14, color: Color(0xFF059669)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppStrings.t('live_sync_hint'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(
            children: _filters.map((filter) {
              final isSelected = _selectedFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: isSelected,
                  selectedColor: const Color(0xFF0F172A),
                  backgroundColor: Colors.white,
                  checkmarkColor: const Color(0xFFFBBF24),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFE2E8F0),
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF475569),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFD97706)),
                )
              : filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFFBEB),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 32,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppStrings.t('no_cases_title'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppStrings.t('no_cases_body'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      color: const Color(0xFFD97706),
                      onRefresh: () => _loadComplaints(initial: true),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final id = (item['id'] ?? '').toString();
                          final area = (item['area'] ?? '').toString();
                          final desc = (item['description'] ?? '').toString();
                          final reporter = (item['citizen_name'] ?? _citizenName).toString();
                          final priority =
                              (item['priority'] ?? 'MODERATE').toString();
                          final status =
                              (item['status'] ?? 'PENDING').toString();
                          final tech =
                              (item['assigned_technician'] ?? '').toString();
                          final createdAt =
                              (item['created_at'] ?? '').toString();
                          final photoUrl = _resolvePhotoUrl(item);

                          final upperStatus = status.toUpperCase();
                          final canRecase = upperStatus == 'RESOLVED' ||
                              upperStatus == 'CLOSED';
                          final currentStep = _stepForStatus(status);
                          final color = _statusColor(status);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: color.withValues(alpha: 0.45),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '#$id • $area',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: color),
                                      ),
                                      child: Text(
                                        _localizedStatus(status),
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Reported by $reporter',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  desc,
                                  style: const TextStyle(
                                    color: Color(0xFF334155),
                                    fontSize: 13,
                                  ),
                                ),
                                if (photoUrl.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      photoUrl,
                                      width: double.infinity,
                                      height: 170,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                                if (tech.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFBEB),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: const Color(0xFFFDE68A)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.engineering_rounded,
                                            size: 15,
                                            color: Color(0xFFD97706)),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${AppStrings.t('assigned_tech')}: $tech',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    _stepNode('Reported', currentStep >= 1,
                                        const Color(0xFFD97706)),
                                    _stepLine(currentStep >= 2,
                                        const Color(0xFF0F172A)),
                                    _stepNode('Assigned', currentStep >= 2,
                                        const Color(0xFF0F172A)),
                                    _stepLine(currentStep >= 3,
                                        const Color(0xFF059669)),
                                    _stepNode('Resolved', currentStep >= 3,
                                        const Color(0xFF059669)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: priority.toUpperCase() == 'HIGH'
                                            ? const Color(0xFFFEF2F2)
                                            : const Color(0xFFFFFBEB),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: priority.toUpperCase() ==
                                                  'HIGH'
                                              ? const Color(0xFFFECACA)
                                              : const Color(0xFFFDE68A),
                                        ),
                                      ),
                                      child: Text(
                                        '${priority.toUpperCase()} PRIORITY',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: priority.toUpperCase() ==
                                                  'HIGH'
                                              ? const Color(0xFFDC2626)
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      createdAt.length > 16
                                          ? createdAt.substring(0, 16)
                                          : createdAt,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                                if (canRecase) ...[
                                  const Divider(
                                      height: 22, color: Color(0xFFE2E8F0)),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _recaseComplaint(id),
                                      icon: const Icon(Icons.refresh_rounded,
                                          size: 17, color: Color(0xFFDC2626)),
                                      label: Text(
                                        AppStrings.t('recase_btn'),
                                        style: const TextStyle(
                                          color: Color(0xFFDC2626),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: Color(0xFFFCA5A5)),
                                        backgroundColor:
                                            const Color(0xFFFEF2F2),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 11),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _stepNode(String label, bool active, Color activeColor) {
    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? activeColor : const Color(0xFFF1F5F9),
            border: Border.all(
              color: active ? activeColor : const Color(0xFFCBD5E1),
              width: 2,
            ),
          ),
          child: active
              ? const Icon(Icons.check, size: 12, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: active ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _stepLine(bool active, Color activeColor) {
    return Expanded(
      child: Container(
        height: 2.5,
        margin: const EdgeInsets.only(bottom: 16),
        color: active ? activeColor : const Color(0xFFE2E8F0),
      ),
    );
  }
}