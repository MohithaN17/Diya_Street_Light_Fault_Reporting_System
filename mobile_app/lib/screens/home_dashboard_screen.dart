import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../l10n/app_strings.dart';

class HomeDashboardScreen extends StatefulWidget {
  final ValueChanged<String> onOpenReportWithType;
  final VoidCallback onOpenComplaints;

  const HomeDashboardScreen({
    super.key,
    required this.onOpenReportWithType,
    required this.onOpenComplaints,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  String _citizenName = 'Citizen';
  String _citizenContact = '';
  String _ward = 'Channasandra / RR Nagar';
  List<Complaint> _userComplaints = [];
  bool _isLoading = true;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _initAndSync();
  }

  Future<void> _initAndSync() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _citizenName = prefs.getString('citizen_name') ?? 'Citizen';
      _citizenContact = prefs.getString('citizen_contact') ?? '';
      _ward = prefs.getString('citizen_ward') ?? 'Channasandra / RR Nagar';
    });
    await _fetchUserCases();
    _syncTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchUserCases();
    });
  }

  Future<void> _fetchUserCases() async {
    if (_citizenContact.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final res = await http
          .get(Uri.parse(ApiConfig.userComplaintsUrl(_citizenContact)))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 && mounted) {
        final List<dynamic> raw = jsonDecode(res.body);
        setState(() {
          _userComplaints = raw.map((e) => Complaint.fromJson(e)).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _userComplaints.length;
    final assigned = _userComplaints
        .where((c) => c.status.toUpperCase() == 'ASSIGNED')
        .length;
    final resolved = _userComplaints.where((c) {
      final s = c.status.toUpperCase();
      return s == 'RESOLVED' || s == 'CLOSED';
    }).length;
    final recent = _userComplaints.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Daylight White Greeting & Streetlight Banner Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppStrings.t('welcome_back')} $_citizenName',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 15,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _ward,
                                  style: const TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.circle,
                              size: 7, color: Color(0xFF059669)),
                          const SizedBox(width: 5),
                          Text(
                            AppStrings.t('live_badge'),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Warm Amber Civic Illumination Strip
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.wb_incandescent_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.t('grid_status'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.t('quick_report_sub'),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF78350F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: const Icon(Icons.add_a_photo_rounded,
                      size: 19, color: Color(0xFFFBBF24)),
                  label: Text(AppStrings.t('report_title')),
                  onPressed: () => widget.onOpenReportWithType('Light Off'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Live Citizen Case Counts (Starts at 0 for every new citizen)
          Row(
            children: [
              _metricCard(
                AppStrings.t('total_reports'),
                _isLoading ? '-' : total.toString(),
                Icons.receipt_long_rounded,
                const Color(0xFFD97706),
              ),
              const SizedBox(width: 10),
              _metricCard(
                AppStrings.t('active_cases'),
                _isLoading ? '-' : assigned.toString(),
                Icons.engineering_rounded,
                const Color(0xFF0F172A),
              ),
              const SizedBox(width: 10),
              _metricCard(
                AppStrings.t('resolved_cases'),
                _isLoading ? '-' : resolved.toString(),
                Icons.check_circle_outline_rounded,
                const Color(0xFF059669),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Quick Fault Category Shortcuts
          Text(
            AppStrings.t('quick_report'),
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [
              _shortcutTile(
                Icons.lightbulb_outline_rounded,
                AppStrings.t('cat_light_off'),
                const Color(0xFFD97706),
                () => widget.onOpenReportWithType('Light Off'),
              ),
              _shortcutTile(
                Icons.flash_on_rounded,
                AppStrings.t('cat_flickering'),
                const Color(0xFFB45309),
                () => widget.onOpenReportWithType('Flickering'),
              ),
              _shortcutTile(
                Icons.warning_amber_rounded,
                AppStrings.t('cat_damaged'),
                const Color(0xFFDC2626),
                () => widget.onOpenReportWithType('Damaged Pole'),
              ),
              _shortcutTile(
                Icons.electrical_services_rounded,
                AppStrings.t('cat_sparking'),
                const Color(0xFF059669),
                () => widget.onOpenReportWithType('Exposed Wire'),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Citizen's Own Live Tickets Feed
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.t('my_tickets_title'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              TextButton(
                onPressed: widget.onOpenComplaints,
                child: Text(
                  '${AppStrings.t('view_my_tickets')} →',
                  style: const TextStyle(
                    color: Color(0xFFD97706),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (recent.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.lightbulb_outline_rounded,
                      size: 32, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.t('no_cases_title'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.t('no_cases_body'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            )
          else
            ...recent.map((item) {
              final upper = item.status.toUpperCase();
              final isClosed = upper == 'RESOLVED' || upper == 'CLOSED';
              final isAssigned = upper == 'ASSIGNED';
              final badgeColor = isClosed
                  ? const Color(0xFF059669)
                  : (isAssigned
                      ? const Color(0xFFD97706)
                      : const Color(0xFFDC2626));

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ListTile(
                  onTap: widget.onOpenComplaints,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Icon(
                      Icons.lightbulb_rounded,
                      color: badgeColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '#${item.id} • ${item.area}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Color(0xFF0F172A),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      upper,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shortcutTile(
    IconData icon,
    String title,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}