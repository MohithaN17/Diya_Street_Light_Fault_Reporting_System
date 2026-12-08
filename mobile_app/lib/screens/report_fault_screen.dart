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
    icon: Icons.lightbulb_outline,
    color: Color(0xFFFB7185),
  ),
  FaultOption(
    label: 'Flickering',
    subtitle: 'Blinking / unstable power',
    icon: Icons.flash_on_rounded,
    color: Color(0xFFFACC15),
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

  final List<String> _zones = ['Residential', 'School / College', 'Hospital', 'Main Junction'];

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
      setState(() => _selectedFaultType = _normalizeFaultType(widget.initialFaultType));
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
        _showSnack('Satellite GPS coordinates locked!');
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
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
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

    // 1. Draw the captured camera photo
    canvas.drawImage(original, Offset.zero, Paint());

    // 2. Top-Left Fault Status Stamp Pill directly on the photo
    final faultOpt = kFaultOptions.firstWhere(
      (o) => o.label == faultType,
      orElse: () => kFaultOptions.first,
    );
    final double topMargin = 18 * scale;
    final double statusPillW = 285 * scale;
    final double statusPillH = 38 * scale;
    final Rect statusPillRect = Rect.fromLTWH(topMargin, topMargin, statusPillW, statusPillH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(statusPillRect, Radius.circular(12 * scale)),
      Paint()..color = const Color(0xD9090D14),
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
      Offset(topMargin + 32 * scale, topMargin + (statusPillH - statusTextPainter.height) / 2),
    );

    // 3. Bottom Floating GPS Map Camera Card
    final double margin = 18 * scale;
    final double cardHeight = 178 * scale;
    final Rect cardRect = Rect.fromLTWH(
      margin,
      h - cardHeight - margin,
      w - (margin * 2),
      cardHeight,
    );
    final RRect cardRRect = RRect.fromRectAndRadius(cardRect, Radius.circular(16 * scale));

    canvas.drawRRect(cardRRect, Paint()..color = const Color(0xD4090D14));
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * scale,
    );

    // 4. Left Mini-Map Tile with Streets & Red Pin
    final double mapPad = 12 * scale;
    final double mapSize = cardHeight - (mapPad * 2);
    final Rect mapRect = Rect.fromLTWH(
      cardRect.left + mapPad,
      cardRect.top + mapPad,
      mapSize,
      mapSize,
    );
    final RRect mapRRect = RRect.fromRectAndRadius(mapRect, Radius.circular(12 * scale));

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
      ..color = const Color(0x88FACC15)
      ..strokeWidth = 5.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(mapRect.left, mapRect.bottom - mapSize * 0.22),
      Offset(mapRect.right, mapRect.top + mapSize * 0.18),
      mainAvenuePaint,
    );

    final Offset pinTip = mapRect.center.translate(0, 6 * scale);
    canvas.drawCircle(pinTip, 24 * scale, Paint()..color = const Color(0x3338BDF8));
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

    // 5. Top-Right "GPS Map Camera • DIYA" Pill
    final double badgeW = 195 * scale;
    final double badgeH = 24 * scale;
    final Rect badgeRect = Rect.fromLTWH(
      cardRect.right - badgeW - (12 * scale),
      cardRect.top + (10 * scale),
      badgeW,
      badgeH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(badgeRect, Radius.circular(8 * scale)),
      Paint()..color = const Color(0x26FACC15),
    );
    final badgePainter = TextPainter(
      text: TextSpan(
        text: '📍 GPS Map Camera • DIYA',
        style: TextStyle(
          color: const Color(0xFFFACC15),
          fontSize: 11.5 * scale,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: badgeW - 8);
    badgePainter.paint(
      canvas,
      Offset(badgeRect.left + (8 * scale), badgeRect.top + (4 * scale)),
    );

    // 6. Right Side Address, Pole #, Fault Condition, Coordinates & Timestamp
    final double textLeft = mapRect.right + (14 * scale);
    final double textMaxWidth = cardRect.right - textLeft - (12 * scale);

    final String cityTitle =
        area.isNotEmpty ? '$area, Bengaluru, Karnataka' : 'Bengaluru, Karnataka, India';
    final String polePrefix = poleId.isNotEmpty ? 'Pole #$poleId • ' : '';
    final String subLine = '$polePrefix$faultType • Streetlight Grid Sector';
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
              color: const Color(0xFFFACC15),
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
    final ui.Image stampedImage = await picture.toImage(original.width, original.height);
    final ByteData? byteData =
        await stampedImage.toByteData(format: ui.ImageByteFormat.png);

    return byteData?.buffer.asUint8List() ?? rawBytes;
  }

  Future<void> _captureGeotaggedPhoto(ImageSource source, {String? overrideFaultType}) async {
    final activeFault = overrideFaultType ?? _selectedFaultType;
    setState(() {
      _selectedFaultType = activeFault;
      _processingPhoto = true;
    });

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
        faultType: activeFault,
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
      _showSnack('Geotagged "$activeFault" photo stamped!');
    } catch (e) {
      if (mounted) setState(() => _processingPhoto = false);
      _showSnack('Camera error: $e');
    }
  }

  /// Full-Screen Smart Camera HUD showing all fault options right above the shutter
  Future<void> _openSmartCameraHud() async {
    if (!_useManualCoords) {
      _fetchLiveLocation(silent: true);
    }

    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _SmartCameraHudScreen(
          initialFaultType: _selectedFaultType,
          initialZone: _selectedZone,
          initialPoleId: _poleIdController.text,
          lat: _latController.text,
          lng: _lngController.text,
        ),
      ),
    );

    if (result != null && mounted) {
      final chosenFault = result['faultType'] as String;
      final chosenZone = result['zone'] as String;
      final chosenPole = result['poleId'] as String;
      final chosenSource = result['source'] as ImageSource;

      setState(() {
        _selectedFaultType = chosenFault;
        _selectedZone = chosenZone;
        if (chosenPole.isNotEmpty) {
          _poleIdController.text = chosenPole;
        }
      });

      await _captureGeotaggedPhoto(chosenSource, overrideFaultType: chosenFault);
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
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.complaintsUrl));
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
        request.files.add(await http.MultipartFile.fromPath('photo', _selectedImage!.path));
      } else if (_geotaggedBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'photo',
          _geotaggedBytes!,
          filename: 'diya_geotag.png',
        ));
      }

      final response = await request.send().timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 201) {
        _onSubmitSuccess('Geotagged fault report submitted to municipal grid!');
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
      _onSubmitSuccess('Backend offline — Saved locally in Demo Mode.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _onSubmitSuccess(String message) {
    _areaController.clear();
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Smart Camera HUD Launcher Card
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('1. Smart Camera & Geotag Evidence',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                if (_geotaggedBytes != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_on, size: 13, color: Color(0xFF34D399)),
                        SizedBox(width: 4),
                        Text('MAP STAMPED',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF34D399))),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF10151E),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: activeOpt.color.withValues(alpha: 0.45)),
              ),
              child: Column(
                children: [
                  if (_processingPhoto)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: Color(0xFFFACC15)),
                          SizedBox(height: 10),
                          Text('Rendering GPS Map card & fault stamp...',
                              style: TextStyle(fontSize: 12, color: Colors.white70)),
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
                          'Fault condition, mini-map & GPS are burned into this photo',
                          style: TextStyle(fontSize: 11, color: Colors.white54),
                        ),
                      ],
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          Icon(Icons.camera_enhance_rounded, size: 38, color: activeOpt.color),
                          const SizedBox(height: 8),
                          const Text(
                            'Open Smart Camera HUD to pick fault mode while snapping',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFACC15), Color(0xFF10B981)],
                            ),
                          ),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.camera_alt_rounded, color: Colors.black, size: 19),
                            label: const Text('Open Smart Camera HUD',
                                style: TextStyle(fontSize: 13, color: Colors.black)),
                            onPressed: _processingPhoto ? null : _openSmartCameraHud,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: Color(0xFF38BDF8)),
                            foregroundColor: const Color(0xFF38BDF8),
                          ),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Gallery', style: TextStyle(fontSize: 13)),
                          onPressed: _processingPhoto
                              ? null
                              : () => _captureGeotaggedPhoto(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Streetlight Fault Condition Chips (Synced with Camera HUD)
            const Text('2. Streetlight Condition',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
                    color: selected ? Colors.black : opt.color,
                  ),
                  label: Text(opt.label),
                  selected: selected,
                  selectedColor: opt.color,
                  backgroundColor: const Color(0xFF10151E),
                  side: BorderSide(
                    color: selected ? opt.color : Colors.white12,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedFaultType = opt.label);
                    _scheduleRestamp();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            const Text('3. Sensitivity Zone (Auto-Priority)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _zones.map((zone) {
                final selected = _selectedZone == zone;
                return ChoiceChip(
                  label: Text(zone),
                  selected: selected,
                  selectedColor: const Color(0xFF10B981),
                  backgroundColor: const Color(0xFF10151E),
                  side: BorderSide(
                    color: selected ? const Color(0xFF10B981) : Colors.white12,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedZone = zone),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Area & Pole ID Row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _areaController,
                    onChanged: (_) => _scheduleRestamp(),
                    decoration: const InputDecoration(
                      labelText: 'Area / Ward *',
                      hintText: 'e.g., RR Nagar',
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
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Landmark & Hazard Description *',
                hintText: 'e.g., Outside RNSIT main gate, near school crossing',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Describe the landmark' : null,
            ),
            const SizedBox(height: 18),

            // Electric Blue Radar GPS Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0C223A), Color(0xFF10151E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.radar, color: Color(0xFF38BDF8), size: 20),
                          SizedBox(width: 8),
                          Text('4. Pole GPS Coordinates',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      Row(
                        children: [
                          const Text('Manual', style: TextStyle(fontSize: 12, color: Colors.white70)),
                          Switch(
                            activeThumbColor: const Color(0xFF38BDF8),
                            value: _useManualCoords,
                            onChanged: (v) => setState(() => _useManualCoords = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!_useManualCoords)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF38BDF8)),
                          foregroundColor: const Color(0xFF38BDF8),
                        ),
                        icon: _fetchingGps
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location),
                        label: const Text('Refresh Satellite GPS'),
                        onPressed: _fetchingGps ? null : () => _fetchLiveLocation(),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latController,
                          readOnly: !_useManualCoords,
                          onChanged: (_) => _scheduleRestamp(),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Latitude'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lngController,
                          readOnly: !_useManualCoords,
                          onChanged: (_) => _scheduleRestamp(),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Longitude'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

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
                  minimumSize: const Size(double.infinity, 52),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.black),
                label: Text(_isSubmitting ? 'Dispatching...' : 'Submit Geotagged Report'),
                onPressed: _isSubmitting ? null : _submitComplaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive Smart Camera HUD displaying all streetlight fault options right at capture time
class _SmartCameraHudScreen extends StatefulWidget {
  final String initialFaultType;
  final String initialZone;
  final String initialPoleId;
  final String lat;
  final String lng;

  const _SmartCameraHudScreen({
    required this.initialFaultType,
    required this.initialZone,
    required this.initialPoleId,
    required this.lat,
    required this.lng,
  });

  @override
  State<_SmartCameraHudScreen> createState() => _SmartCameraHudScreenState();
}

class _SmartCameraHudScreenState extends State<_SmartCameraHudScreen> {
  late String _selectedFault;
  late String _selectedZone;
  late TextEditingController _poleCtrl;

  final List<String> _zones = ['Residential', 'School / College', 'Hospital', 'Main Junction'];

  @override
  void initState() {
    super.initState();
    _selectedFault = widget.initialFaultType;
    _selectedZone = widget.initialZone;
    _poleCtrl = TextEditingController(text: widget.initialPoleId);
  }

  @override
  void dispose() {
    _poleCtrl.dispose();
    super.dispose();
  }

  FaultOption get _activeOption => kFaultOptions.firstWhere(
        (o) => o.label == _selectedFault,
        orElse: () => kFaultOptions.first,
      );

  void _triggerCapture(ImageSource source) {
    Navigator.of(context).pop({
      'faultType': _selectedFault,
      'zone': _selectedZone,
      'poleId': _poleCtrl.text.trim(),
      'source': source,
    });
  }

  @override
  Widget build(BuildContext context) {
    final opt = _activeOption;

    return Scaffold(
      backgroundColor: const Color(0xFF05070A),
      body: SafeArea(
        child: Column(
          children: [
            // Top HUD Telemetry Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10151E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.satellite_alt, size: 14, color: Color(0xFF38BDF8)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'GPS ${widget.lat}, ${widget.lng}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF38BDF8),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: const Text(
                      'GEOTAG ON',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF34D399),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Center Smart Viewfinder Reticle
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      opt.color.withValues(alpha: 0.12),
                      const Color(0xFF0B0F17),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: opt.color.withValues(alpha: 0.65), width: 2),
                ),
                child: Stack(
                  children: [
                    // Center Reticle Target
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: opt.color.withValues(alpha: 0.14),
                              border: Border.all(color: opt.color, width: 2),
                            ),
                            child: Icon(opt.icon, size: 42, color: opt.color),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: opt.color.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              'MODE: ${opt.label.toUpperCase()}',
                              style: TextStyle(
                                color: opt.color,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            opt.subtitle,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                    // Top Overlay: Quick Zone Selector inside Viewfinder
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _zones.map((z) {
                            final active = _selectedZone == z;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(z, style: const TextStyle(fontSize: 11)),
                                selected: active,
                                selectedColor: const Color(0xFF10B981),
                                backgroundColor: Colors.black54,
                                labelStyle: TextStyle(
                                  color: active ? Colors.black : Colors.white70,
                                  fontWeight: FontWeight.bold,
                                ),
                                onSelected: (_) => setState(() => _selectedZone = z),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    // Bottom Overlay: Quick Pole # Tagging inside Viewfinder
                    Positioned(
                      bottom: 12,
                      left: 14,
                      right: 14,
                      child: Row(
                        children: [
                          const Icon(Icons.tag, size: 16, color: Color(0xFFFACC15)),
                          const SizedBox(width: 6),
                          const Text('Pole ID:',
                              style: TextStyle(fontSize: 12, color: Colors.white70)),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 110,
                            height: 34,
                            child: TextField(
                              controller: _poleCtrl,
                              style: const TextStyle(fontSize: 12),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                                hintText: 'e.g. P-14',
                                filled: true,
                                fillColor: Colors.black87,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(color: Colors.white24),
                                ),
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

            // Bottom HUD Deck: All 5 Streetlight Fault Options + Camera Shutter
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              decoration: const BoxDecoration(
                color: Color(0xFF0E131C),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TAP STREETLIGHT CONDITION BEFORE SNAPPING:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Colors.white60,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: kFaultOptions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final item = kFaultOptions[idx];
                        final isSelected = _selectedFault == item.label;
                        return InkWell(
                          onTap: () => setState(() => _selectedFault = item.label),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 126,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? item.color.withValues(alpha: 0.22)
                                  : const Color(0xFF151C28),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? item.color : Colors.white12,
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Icon(item.icon, size: 16, color: item.color),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: isSelected ? Colors.white : Colors.white70,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10, color: Colors.white54),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Shutter Controls Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Gallery + Geotag Button
                      Column(
                        children: [
                          IconButton.outlined(
                            style: IconButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF38BDF8)),
                              foregroundColor: const Color(0xFF38BDF8),
                            ),
                            icon: const Icon(Icons.photo_library_outlined),
                            onPressed: () => _triggerCapture(ImageSource.gallery),
                          ),
                          const Text('Gallery',
                              style: TextStyle(fontSize: 10, color: Colors.white60)),
                        ],
                      ),

                      // Main Glowing Camera Shutter Button
                      GestureDetector(
                        onTap: () => _triggerCapture(ImageSource.camera),
                        child: Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: opt.color, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: opt.color.withValues(alpha: 0.35),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: opt.color,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.black,
                              size: 32,
                            ),
                          ),
                        ),
                      ),

                      // Info / Auto-Stamp Indicator
                      const Column(
                        children: [
                          Icon(Icons.verified_outlined, color: Color(0xFF10B981), size: 26),
                          SizedBox(height: 4),
                          Text('Auto-Stamp',
                              style: TextStyle(fontSize: 10, color: Color(0xFF34D399))),
                        ],
                      ),
                    ],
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
