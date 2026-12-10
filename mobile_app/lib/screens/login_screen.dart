import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    // Check if coordinates are within ~35 km of Bengaluru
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
          _detectedWard = 'Channasandra / RR Nagar (GPS Off)';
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
          _detectedWard = 'Channasandra / RR Nagar (Default)';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isSignUp
              ? 'Account created! Location auto-locked to $cleanWard.'
              : 'Welcome back! Location synced to $cleanWard.',
        ),
      ),
    );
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
      backgroundColor: const Color(0xFF0B1120),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        'BENGALURU BESCOM • CITIZEN PORTAL',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 78,
                      height: 78,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/icon/diya_icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'DIYA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Report dark streets & track BESCOM repairs live',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1E293B)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Segmented Sign Up / Login Tab Switcher
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B1120),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF1E293B)),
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
                                          ? const Color(0xFFF59E0B)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      'New User • Sign Up',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _isSignUp
                                            ? const Color(0xFF0B1120)
                                            : const Color(0xFF94A3B8),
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
                                          ? const Color(0xFFF59E0B)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Text(
                                      'Existing • Login',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: !_isSignUp
                                            ? const Color(0xFF0B1120)
                                            : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        Text(
                          _isSignUp
                              ? 'Create Citizen Account'
                              : 'Citizen Login',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isSignUp
                              ? 'Your BESCOM ward is detected automatically via GPS'
                              : 'Sign in with your registered phone or email',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 16),

                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Full Name *',
                              prefixIcon: Icon(Icons.person_outline_rounded,
                                  size: 20),
                            ),
                            validator: (v) => (_isSignUp &&
                                    (v == null || v.trim().isEmpty))
                                ? 'Enter your full name'
                                : null,
                          ),
                          const SizedBox(height: 14),
                        ],

                        TextFormField(
                          controller: _contactController,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number or Email *',
                            prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter your mobile number or email'
                              : null,
                        ),
                        const SizedBox(height: 14),

                        // Auto-Detected GPS Ward Pill (Replaces manual ward typing)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B1120),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _gpsLocked
                                  ? const Color(0xFF10B981)
                                      .withValues(alpha: 0.45)
                                  : const Color(0xFF1E293B),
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
                                        color: Color(0xFF38BDF8),
                                      ),
                                    )
                                  : Icon(
                                      _gpsLocked
                                          ? Icons.gps_fixed_rounded
                                          : Icons.location_on_outlined,
                                      size: 18,
                                      color: _gpsLocked
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFF59E0B),
                                    ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _gpsLocked
                                          ? 'Auto-Detected GPS Zone'
                                          : 'Ward / Location',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _detectedWard,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${_detectedLat.toStringAsFixed(6)}, ${_detectedLng.toStringAsFixed(6)}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF38BDF8),
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh GPS',
                                icon: const Icon(Icons.refresh_rounded,
                                    size: 19, color: Color(0xFF94A3B8)),
                                onPressed:
                                    _detectingGps ? null : _autoDetectGpsWard,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: const Color(0xFFF59E0B),
                          title: const Text(
                            'Instant Demo Mode (Skip OTP)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Bypass SMS OTP verification during demo',
                            style: TextStyle(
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
                            decoration: const InputDecoration(
                              labelText: '4-Digit OTP Code',
                              prefixIcon:
                                  Icon(Icons.lock_outline_rounded, size: 20),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),

                        FilledButton.icon(
                          onPressed: _isLoading ? null : _handleAuthSubmit,
                          icon: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF0B1120),
                                  ),
                                )
                              : Icon(
                                  _isSignUp
                                      ? Icons.person_add_alt_1_rounded
                                      : Icons.login_rounded,
                                  size: 19,
                                ),
                          label: Text(
                            _isLoading
                                ? 'Please wait...'
                                : (_isSignUp
                                    ? 'Sign Up & Enter DIYA'
                                    : 'Login to DIYA'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _isSignUp = !_isSignUp),
                          child: Text(
                            _isSignUp
                                ? 'Already registered? Switch to Login'
                                : 'New citizen? Create an account (Sign Up)',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF59E0B),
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