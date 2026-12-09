import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = 'Citizen';
  String _contact = '';
  String _ward = '';
  final _urlController = TextEditingController(text: ApiConfig.baseUrl);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name = prefs.getString('citizen_name') ?? 'Citizen';
      _contact = prefs.getString('citizen_contact') ?? 'Not set';
      _ward = prefs.getString('citizen_ward') ?? 'Channasandra / RR Nagar';
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0E2A47),
                  Color(0xFF0B2E26),
                  Color(0xFF10151E),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFFACC15), Color(0xFF10B981), Color(0xFF38BDF8)],
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFF07090D),
                    child: Text(
                      _name.isNotEmpty ? _name[0].toUpperCase() : 'C',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFFACC15)),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(_contact, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('Ward: $_ward',
                          style: const TextStyle(color: Color(0xFF34D399), fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Backend Connection Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF10151E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: const Color(0xFF10B981),
                  title: const Text('Offline Demo Mode',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    ApiConfig.useMockMode
                        ? 'Using local grid data for standalone testing'
                        : 'Connected to live FastAPI server',
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  value: ApiConfig.useMockMode,
                  onChanged: (val) => setState(() => ApiConfig.useMockMode = val),
                ),
                if (!ApiConfig.useMockMode) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: 'FastAPI Server URL',
                      hintText: 'https://your-render-url.onrender.com',
                    ),
                    onChanged: (v) => ApiConfig.baseUrl = v.trim(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Emergency Grid Helplines
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF10151E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.support_agent_rounded, color: Color(0xFF38BDF8)),
                    SizedBox(width: 8),
                    Text('24x7 Grid & Safety Helplines',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                Divider(height: 20, color: Colors.white12),
                Text('• BESCOM / Power Outage & Live Wire: 1912',
                    style: TextStyle(color: Colors.white70)),
                SizedBox(height: 6),
                Text('• BBMP Streetlight Control Room: 1533',
                    style: TextStyle(color: Colors.white70)),
                SizedBox(height: 6),
                Text('• Emergency Police & Night Safety: 112',
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 24),

          OutlinedButton.icon(
            icon: const Icon(Icons.logout, color: Color(0xFFFB7185)),
            label: const Text('Sign Out', style: TextStyle(color: Color(0xFFFB7185))),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Color(0xFFFB7185)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: widget.onLogout,
          ),
        ],
      ),
    );
  }
}