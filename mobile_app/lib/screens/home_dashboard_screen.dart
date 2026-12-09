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
    final uptimeRatio = total == 0 ? 0.85 : (0.72 + (closed / total) * 0.25).clamp(0.0, 0.99);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Aurora Multi-Color Hero Card (Blue -> Emerald -> Obsidian with Yellow Accent)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0E2A47), // Deep Electric Blue
                  Color(0xFF0B2E26), // Deep Emerald Teal
                  Color(0xFF141821), // Obsidian Slate
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.45)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, $_citizenName',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14, color: Color(0xFFFACC15)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _ward,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF10B981)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.circle, size: 8, color: Color(0xFF34D399)),
                          const SizedBox(width: 5),
                          Text(
                            ApiConfig.useMockMode ? 'DEMO GRID' : 'LIVE GRID',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF34D399),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Ward Illumination Bar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF07090D).withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Ward Grid Illumination',
                              style: TextStyle(fontSize: 12, color: Colors.white70)),
                          Text(
                            '${(uptimeRatio * 100).toInt()}% Active',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF34D399),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 8,
                          width: double.infinity,
                          color: Colors.white12,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: uptimeRatio,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF38BDF8),
                                    Color(0xFF10B981),
                                    Color(0xFFFACC15),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFACC15),
                        Color(0xFF34D399),
                        Color(0xFF38BDF8),
                      ],
                    ),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: const Icon(Icons.add_a_photo_rounded, color: Colors.black),
                    label: const Text('Report a Dark Streetlight Now'),
                    onPressed: () => widget.onOpenReportWithType('Light Off'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Color-Coded Ward Metrics (Yellow / Blue / Green)
          Row(
            children: [
              _metricCard('Total Filed', MockComplaintStore.totalCount.toString(),
                  Icons.receipt_long_rounded, const Color(0xFFFACC15)),
              const SizedBox(width: 10),
              _metricCard('In Dispatch', MockComplaintStore.activeCount.toString(),
                  Icons.engineering_rounded, const Color(0xFF38BDF8)),
              const SizedBox(width: 10),
              _metricCard('Restored', MockComplaintStore.closedCount.toString(),
                  Icons.verified_rounded, const Color(0xFF10B981)),
            ],
          ),
          const SizedBox(height: 22),

          // Multi-Color Quick Hazard Tiles
          const Text(
            'Quick Fault Dispatch',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: [
              _shortcutTile(Icons.lightbulb_outline, 'Light Off', 'Total blackout',
                  const Color(0xFFFACC15), () => widget.onOpenReportWithType('Light Off')),
              _shortcutTile(Icons.flash_on_rounded, 'Flickering', 'Voltage drop',
                  const Color(0xFF38BDF8), () => widget.onOpenReportWithType('Flickering')),
              _shortcutTile(Icons.warning_amber_rounded, 'Damaged Pole', 'Urgent hazard',
                  const Color(0xFFFB7185), () => widget.onOpenReportWithType('Damaged Pole')),
              _shortcutTile(Icons.wb_sunny_outlined, 'Daytime On', 'Sensor/timer fault',
                  const Color(0xFF10B981), () => widget.onOpenReportWithType('Daytime On')),
            ],
          ),
          const SizedBox(height: 22),

          // Recent Activity Feed
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Live Ward Telemetry',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: widget.onOpenComplaints,
                child: const Text('Track All â†’', style: TextStyle(color: Color(0xFF38BDF8))),
              ),
            ],
          ),
          ...recent.map((item) {
            final isClosed = item.status == 'Closed';
            final isAssigned = item.status == 'Assigned';
            final badgeColor = isClosed
                ? const Color(0xFF10B981)
                : (isAssigned ? const Color(0xFF38BDF8) : const Color(0xFFFACC15));

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF10151E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.wb_incandescent_rounded, color: badgeColor, size: 22),
                ),
                title: Text(
                  '${item.area} â€¢${item.poleId}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                subtitle: Text(
                  '${item.faultType} â€”${item.description}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    item.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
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
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.14),
              const Color(0xFF10151E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _shortcutTile(
      IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF10151E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(sub, style: const TextStyle(fontSize: 10, color: Colors.white54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
