import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class MyComplaintsScreen extends StatefulWidget {
  const MyComplaintsScreen({super.key});

  @override
  State<MyComplaintsScreen> createState() => _MyComplaintsScreenState();
}

class _MyComplaintsScreenState extends State<MyComplaintsScreen> {
  List<Complaint> _complaints = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Pending', 'Assigned', 'Closed'];

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }

  Future<void> _loadComplaints() async {
    setState(() => _isLoading = true);

    if (ApiConfig.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() {
        _complaints = List<Complaint>.from(MockComplaintStore.complaints);
        _isLoading = false;
      });
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final contact = prefs.getString('citizen_contact') ?? '';
      final response = await http
          .get(Uri.parse(ApiConfig.userComplaintsUrl(contact)))
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;
      if (response.statusCode == 200) {
        final List<dynamic> decoded = jsonDecode(response.body);
        setState(() {
          _complaints = decoded.map((e) => Complaint.fromJson(e)).toList();
          _isLoading = false;
        });
      } else {
        throw Exception('Status ${response.statusCode}');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _complaints = List<Complaint>.from(MockComplaintStore.complaints);
        _isLoading = false;
      });
    }
  }

  Future<void> _recaseComplaint(String id) async {
    if (ApiConfig.useMockMode) {
      MockComplaintStore.recaseComplaint(id);
      _loadComplaints();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ticket #$id re-opened and flagged for review!')),
      );
      return;
    }

    try {
      final response = await http.post(Uri.parse(ApiConfig.recaseUrl(id)));
      if (!mounted) return;
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Complaint #$id has been re-opened.')),
        );
        _loadComplaints();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to re-open complaint.')),
        );
      }
    } catch (_) {
      MockComplaintStore.recaseComplaint(id);
      if (mounted) _loadComplaints();
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFFACC15); // Solar Yellow
      case 'assigned':
        return const Color(0xFF38BDF8); // Electric Blue
      case 'resolved':
      case 'closed':
        return const Color(0xFF10B981); // Emerald Green
      default:
        return Colors.white70;
    }
  }

  int _stepForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 1;
      case 'assigned':
        return 2;
      case 'resolved':
      case 'closed':
        return 3;
      default:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedFilter == 'All'
        ? _complaints
        : _complaints
            .where((c) => c.status.toLowerCase() == _selectedFilter.toLowerCase())
            .toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: _filters.map((filter) {
              final isSelected = _selectedFilter == filter;
              final chipColor = filter == 'All'
                  ? const Color(0xFF38BDF8)
                  : _statusColor(filter);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: isSelected,
                  selectedColor: chipColor,
                  backgroundColor: const Color(0xFF10151E),
                  side: BorderSide(color: isSelected ? chipColor : Colors.white12),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const Center(
                      child: Text('No tickets in this category.',
                          style: TextStyle(color: Colors.white54)),
                    )
                  : RefreshIndicator(
                      color: const Color(0xFF10B981),
                      onRefresh: _loadComplaints,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isClosed = item.status.toLowerCase() == 'closed';
                          final currentStep = _stepForStatus(item.status);
                          final color = _statusColor(item.status);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  color.withValues(alpha: 0.08),
                                  const Color(0xFF10151E),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: color.withValues(alpha: 0.35)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '#${item.id} • ${item.area}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: color),
                                      ),
                                      child: Text(
                                        item.status,
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${item.poleId}  •  ${item.faultType}  •  ${item.zone}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF38BDF8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(item.description,
                                    style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 14),

                                // Tricolor Connected Stepper Timeline
                                Row(
                                  children: [
                                    _stepNode('Reported', currentStep >= 1, const Color(0xFFFACC15)),
                                    _stepLine(currentStep >= 2, const Color(0xFF38BDF8)),
                                    _stepNode('Assigned', currentStep >= 2, const Color(0xFF38BDF8)),
                                    _stepLine(currentStep >= 3, const Color(0xFF10B981)),
                                    _stepNode('Verified', currentStep >= 3, const Color(0xFF10B981)),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: item.priority.toLowerCase() == 'high'
                                            ? const Color(0xFFFB7185).withValues(alpha: 0.18)
                                            : const Color(0xFFFACC15).withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${item.priority.toUpperCase()} PRIORITY',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: item.priority.toLowerCase() == 'high'
                                              ? const Color(0xFFFB7185)
                                              : const Color(0xFFFACC15),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      item.createdAt,
                                      style: const TextStyle(fontSize: 11, color: Colors.white38),
                                    ),
                                  ],
                                ),

                                if (isClosed) ...[
                                  const Divider(height: 22, color: Colors.white12),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFACC15).withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: const Color(0xFFFACC15).withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.refresh_rounded,
                                            size: 18, color: Color(0xFFFACC15)),
                                        const SizedBox(width: 8),
                                        const Expanded(
                                          child: Text(
                                            'Light still out? Re-open this case',
                                            style: TextStyle(fontSize: 12, color: Colors.white70),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => _recaseComplaint(item.id),
                                          style: TextButton.styleFrom(
                                              foregroundColor: const Color(0xFFFACC15)),
                                          child: const Text('Recase',
                                              style: TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                      ],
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
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? activeColor : Colors.white12,
            border: Border.all(color: active ? activeColor : Colors.white24, width: 2),
          ),
          child: active
              ? const Icon(Icons.check, size: 11, color: Colors.black)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: active ? Colors.white : Colors.white38,
            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _stepLine(bool active, Color activeColor) {
    return Expanded(
      child: Container(
        height: 2.5,
        margin: const EdgeInsets.only(bottom: 14),
        color: active ? activeColor : Colors.white12,
      ),
    );
  }
}