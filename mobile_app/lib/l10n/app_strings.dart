import 'package:flutter/material.dart';

class AppStrings {
  static final ValueNotifier<String> lang = ValueNotifier<String>('en');

  static void setLang(String code) {
    lang.value = code;
  }

  static const Map<String, Map<String, String>> _strings = {
    'en': {
      'app_name': 'DIYA',
      'civic_subtitle': 'BESCOM Bengaluru Civic Grid',
      'portal_badge': 'BENGALURU BESCOM • CITIZEN PORTAL',
      'tagline': 'Report dark streets & track BESCOM repairs live',
      'tab_signup': 'New User • Sign Up',
      'tab_login': 'Existing • Login',
      'create_account': 'Create Citizen Account',
      'citizen_login': 'Citizen Login',
      'signup_hint': 'Your BESCOM ward is detected automatically via GPS',
      'login_hint': 'Sign in with your registered mobile number',
      'full_name': 'Full Name *',
      'enter_name': 'Enter your full name',
      'mobile_label': 'Mobile Number *',
      'enter_mobile': 'Enter your mobile number',
      'auto_gps_zone': 'Auto-Detected GPS Zone',
      'ward_location': 'Ward / Location',
      'demo_mode': 'Instant Demo Mode (Skip OTP)',
      'demo_mode_sub': 'Bypass SMS OTP verification during demo',
      'otp_label': '4-Digit OTP Code',
      'signup_btn': 'Sign Up & Enter DIYA',
      'login_btn': 'Login to DIYA',
      'switch_to_login': 'Already registered? Switch to Login',
      'switch_to_signup': 'New citizen? Create an account (Sign Up)',
      'nav_home': 'Home',
      'nav_report': 'Report',
      'nav_tickets': 'My Tickets',
      'nav_profile': 'Profile',
      'live_badge': 'LIVE',
      // Home Dashboard
      'welcome_back': 'Welcome,',
      'grid_status': 'Streetlight Grid Status',
      'total_reports': 'My Total Reports',
      'active_cases': 'Active / In Progress',
      'resolved_cases': 'Resolved',
      'quick_report': 'Quick Fault Report',
      'quick_report_sub': 'Tap a category to snap a geotagged photo',
      'cat_light_off': 'Light Off',
      'cat_flickering': 'Flickering',
      'cat_damaged': 'Damaged Pole',
      'cat_sparking': 'Exposed Wire',
      'view_my_tickets': 'Track My Tickets Live',
      // Report Fault Screen
      'report_title': 'Report Streetlight Fault',
      'capture_photo': 'Capture Geotagged Streetlight Photo',
      'retake_photo': 'Retake Photo',
      'fault_category': 'Fault Category',
      'zone_type': 'Nearby Sensitive Zone',
      'pole_id_opt': 'Pole ID (Optional)',
      'description_label': 'Fault Description *',
      'submit_report': 'Submit Geotagged Report',
      'submitting': 'Submitting...',
      // My Complaints Screen
      'my_tickets_title': 'My Registered Complaints',
      'live_sync_hint': 'Auto-syncs with BESCOM dashboard every 3s',
      'no_cases_title': '0 Cases Registered',
      'no_cases_body':
          'You have no active or past complaints yet.\nTap "Report" below to capture a streetlight fault.',
      'status_pending': 'PENDING',
      'status_assigned': 'ASSIGNED',
      'status_resolved': 'RESOLVED',
      'status_closed': 'CLOSED',
      'status_reopened': 'RE-OPENED',
      'assigned_tech': 'Assigned Technician',
      'recase_btn': 'Issue Not Fixed? Re-Open Case',
      'recase_sent': 'Case re-opened and escalated to HIGH priority!',
      // Profile Screen
      'profile_title': 'Citizen Profile',
      'language_pref': 'App Language',
      'backend_url': 'Server IP Configuration',
      'logout_btn': 'Sign Out',
    },
    'kn': {
      'app_name': 'ದಿಯಾ (DIYA)',
      'civic_subtitle': 'ಬೆಸ್ಕಾಂ ಬೆಂಗಳೂರು ಬೀದಿ ದೀಪ ಜಾಲ',
      'portal_badge': 'ಬೆಂಗಳೂರು ಬೆಸ್ಕಾಂ • ನಾಗರಿಕ ಪೋರ್ಟಲ್',
      'tagline': 'ಕತ್ತಲೆಯ ಬೀದಿಗಳನ್ನು ವರದಿ ಮಾಡಿ ಮತ್ತು ದುರಸ್ತಿ ಗಮನಿಸಿ',
      'tab_signup': 'ಹೊಸ ಬಳಕೆದಾರ • ನೋಂದಣಿ',
      'tab_login': 'ಲಾಗಿನ್',
      'create_account': 'ನಾಗರಿಕ ಖಾತೆ ತೆರೆಯಿರಿ',
      'citizen_login': 'ನಾಗರಿಕ ಲಾಗಿನ್',
      'signup_hint': 'ನಿಮ್ಮ ಬೆಸ್ಕಾಂ ವಾರ್ಡ್ ಜಿಪಿಎಸ್ ಮೂಲಕ ಸ್ವಯಂ ಪತ್ತೆಯಾಗುತ್ತದೆ',
      'login_hint': 'ನಿಮ್ಮ ನೋಂದಾಯಿತ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯೊಂದಿಗೆ ಲಾಗಿನ್ ಆಗಿ',
      'full_name': 'ಪೂರ್ಣ ಹೆಸರು *',
      'enter_name': 'ನಿಮ್ಮ ಪೂರ್ಣ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'mobile_label': 'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ *',
      'enter_mobile': 'ನಿಮ್ಮ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ',
      'auto_gps_zone': 'ಸ್ವಯಂ ಪತ್ತೆಯಾದ ಜಿಪಿಎಸ್ ವಲಯ',
      'ward_location': 'ವಾರ್ಡ್ / ಸ್ಥಳ',
      'demo_mode': 'ತ್ವರಿತ ಡೆಮೊ ಮೋಡ್ (OTP ರಹಿತ)',
      'demo_mode_sub': 'ಡೆಮೊ ಸಮಯದಲ್ಲಿ SMS OTP ಪರಿಶೀಲನೆ ಬಿಟ್ಟುಬಿಡಿ',
      'otp_label': '4-ಅಂಕಿಯ OTP ಕೋಡ್',
      'signup_btn': 'ನೋಂದಾಯಿಸಿ ಮತ್ತು ಪ್ರವೇಶಿಸಿ',
      'login_btn': 'ಲಾಗಿನ್ ಆಗಿ',
      'switch_to_login': 'ಈಗಾಗಲೇ ನೋಂದಾಯಿಸಿದ್ದೀರಾ? ಲಾಗಿನ್ ಮಾಡಿ',
      'switch_to_signup': 'ಹೊಸ ನಾಗರಿಕರೇ? ಖಾತೆ ತೆರೆಯಿರಿ',
      'nav_home': 'ಮುಖಪುಟ',
      'nav_report': 'ದೂರು ನೀಡಿ',
      'nav_tickets': 'ನನ್ನ ದೂರುಗಳು',
      'nav_profile': 'ಪ್ರೊಫೈಲ್',
      'live_badge': 'ಲೈವ್',
      // Home Dashboard
      'welcome_back': 'ಸ್ವಾಗತ,',
      'grid_status': 'ಬೀದಿ ದೀಪಗಳ ಸ್ಥಿತಿ',
      'total_reports': 'ಒಟ್ಟು ದೂರುಗಳು',
      'active_cases': 'ಪ್ರಗತಿಯಲ್ಲಿದೆ',
      'resolved_cases': 'ಪರಿಹರಿಸಲಾಗಿದೆ',
      'quick_report': 'ತ್ವರಿತ ದೂರು ದಾಖಲಿಸಿ',
      'quick_report_sub': 'ದೀಪದ ಫೋಟೋ ತೆಗೆಯಲು ವಿಭಾಗವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'cat_light_off': 'ದೀಪ ಉರಿಯುತ್ತಿಲ್ಲ',
      'cat_flickering': 'ಮಿನುಗುತ್ತಿರುವ ದೀಪ',
      'cat_damaged': 'ಹಾನಿಗೊಳಗಾದ ಕಂಬ',
      'cat_sparking': 'ತೆರೆದ ತಂತಿ / ಕಿಡಿ',
      'view_my_tickets': 'ನನ್ನ ದೂರುಗಳನ್ನು ಲೈವ್ ಆಗಿ ನೋಡಿ',
      // Report Fault Screen
      'report_title': 'ಬೀದಿ ದೀಪದ ದೂರು ನೀಡಿ',
      'capture_photo': 'ಜಿಪಿಎಸ್ ಬೀದಿ ದೀಪದ ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'retake_photo': 'ಮತ್ತೆ ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'fault_category': 'ದೋಷದ ವಿಧ',
      'zone_type': 'ಹತ್ತಿರದ ಪ್ರಮುಖ ಸ್ಥಳ',
      'pole_id_opt': 'ಕಂಬದ ಸಂಖ್ಯೆ (ಐಚ್ಛಿಕ)',
      'description_label': 'ದೋಷದ ವಿವರಣೆ *',
      'submit_report': 'ಜಿಪಿಎಸ್ ದೂರು ಸಲ್ಲಿಸಿ',
      'submitting': 'ಸಲ್ಲಿಸಲಾಗುತ್ತಿದೆ...',
      // My Complaints Screen
      'my_tickets_title': 'ನನ್ನ ದಾಖಲಾದ ದೂರುಗಳು',
      'live_sync_hint': 'ಪ್ರತಿ 3 ಸೆಕೆಂಡಿಗೆ ಬೆಸ್ಕಾಂ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ನೊಂದಿಗೆ ಸಿಂಕ್ ಆಗುತ್ತದೆ',
      'no_cases_title': '0 ದೂರುಗಳು ದಾಖಲಾಗಿವೆ',
      'no_cases_body':
          'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ದೂರುಗಳನ್ನು ದಾಖಲಿಸಿಲ್ಲ.\nದೂರು ನೀಡಲು ಕೆಳಗಿನ "ದೂರು ನೀಡಿ" ಒತ್ತಿರಿ.',
      'status_pending': 'ಬಾಕಿಯಿದೆ',
      'status_assigned': 'ತಂತ್ರಜ್ಞರನ್ನು ನಿಯೋಜಿಸಲಾಗಿದೆ',
      'status_resolved': 'ಪರಿಹರಿಸಲಾಗಿದೆ',
      'status_closed': 'ಮುಚ್ಚಲಾಗಿದೆ',
      'status_reopened': 'ಮರು-ತೆರೆಯಲಾಗಿದೆ',
      'assigned_tech': 'ನಿಯೋಜಿತ ತಂತ್ರಜ್ಞರು',
      'recase_btn': 'ಸರಿಹೋಗಿಲ್ಲವೇ? ದೂರನ್ನು ಮರು-ತೆರೆಯಿರಿ',
      'recase_sent': 'ದೂರನ್ನು ಮರು-ತೆರೆಯಲಾಗಿದೆ ಮತ್ತು ಹೆಚ್ಚಿನ ಆದ್ಯತೆ ನೀಡಲಾಗಿದೆ!',
      // Profile Screen
      'profile_title': 'ನಾಗರಿಕ ಪ್ರೊಫೈಲ್',
      'language_pref': 'ಅಪ್ಲಿಕೇಶನ್ ಭಾಷೆ',
      'backend_url': 'ಸರ್ವರ್ IP ಸೆಟ್ಟಿಂಗ್',
      'logout_btn': 'ಲಾಗ್ ಔಟ್',
    },
    'hi': {
      'app_name': 'दिया (DIYA)',
      'civic_subtitle': 'बेसकॉम बेंगलुरु स्ट्रीटलाइट ग्रिड',
      'portal_badge': 'बेंगलुरु बेसकॉम • नागरिक पोर्टल',
      'tagline': 'अंधेरी सड़कों की रिपोर्ट करें और मरम्मत लाइव ट्रैक करें',
      'tab_signup': 'नया उपयोगकर्ता • पंजीकरण',
      'tab_login': 'लॉगिन',
      'create_account': 'नागरिक खाता बनाएं',
      'citizen_login': 'नागरिक लॉगिन',
      'signup_hint': 'आपका बेसकॉम वार्ड जीपीएस द्वारा स्वतः पहचाना जाता है',
      'login_hint': 'अपने पंजीकृत मोबाइल नंबर से साइन इन करें',
      'full_name': 'पूरा नाम *',
      'enter_name': 'अपना पूरा नाम दर्ज करें',
      'mobile_label': 'मोबाइल नंबर *',
      'enter_mobile': 'अपना मोबाइल नंबर दर्ज करें',
      'auto_gps_zone': 'स्वतः पहचाना गया जीपीएस क्षेत्र',
      'ward_location': 'वार्ड / स्थान',
      'demo_mode': 'इंस्टेंट डेमो मोड (OTP छोड़ें)',
      'demo_mode_sub': 'डेमो के दौरान SMS OTP सत्यापन छोड़ें',
      'otp_label': '4-अंकीय OTP कोड',
      'signup_btn': 'पंजीकरण करें और प्रवेश करें',
      'login_btn': 'लॉगिन करें',
      'switch_to_login': 'पहले से पंजीकृत हैं? लॉगिन करें',
      'switch_to_signup': 'नए नागरिक हैं? नया खाता बनाएं',
      'nav_home': 'होम',
      'nav_report': 'शिकायत',
      'nav_tickets': 'मेरी शिकायतें',
      'nav_profile': 'प्रोफ़ाइल',
      'live_badge': 'लाइव',
      // Home Dashboard
      'welcome_back': 'स्वागत है,',
      'grid_status': 'स्ट्रीटलाइट ग्रिड स्थिति',
      'total_reports': 'मेरी कुल शिकायतें',
      'active_cases': 'प्रगति पर',
      'resolved_cases': 'समाधान हो गया',
      'quick_report': 'त्वरित शिकायत दर्ज करें',
      'quick_report_sub': 'जियोटैग फोटो लेने के लिए श्रेणी चुनें',
      'cat_light_off': 'लाइट बंद है',
      'cat_flickering': 'लाइट झपक रही है',
      'cat_damaged': 'क्षतिग्रस्त खंभा',
      'cat_sparking': 'खुला तार / चिंगारी',
      'view_my_tickets': 'मेरी शिकायतें लाइव ट्रैक करें',
      // Report Fault Screen
      'report_title': 'स्ट्रीटलाइट खराबी की रिपोर्ट करें',
      'capture_photo': 'जियोटैग स्ट्रीटलाइट फोटो लें',
      'retake_photo': 'पुनः फोटो लें',
      'fault_category': 'खराबी की श्रेणी',
      'zone_type': 'नज़दीकी संवेदनशील क्षेत्र',
      'pole_id_opt': 'पोल आईडी (वैकल्पिक)',
      'description_label': 'खराबी का विवरण *',
      'submit_report': 'जियोटैग शिकायत भेजें',
      'submitting': 'भेजा जा रहा है...',
      // My Complaints Screen
      'my_tickets_title': 'मेरी दर्ज शिकायतें',
      'live_sync_hint': 'हर 3 सेकंड में बेसकॉम डैशबोर्ड से सिंक होता है',
      'no_cases_title': '0 शिकायतें दर्ज हैं',
      'no_cases_body':
          'आपकी अभी तक कोई शिकायत दर्ज नहीं है।\nशिकायत दर्ज करने के लिए नीचे "शिकायत" पर टैप करें।',
      'status_pending': 'लंबित',
      'status_assigned': 'तकनीशियन नियुक्त',
      'status_resolved': 'समाधान हो गया',
      'status_closed': 'बंद',
      'status_reopened': 'पुनः खोला गया',
      'assigned_tech': 'नियुक्त तकनीशियन',
      'recase_btn': 'समस्या हल नहीं हुई? केस फिर से खोलें',
      'recase_sent': 'केस फिर से खोल दिया गया है और उच्च प्राथमिकता दी गई है!',
      // Profile Screen
      'profile_title': 'नागरिक प्रोफ़ाइल',
      'language_pref': 'ऐप भाषा',
      'backend_url': 'सर्वर IP सेटिंग',
      'logout_btn': 'लॉग आउट',
    },
  };

  static String t(String key) =>
      _strings[lang.value]?[key] ?? _strings['en']![key] ?? key;
}

class LanguageSwitcherPill extends StatelessWidget {
  const LanguageSwitcherPill({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppStrings.lang,
      builder: (context, current, _) {
        const items = [
          ('en', 'EN'),
          ('kn', 'ಕನ್ನಡ'),
          ('hi', 'हिंदी'),
        ];
        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: items.map((entry) {
              final code = entry.$1;
              final label = entry.$2;
              final active = current == code;
              return GestureDetector(
                onTap: () => AppStrings.setLang(code),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF0F172A) : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : const Color(0xFF475569),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}