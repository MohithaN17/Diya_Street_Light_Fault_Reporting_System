import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../l10n/app_strings.dart';
import '../main.dart';

class _BengaluruZoneRef {
  final String name;
  final double lat;
  final double lng;
  const _BengaluruZoneRef(this.name, this.lat, this.lng);
}

const List<_BengaluruZoneRef> _kBengaluruWards = [
  _BengaluruZoneRef('Channasandra / RR Nagar', 12.9022, 77.5186),
  _BengaluruZoneRef('Vijayanagar / Govindarajanagar', 12.9719, 77.5327),
  _BengaluruZoneRef('Jayanagar 4th Block', 12.9250, 77.5938),
  _BengaluruZoneRef('Koramangala / HSR Layout', 12.9352, 77.6245),
  _BengaluruZoneRef('Indiranagar / HAL', 12.9784, 77.6408),
  _BengaluruZoneRef('Whitefield / ITPL', 12.9698, 77.7500),
  _BengaluruZoneRef('Malleshwaram / Rajajinagar', 13.0035, 77.5704),
  _BengaluruZoneRef('Hebbal / RT Nagar', 13.0358, 77.5970),
  _BengaluruZoneRef('Yelahanka New Town', 13.1007, 77.5963),
  _BengaluruZoneRef('Electronic City Phase 1', 12.8452, 77.6602),
];

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isSignUp = true;
  bool _skipOtp = true;
  bool _isLoading = false;
  bool _detectingGps = true;

  double _detectedLat = 12.902200;
  double _detectedLng = 77.518600;
  String _detectedWard = 'Detecting Bengaluru GPS...';
  bool _gpsLocked = false;

  @override
  void initState() {
    super.initState();
    _autoDetectGpsWard();
  }

  String _resolveNearestBengaluruWard(double lat, double lng) {
    _BengaluruZoneRef nearest = _kBengaluruWards.first;
    double bestDist = double.infinity;
    for (final zone in _kBengaluruWards) {
      final dLat = zone.lat - lat;
      final dLng = zone.lng - lng;
      final distSq = (dLat * dLat) + (dLng * dLng);
      if (distSq < bestDist) {
        bestDist = distSq;
        nearest = zone;
      }
    }
    if (math.sqrt(bestDist) > 0.35) {
      return 'Bengaluru Urban (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
    }
    return nearest.name;
  }

  Future<void> _autoDetectGpsWard() async {
    setState(() => _detectingGps = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _detectedWard = 'Channasandra / RR Nagar';
          _detectingGps = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _detectedWard = 'Channasandra / RR Nagar';
          _detectingGps = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!mounted) return;
      setState(() {
        _detectedLat = pos.latitude;
        _detectedLng = pos.longitude;
        _detectedWard = _resolveNearestBengaluruWard(pos.latitude, pos.longitude);
        _gpsLocked = true;
        _detectingGps = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _detectedWard = 'Channasandra / RR Nagar';
        _detectingGps = false;
      });
    }
  }

  Future<void> _handleAuthSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_skipOtp && _otpController.text.trim().length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 4+ digit OTP or enable Instant Demo Mode.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    // Ensure live backend mode so newly registered citizens start strictly with 0 cases
    ApiConfig.useMockMode = false;

    final prefs = await SharedPreferences.getInstance();
    final contact = _contactController.text.trim();
    final cleanWard = _detectedWard.replaceAll(RegExp(r'\s*\(.*\)$'), '').trim();

    await prefs.setDouble('citizen_lat', _detectedLat);
    await prefs.setDouble('citizen_lng', _detectedLng);
    await prefs.setString('citizen_ward', cleanWard);

    if (_isSignUp) {
      await prefs.setString('citizen_name', _nameController.text.trim());
      await prefs.setString('citizen_contact', contact);
      await prefs.setString('registered_$contact', _nameController.text.trim());
    } else {
      final savedName = prefs.getString('registered_$contact');
      await prefs.setString('citizen_contact', contact);
      await prefs.setString(
        'citizen_name',
        (savedName != null && savedName.isNotEmpty) ? savedName : 'Citizen',
      );
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  Future<void> _loginWithDemoUser(String name, String contact) async {
    setState(() => _isLoading = true);
    ApiConfig.useMockMode = false;
    final prefs = await SharedPreferences.getInstance();
    final cleanWard = _detectedWard.replaceAll(RegExp(r'\s*\(.*\)$'), '').trim();
    await prefs.setDouble('citizen_lat', _detectedLat);
    await prefs.setDouble('citizen_lng', _detectedLng);
    await prefs.setString('citizen_ward', cleanWard);
    await prefs.setString('citizen_name', name);
    await prefs.setString('citizen_contact', contact);
    await prefs.setString('registered_$contact', name);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  Future<void> _loginWithDemoUser(String name, String contact) async {
    setState(() => _isLoading = true);
    ApiConfig.useMockMode = false;
    final prefs = await SharedPreferences.getInstance();
    final cleanWard = _detectedWard.replaceAll(RegExp(r'\s*\(.*\)$'), '').trim();
    await prefs.setDouble('citizen_lat', _detectedLat);
    await prefs.setDouble('citizen_lng', _detectedLng);
    await prefs.setString('citizen_ward', cleanWard);
    await prefs.setString('citizen_name', name);
    await prefs.setString('citizen_contact', contact);
    await prefs.setString('registered_$contact', name);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Language Switcher Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          AppStrings.t('portal_badge'),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                      const LanguageSwitcherPill(),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFF59E0B), width: 1.5),
                      ),
                      child: Image.asset(
                        'assets/icon/diya_icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.t('app_name'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.t('tagline'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DEMO ACCOUNTS (PRE-SEEDED CASES)',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final u in const [
                              ('Ramesh Kumar', '+919845011223'),
                              ('Ananya Rao', '+919900122334'),
                              ('Suresh Gowda', '+919741233445'),
                              ('Divya Sharma', '+919611344556'),
                            ])
                              ActionChip(
                                avatar: const Icon(Icons.person_rounded, size: 15, color: Color(0xFFD97706)),
                                label: Text('\ (\)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                backgroundColor: Colors.white,
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                                onPressed: _isLoading ? null : () => _loginWithDemoUser(u.$1, u.$2),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFFE2E8F0), width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Segmented Sign Up / Login Switcher
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _isSignUp = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: _isSignUp
                                          ? const Color(0xFF0F172A)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      AppStrings.t('tab_signup'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _isSignUp
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _isSignUp = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: !_isSignUp
                                          ? const Color(0xFF0F172A)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      AppStrings.t('tab_login'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: !_isSignUp
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          _isSignUp
                              ? AppStrings.t('create_account')
                              : AppStrings.t('citizen_login'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isSignUp
                              ? AppStrings.t('signup_hint')
                              : AppStrings.t('login_hint'),
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 14),

                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(color: Color(0xFF0F172A)),
                            decoration: InputDecoration(
                              labelText: AppStrings.t('full_name'),
                              prefixIcon: const Icon(
                                Icons.person_outline_rounded,
                                size: 20,
                                color: Color(0xFFD97706),
                              ),
                            ),
                            validator: (v) => (_isSignUp &&
                                    (v == null || v.trim().isEmpty))
                                ? AppStrings.t('enter_name')
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],

                        TextFormField(
                          controller: _contactController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: Color(0xFF0F172A)),
                          decoration: InputDecoration(
                            labelText: AppStrings.t('mobile_label'),
                            prefixIcon: const Icon(
                              Icons.phone_outlined,
                              size: 20,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? AppStrings.t('enter_mobile')
                              : null,
                        ),
                        const SizedBox(height: 12),

                        // Auto-Detected GPS Ward Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _gpsLocked
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            children: [
                              _detectingGps
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFFD97706),
                                      ),
                                    )
                                  : Icon(
                                      _gpsLocked
                                          ? Icons.gps_fixed_rounded
                                          : Icons.location_on_rounded,
                                      size: 19,
                                      color: _gpsLocked
                                          ? const Color(0xFF059669)
                                          : const Color(0xFFD97706),
                                    ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _gpsLocked
                                          ? AppStrings.t('auto_gps_zone')
                                          : AppStrings.t('ward_location'),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF92400E),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _detectedWard,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF0F172A),
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${_detectedLat.toStringAsFixed(6)}, ${_detectedLng.toStringAsFixed(6)}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B),
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh GPS',
                                icon: const Icon(Icons.refresh_rounded,
                                    size: 19, color: Color(0xFF475569)),
                                onPressed:
                                    _detectingGps ? null : _autoDetectGpsWard,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: const Color(0xFFD97706),
                          title: Text(
                            AppStrings.t('demo_mode'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          subtitle: Text(
                            AppStrings.t('demo_mode_sub'),
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF64748B)),
                          ),
                          value: _skipOtp,
                          onChanged: (val) => setState(() => _skipOtp = val),
                        ),
                        if (!_skipOtp) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: AppStrings.t('otp_label'),
                              prefixIcon: const Icon(Icons.lock_outline_rounded,
                                  size: 20),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        FilledButton.icon(
                          onPressed: _isLoading ? null : _handleAuthSubmit,
                          icon: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  _isSignUp
                                      ? Icons.person_add_alt_1_rounded
                                      : Icons.login_rounded,
                                  size: 19,
                                  color: const Color(0xFFFBBF24),
                                ),
                          label: Text(
                            _isLoading
                                ? AppStrings.t('submitting')
                                : (_isSignUp
                                    ? AppStrings.t('signup_btn')
                                    : AppStrings.t('login_btn')),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _isSignUp = !_isSignUp),
                          child: Text(
                            _isSignUp
                                ? AppStrings.t('switch_to_login')
                                : AppStrings.t('switch_to_signup'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

