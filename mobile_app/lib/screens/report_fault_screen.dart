import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class FaultOption {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;

  const FaultOption({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

const List<FaultOption> kFaultOptions = [
  FaultOption(
    label: 'Completely Off',
    subtitle: 'Total blackout / dead bulb',
    icon: Icons.lightbulb_outline_rounded,
    color: Color(0xFFFB7185),
  ),
  FaultOption(
    label: 'Flickering',
    subtitle: 'Blinking / unstable power',
    icon: Icons.flash_on_rounded,
    color: Color(0xFFF59E0B),
  ),
  FaultOption(
    label: 'Partially Working',
    subtitle: 'Dim glow / half LEDs out',
    icon: Icons.brightness_medium_rounded,
    color: Color(0xFF38BDF8),
  ),
  FaultOption(
    label: 'Damaged Pole',
    subtitle: 'Exposed wire / bent pole',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFF97316),
  ),
  FaultOption(
    label: 'Daytime On',
    subtitle: 'Burning during daylight',
    icon: Icons.wb_sunny_outlined,
    color: Color(0xFF10B981),
  ),
];

class ReportFaultScreen extends StatefulWidget {
  final String initialFaultType;
  final VoidCallback onSubmitted;

  const ReportFaultScreen({
    super.key,
    this.initialFaultType = 'Completely Off',
    required this.onSubmitted,
  });

  @override
  State<ReportFaultScreen> createState() => _ReportFaultScreenState();
}

class _ReportFaultScreenState extends State<ReportFaultScreen> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController();
  final _poleIdController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _latController = TextEditingController(text: '12.902200');
  final _lngController = TextEditingController(text: '77.518600');

  final List<String> _zones = [
    'Residential',
    'School / College',
    'Hospital',
    'Main Junction',
  ];

  late String _selectedFaultType;
  String _selectedZone = 'Residential';
  bool _useManualCoords = false;
  bool _fetchingGps = false;
  bool _processingPhoto = false;
  bool _isSubmitting = false;

  File? _selectedImage;
  Uint8List? _rawImageBytes;
  Uint8List? _geotaggedBytes;
  DateTime? _capturedAt;
  Timer? _restampDebounce;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _selectedFaultType = _normalizeFaultType(widget.initialFaultType);
    _prefillWard();
  }

  Future<void> _prefillWard() async {
    final prefs = await SharedPreferences.getInstance();
    final savedWard = prefs.getString('citizen_ward');
    final savedLat = prefs.getDouble('citizen_lat');
    final savedLng = prefs.getDouble('citizen_lng');
    if (!mounted) return;
    setState(() {
      if (savedWard != null &&
          savedWard.isNotEmpty &&
          _areaController.text.isEmpty) {
        _areaController.text = savedWard;
      }
      if (savedLat != null) _latController.text = savedLat.toStringAsFixed(6);
      if (savedLng != null) _lngController.text = savedLng.toStringAsFixed(6);
    });
    // Refresh live GPS right when the Report tab opens so photo stamps are exact
    _fetchLiveLocation(silent: true);
  }

  String _normalizeFaultType(String raw) {
    if (raw == 'Light Off') return 'Completely Off';
    final exists = kFaultOptions.any((o) => o.label == raw);
    return exists ? raw : 'Completely Off';
  }

  FaultOption get _currentFaultOption => kFaultOptions.firstWhere(
        (o) => o.label == _selectedFaultType,
        orElse: () => kFaultOptions.first,
      );

  @override
  void didUpdateWidget(covariant ReportFaultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFaultType != widget.initialFaultType) {
      setState(() =>
          _selectedFaultType = _normalizeFaultType(widget.initialFaultType));
      _scheduleRestamp();
    }
  }

  void _scheduleRestamp() {
    if (_rawImageBytes == null) return;
    _restampDebounce?.cancel();
    _restampDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (_rawImageBytes == null || !mounted) return;
      final stamped = await _burnGpsMapCameraOverlay(
        rawBytes: _rawImageBytes!,
        lat: _latController.text.trim(),
        lng: _lngController.text.trim(),
        area: _areaController.text.trim(),
        poleId: _poleIdController.text.trim(),
        faultType: _selectedFaultType,
        capturedAt: _capturedAt ?? DateTime.now(),
      );
      File? updatedFile = _selectedImage;
      if (!kIsWeb) {
        final tempPath =
            '${Directory.systemTemp.path}/diya_geotag_${DateTime.now().millisecondsSinceEpoch}.png';
        updatedFile = await File(tempPath).writeAsBytes(stamped);
      }
      if (!mounted) return;
      setState(() {
        _geotaggedBytes = stamped;
        _selectedImage = updatedFile;
      });
    });
  }

  Future<void> _fetchLiveLocation({bool silent = false}) async {
    setState(() => _fetchingGps = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!silent) {
          _showSnack('Location services are disabled. Enable GPS or use Manual Mode.');
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!silent) {
          _showSnack('Location permission denied. Switch to Manual Coordinates.');
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _latController.text = position.latitude.toStringAsFixed(6);
        _lngController.text = position.longitude.toStringAsFixed(6);
      });
      _scheduleRestamp();
      if (!silent) {
        _showSnack('GPS coordinates locked!');
      }
    } catch (e) {
      if (!silent) {
        _showSnack('GPS error: $e');
      }
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<ui.Image> _decodeUiImage(Uint8List bytes) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, (ui.Image img) {
      completer.complete(img);
    });
    return completer.future;
  }

  String _formatGpsTimestamp(DateTime dt) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    final dayName = days[dt.weekday - 1];
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$dayName, $dd/$mm/$yyyy $hh:$min $ampm GMT +05:30';
  }

  Future<Uint8List> _burnGpsMapCameraOverlay({
    required Uint8List rawBytes,
    required String lat,
    required String lng,
    required String area,
    required String poleId,
    required String faultType,
    required DateTime capturedAt,
  }) async {
    final ui.Image original = await _decodeUiImage(rawBytes);
    final double w = original.width.toDouble();
    final double h = original.height.toDouble();

    final double baseScale = (w / 900).clamp(0.55, 2.5);
    final double scale = math.min(baseScale, (h * 0.36) / 178);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawImage(original, Offset.zero, Paint());

    final faultOpt = kFaultOptions.firstWhere(
      (o) => o.label == faultType,
      orElse: () => kFaultOptions.first,
    );
    final double topMargin = 18 * scale;
    final double statusPillW = 285 * scale;
    final double statusPillH = 38 * scale;
    final Rect statusPillRect =
        Rect.fromLTWH(topMargin, topMargin, statusPillW, statusPillH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(statusPillRect, Radius.circular(12 * scale)),
      Paint()..color = const Color(0xD90B1120),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(statusPillRect, Radius.circular(12 * scale)),
      Paint()
        ..color = faultOpt.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale,
    );
    canvas.drawCircle(
      Offset(topMargin + 18 * scale, topMargin + statusPillH / 2),
      6 * scale,
      Paint()..color = faultOpt.color,
    );
    final statusTextPainter = TextPainter(
      text: TextSpan(
        text: 'CONDITION: ${faultType.toUpperCase()}',
        style: TextStyle(
          color: faultOpt.color,
          fontSize: 13.5 * scale,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: statusPillW - (36 * scale));
    statusTextPainter.paint(
      canvas,
      Offset(topMargin + 32 * scale,
          topMargin + (statusPillH - statusTextPainter.height) / 2),
    );

    final double margin = 18 * scale;
    final double cardHeight = 178 * scale;
    final Rect cardRect = Rect.fromLTWH(
      margin,
      h - cardHeight - margin,
      w - (margin * 2),
      cardHeight,
    );
    final RRect cardRRect =
        RRect.fromRectAndRadius(cardRect, Radius.circular(16 * scale));

    canvas.drawRRect(cardRRect, Paint()..color = const Color(0xD90B1120));
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * scale,
    );

    final double mapPad = 12 * scale;
    final double mapSize = cardHeight - (mapPad * 2);
    final Rect mapRect = Rect.fromLTWH(
      cardRect.left + mapPad,
      cardRect.top + mapPad,
      mapSize,
      mapSize,
    );
    final RRect mapRRect =
        RRect.fromRectAndRadius(mapRect, Radius.circular(12 * scale));

    canvas.save();
    canvas.clipRRect(mapRRect);

    canvas.drawRect(mapRect, Paint()..color = const Color(0xFF182534));
    canvas.drawRect(
      Rect.fromLTWH(
        mapRect.left + mapSize * 0.56,
        mapRect.top + mapSize * 0.10,
        mapSize * 0.38,
        mapSize * 0.30,
      ),
      Paint()..color = const Color(0xFF153B2E),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        mapRect.left + mapSize * 0.06,
        mapRect.top + mapSize * 0.64,
        mapSize * 0.34,
        mapSize * 0.30,
      ),
      Paint()..color = const Color(0xFF123A54),
    );

    final roadPaint = Paint()
      ..color = const Color(0xFF334458)
      ..strokeWidth = 4.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(mapRect.left, mapRect.top + mapSize * 0.35),
      Offset(mapRect.right, mapRect.top + mapSize * 0.42),
      roadPaint,
    );
    canvas.drawLine(
      Offset(mapRect.left + mapSize * 0.38, mapRect.top),
      Offset(mapRect.left + mapSize * 0.48, mapRect.bottom),
      roadPaint,
    );

    final mainAvenuePaint = Paint()
      ..color = const Color(0x88F59E0B)
      ..strokeWidth = 5.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(mapRect.left, mapRect.bottom - mapSize * 0.22),
      Offset(mapRect.right, mapRect.top + mapSize * 0.18),
      mainAvenuePaint,
    );

    final Offset pinTip = mapRect.center.translate(0, 6 * scale);
    canvas.drawCircle(
        pinTip, 24 * scale, Paint()..color = const Color(0x3338BDF8));
    canvas.drawCircle(
      pinTip,
      24 * scale,
      Paint()
        ..color = const Color(0x8838BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    final Offset pinHead = pinTip.translate(0, -18 * scale);
    final double pinRadius = 11 * scale;
    final pinPaint = Paint()..color = const Color(0xFFEF4444);

    final Path pinTail = Path()
      ..moveTo(pinHead.dx - pinRadius * 0.85, pinHead.dy + pinRadius * 0.35)
      ..lineTo(pinTip.dx, pinTip.dy)
      ..lineTo(pinHead.dx + pinRadius * 0.85, pinHead.dy + pinRadius * 0.35)
      ..close();
    canvas.drawPath(pinTail, pinPaint);
    canvas.drawCircle(pinHead, pinRadius, pinPaint);
    canvas.drawCircle(pinHead, 4.2 * scale, Paint()..color = Colors.white);

    canvas.restore();

    canvas.drawRRect(
      mapRRect,
      Paint()
        ..color = const Color(0x4438BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );

    final double badgeW = 205 * scale;
    final double badgeH = 24 * scale;
    final Rect badgeRect = Rect.fromLTWH(
      cardRect.right - badgeW - (12 * scale),
      cardRect.top + (10 * scale),
      badgeW,
      badgeH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(badgeRect, Radius.circular(8 * scale)),
      Paint()..color = const Color(0x26F59E0B),
    );
    final badgePainter = TextPainter(
      text: TextSpan(
        text: 'BESCOM DIYA • GPS STAMP',
        style: TextStyle(
          color: const Color(0xFFFBBF24),
          fontSize: 11 * scale,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: badgeW - 8);
    badgePainter.paint(
      canvas,
      Offset(badgeRect.left + (8 * scale), badgeRect.top + (5 * scale)),
    );

    final double textLeft = mapRect.right + (14 * scale);
    final double textMaxWidth = cardRect.right - textLeft - (12 * scale);

    final String cityTitle = area.isNotEmpty
        ? '$area, Bengaluru, Karnataka'
        : 'Bengaluru, Karnataka, India';
    final String polePrefix = poleId.isNotEmpty ? 'Pole #$poleId • ' : '';
    final String subLine = '$polePrefix$faultType • BESCOM Grid';
    final String coordLine = 'Lat $lat°   Long $lng°';
    final String timeLine = _formatGpsTimestamp(capturedAt);

    final infoPainter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$cityTitle\n',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18 * scale,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          TextSpan(
            text: '$subLine\n',
            style: TextStyle(
              color: faultOpt.color,
              fontSize: 13.5 * scale,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          TextSpan(
            text: '$coordLine\n',
            style: TextStyle(
              color: const Color(0xFFFBBF24),
              fontSize: 14.5 * scale,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          TextSpan(
            text: timeLine,
            style: TextStyle(
              color: const Color(0xFF38BDF8),
              fontSize: 13 * scale,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 5,
      ellipsis: '...',
    )..layout(maxWidth: textMaxWidth);

    infoPainter.paint(canvas, Offset(textLeft, cardRect.top + (34 * scale)));

    final ui.Picture picture = recorder.endRecording();
    final ui.Image stampedImage =
        await picture.toImage(original.width, original.height);
    final ByteData? byteData =
        await stampedImage.toByteData(format: ui.ImageByteFormat.png);

    return byteData?.buffer.asUint8List() ?? rawBytes;
  }

  Future<void> _captureGeotaggedPhoto(ImageSource source) async {
    setState(() => _processingPhoto = true);

    if (!_useManualCoords) {
      await _fetchLiveLocation(silent: true);
    }

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) {
        if (mounted) setState(() => _processingPhoto = false);
        return;
      }

      final rawBytes = await picked.readAsBytes();
      final now = DateTime.now();
      final lat = _latController.text.trim();
      final lng = _lngController.text.trim();

      final stampedBytes = await _burnGpsMapCameraOverlay(
        rawBytes: rawBytes,
        lat: lat,
        lng: lng,
        area: _areaController.text.trim(),
        poleId: _poleIdController.text.trim(),
        faultType: _selectedFaultType,
        capturedAt: now,
      );

      File? geotaggedFile;
      if (!kIsWeb) {
        final tempPath =
            '${Directory.systemTemp.path}/diya_geotag_${now.millisecondsSinceEpoch}.png';
        geotaggedFile = await File(tempPath).writeAsBytes(stampedBytes);
      }

      if (!mounted) return;
      setState(() {
        _rawImageBytes = rawBytes;
        _geotaggedBytes = stampedBytes;
        _selectedImage = geotaggedFile;
        _capturedAt = now;
        _processingPhoto = false;
      });
      _showSnack('GPS & fault stamp applied to photo!');
    } catch (e) {
      if (mounted) setState(() => _processingPhoto = false);
      _showSnack('Photo capture error: $e');
    }
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('citizen_name') ?? 'Citizen';
    final contact = prefs.getString('citizen_contact') ?? 'unknown';

    if (ApiConfig.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 500));
      MockComplaintStore.addComplaint(
        area: _areaController.text.trim(),
        poleId: _poleIdController.text.trim(),
        description: _descriptionController.text.trim(),
        faultType: _selectedFaultType,
        zone: _selectedZone,
      );
      _onSubmitSuccess('Geotagged "$_selectedFaultType" report logged!');
      return;
    }

    try {
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.complaintsUrl));
      request.fields['citizen_name'] = name;
      request.fields['citizen_contact'] = contact;
      request.fields['latitude'] = _latController.text.trim();
      request.fields['longitude'] = _lngController.text.trim();
      request.fields['area'] = _areaController.text.trim();
      request.fields['pole_id'] = _poleIdController.text.trim();
      request.fields['fault_type'] = _selectedFaultType;
      request.fields['zone'] = _selectedZone;
      request.fields['description'] = _descriptionController.text.trim();

      if (_selectedImage != null && !kIsWeb) {
        request.files.add(
            await http.MultipartFile.fromPath('photo', _selectedImage!.path));
      } else if (_geotaggedBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'photo',
          _geotaggedBytes!,
          filename: 'diya_geotag.png',
        ));
      }

      final response =
          await request.send().timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 201) {
        _onSubmitSuccess('Fault report dispatched to BESCOM command center!');
      } else {
        _showSnack('Server error (${response.statusCode}). Try again.');
      }
    } catch (_) {
      MockComplaintStore.addComplaint(
        area: _areaController.text.trim(),
        poleId: _poleIdController.text.trim(),
        description: _descriptionController.text.trim(),
        faultType: _selectedFaultType,
        zone: _selectedZone,
      );
      _onSubmitSuccess('Backend unreachable — Saved locally in Demo Mode.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _onSubmitSuccess(String message) {
    _poleIdController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedImage = null;
      _rawImageBytes = null;
      _geotaggedBytes = null;
      _capturedAt = null;
      _isSubmitting = false;
    });
    _showSnack(message);
    widget.onSubmitted();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _restampDebounce?.cancel();
    _areaController.dispose();
    _poleIdController.dispose();
    _descriptionController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeOpt = _currentFaultOption;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Step 1: Streetlight Condition & Priority Zone
            _sectionHeader('1. Fault Condition & Priority Zone'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kFaultOptions.map((opt) {
                final selected = _selectedFaultType == opt.label;
                return ChoiceChip(
                  avatar: Icon(
                    opt.icon,
                    size: 16,
                    color: selected ? const Color(0xFF0B1120) : opt.color,
                  ),
                  label: Text(opt.label),
                  selected: selected,
                  selectedColor: const Color(0xFFF59E0B),
                  backgroundColor: const Color(0xFF111827),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF1E293B),
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? const Color(0xFF0B1120)
                        : const Color(0xFFCBD5E1),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedFaultType = opt.label);
                    _scheduleRestamp();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _zones.map((zone) {
                  final selected = _selectedZone == zone;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(zone),
                      selected: selected,
                      selectedColor: const Color(0xFF1E293B),
                      backgroundColor: const Color(0xFF111827),
                      side: BorderSide(
                        color: selected
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF1E293B),
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF94A3B8),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _selectedZone = zone),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Step 2: Direct Photo Capture & GPS Watermark Preview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionHeader('2. Geotagged Photo Evidence'),
                if (_geotaggedBytes != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_rounded,
                            size: 13, color: Color(0xFF34D399)),
                        SizedBox(width: 4),
                        Text(
                          'GPS STAMPED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF1E293B)),
              ),
              child: Column(
                children: [
                  if (_processingPhoto)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: Color(0xFFF59E0B)),
                          SizedBox(height: 12),
                          Text(
                            'Embedding GPS coordinates & timestamp...',
                            style: TextStyle(
                                fontSize: 12.5, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                    )
                  else if (_geotaggedBytes != null)
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _geotaggedBytes!,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Location, fault status & timestamp burned onto image',
                          style:
                              TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 22, horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B1120),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF1E293B)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: activeOpt.color.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_a_photo_rounded,
                              size: 28,
                              color: activeOpt.color,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Capture Streetlight Photo',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Automatically stamps Bengaluru GPS coordinates, pole ID, and time',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon:
                              const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Take Photo',
                              style: TextStyle(fontSize: 13.5)),
                          onPressed: _processingPhoto
                              ? null
                              : () =>
                                  _captureGeotaggedPhoto(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: Color(0xFF334155)),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.photo_library_outlined,
                              size: 18),
                          label: const Text('Gallery',
                              style: TextStyle(fontSize: 13.5)),
                          onPressed: _processingPhoto
                              ? null
                              : () =>
                                  _captureGeotaggedPhoto(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Step 3: Location & Pole Details
            _sectionHeader('3. Location & Pole Details'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _areaController,
                    onChanged: (_) => _scheduleRestamp(),
                    decoration: const InputDecoration(
                      labelText: 'BESCOM Sub-Division / Area *',
                      hintText: 'e.g., Jayanagar 4th Block',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _poleIdController,
                    onChanged: (_) => _scheduleRestamp(),
                    decoration: const InputDecoration(
                      labelText: 'Pole #',
                      hintText: 'P-14',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Landmark & Hazard Description *',
                hintText: 'e.g., Near RNSIT main gate, dark stretch on 80ft road',
                alignLabelWithHint: true,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Describe the landmark'
                  : null,
            ),
            const SizedBox(height: 16),

            // Compact GPS Coordinates Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1E293B)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.my_location_rounded,
                              color: Color(0xFF38BDF8), size: 18),
                          SizedBox(width: 8),
                          Text(
                            'GPS Coordinates',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Text(
                            'Edit',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF94A3B8)),
                          ),
                          Switch(
                            activeThumbColor: const Color(0xFFF59E0B),
                            value: _useManualCoords,
                            onChanged: (v) =>
                                setState(() => _useManualCoords = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!_useManualCoords)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF334155)),
                            foregroundColor: const Color(0xFF38BDF8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: _fetchingGps
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.gps_fixed_rounded, size: 17),
                          label: const Text('Lock Current GPS Location',
                              style: TextStyle(fontSize: 13)),
                          onPressed:
                              _fetchingGps ? null : () => _fetchLiveLocation(),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latController,
                          readOnly: !_useManualCoords,
                          onChanged: (_) => _scheduleRestamp(),
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Latitude'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lngController,
                          readOnly: !_useManualCoords,
                          onChanged: (_) => _scheduleRestamp(),
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Longitude'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
              ),
              icon: _isSubmitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF0B1120),
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 19),
              label: Text(
                  _isSubmitting ? 'Submitting...' : 'Submit Geotagged Report'),
              onPressed: _isSubmitting ? null : _submitComplaint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 14.5,
        color: Colors.white,
      ),
    );
  }
}