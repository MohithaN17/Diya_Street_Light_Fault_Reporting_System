import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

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
  String _ward = 'Channasandra / RR Nagar';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _citizenName = prefs.getString('citizen_name') ?? 'Citizen';
      _ward = prefs.getString('citizen_ward') ?? 'Channasandra / RR Nagar';
    });
  }

  @override
  Widget build(BuildContext context) {
    final recent = MockComplaintStore.complaints.take(3).toList();
    final total = MockComplaintStore.totalCount;
    final closed = MockComplaintStore.closedCount;
    final uptimeRatio =
        total == 0 ? 0.85 : (0.72 + (closed / total) * 0.25).clamp(0.0, 0.99);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clean Civic Greeting & Primary Action Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF1E293B)),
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
                            'Hello, $_citizenName',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _ward,
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 12.5,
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
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF1E293B)),
                      ),
                      child: Text(
                        ApiConfig.useMockMode ? 'DEMO MODE' : 'BESCOM LIVE',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Ward Illumination Bar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1120),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Ward Streetlight Uptime',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Text(
                            '${(uptimeRatio * 100).toInt()}% Operational',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF34D399),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: uptimeRatio,
                          minHeight: 7,
                          backgroundColor: const Color(0xFF1E293B),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF10B981),
                          ),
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
                  icon: const Icon(Icons.add_a_photo_rounded, size: 19),
                  label: const Text('Report Streetlight Fault'),
                  onPressed: () => widget.onOpenReportWithType('Light Off'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Clean 3-Column Ward Metrics
          Row(
            children: [
              _metricCard(
                'Total Filed',
                MockComplaintStore.totalCount.toString(),
                Icons.receipt_long_rounded,
                const Color(0xFFF59E0B),
              ),
              const SizedBox(width: 10),
              _metricCard(
                'Assigned',
                MockComplaintStore.activeCount.toString(),
                Icons.engineering_rounded,
                const Color(0xFF38BDF8),
              ),
              const SizedBox(width: 10),
              _metricCard(
                'Resolved',
                MockComplaintStore.closedCount.toString(),
                Icons.check_circle_outline_rounded,
                const Color(0xFF10B981),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Quick Fault Category Shortcuts
          const Text(
            'Report by Issue Type',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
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
                'Light Off',
                'Complete outage',
                const Color(0xFFF59E0B),
                () => widget.onOpenReportWithType('Light Off'),
              ),
              _shortcutTile(
                Icons.flash_on_rounded,
                'Flickering',
                'Unstable power',
                const Color(0xFF38BDF8),
                () => widget.onOpenReportWithType('Flickering'),
              ),
              _shortcutTile(
                Icons.warning_amber_rounded,
                'Damaged Pole',
                'Exposed wire / tilt',
                const Color(0xFFFB7185),
                () => widget.onOpenReportWithType('Damaged Pole'),
              ),
              _shortcutTile(
                Icons.wb_sunny_outlined,
                'Daytime On',
                'Timer sensor stuck',
                const Color(0xFF10B981),
                () => widget.onOpenReportWithType('Daytime On'),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Recent Tickets Feed
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Ward Tickets',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              TextButton(
                onPressed: widget.onOpenComplaints,
                child: const Text(
                  'View All →',
                  style: TextStyle(
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          ...recent.map((item) {
            final isClosed = item.status == 'Closed';
            final isAssigned = item.status == 'Assigned';
            final badgeColor = isClosed
                ? const Color(0xFF10B981)
                : (isAssigned
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFFF59E0B));

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1E293B)),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1E293B)),
                  ),
                  child: Icon(
                    Icons.lightbulb_rounded,
                    color: badgeColor,
                    size: 20,
                  ),
                ),
                title: Text(
                  '${item.area} • ${item.poleId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${item.faultType} — ${item.description}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    item.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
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
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1E293B)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF94A3B8),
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
    String sub,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1E293B)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}