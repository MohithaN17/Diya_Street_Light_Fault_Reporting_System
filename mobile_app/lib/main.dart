import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_strings.dart';
import 'screens/login_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/report_fault_screen.dart';
import 'screens/my_complaints_screen.dart';
import 'screens/profile_screen.dart';

void main() {
  runApp(const DiyaApp());
}

class DiyaApp extends StatelessWidget {
  const DiyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const pureWhite = Color(0xFFFFFFFF);
    const softCanvas = Color(0xFFF8FAFC);
    const borderHairline = Color(0xFFE2E8F0);
    const deepCharcoal = Color(0xFF0F172A);
    const streetlightAmber = Color(0xFFD97706);

    return ValueListenableBuilder<String>(
      valueListenable: AppStrings.lang,
      builder: (context, langCode, __) {
        return MaterialApp(key: ValueKey(langCode),
          title: 'DIYA — Bengaluru Street Light Portal',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: pureWhite,
            colorScheme: const ColorScheme.light(
              primary: streetlightAmber,
              onPrimary: pureWhite,
              secondary: deepCharcoal,
              onSecondary: pureWhite,
              tertiary: Color(0xFF059669),
              surface: pureWhite,
              onSurface: deepCharcoal,
              surfaceContainerHighest: softCanvas,
              outline: borderHairline,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: pureWhite,
              foregroundColor: deepCharcoal,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: pureWhite,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: borderHairline, width: 1.2),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: softCanvas,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              labelStyle: const TextStyle(color: Color(0xFF475569)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: borderHairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: borderHairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: streetlightAmber, width: 1.8),
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: deepCharcoal,
                foregroundColor: pureWhite,
                padding:
                    const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: deepCharcoal,
                foregroundColor: pureWhite,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
          builder: (context, child) {
            return Container(
              color: const Color(0xFFF1F5F9),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ClipRect(child: child),
                ),
              ),
            );
          },
          home: const AuthGate(),
        );
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool? _isLoggedIn;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final contact = prefs.getString('citizen_contact');
    setState(() => _isLoggedIn = contact != null && contact.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoggedIn == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _isLoggedIn! ? const HomeShell() : const LoginScreen();
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  String _selectedFaultType = 'Light Off';

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeDashboardScreen(
        onOpenReportWithType: (type) {
          setState(() {
            _selectedFaultType = type;
            _currentIndex = 1;
          });
        },
        onOpenComplaints: () => setState(() => _currentIndex = 2),
      ),
      ReportFaultScreen(
        initialFaultType: _selectedFaultType,
        onSubmitted: () => setState(() => _currentIndex = 2),
      ),
      const MyComplaintsScreen(),
      ProfileScreen(onLogout: _logout),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 66,
        backgroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: const Color(0xFFF59E0B),
                  width: 1.4,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icon/diya_icon.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t('app_name'),
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    AppStrings.t('civic_subtitle'),
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageSwitcherPill(),
          ),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: const Color(0xFFFEF3C7),
          selectedIndex: _currentIndex,
          onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined, color: Color(0xFF64748B)),
              selectedIcon:
                  const Icon(Icons.home_rounded, color: Color(0xFFD97706)),
              label: AppStrings.t('nav_home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.add_a_photo_outlined,
                  color: Color(0xFF64748B)),
              selectedIcon: const Icon(Icons.add_a_photo_rounded,
                  color: Color(0xFFD97706)),
              label: AppStrings.t('nav_report'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined,
                  color: Color(0xFF64748B)),
              selectedIcon: const Icon(Icons.receipt_long_rounded,
                  color: Color(0xFFD97706)),
              label: AppStrings.t('nav_tickets'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded,
                  color: Color(0xFF64748B)),
              selectedIcon:
                  const Icon(Icons.person_rounded, color: Color(0xFFD97706)),
              label: AppStrings.t('nav_profile'),
            ),
          ],
        ),
      ),
    );
  }
}
