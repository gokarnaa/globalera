import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/erp_models.dart';
import 'supabase_api.dart';

enum AppThemePreset {
  lightBrand('Executive Light', Color(0xFF0F2E5A), Brightness.light),
  navy('Deep Navy', Color(0xFF1E3A8A), Brightness.dark),
  darkGraphite('Dark Graphite', Color(0xFF38BDF8), Brightness.dark),
  sand('Warm Sand', Color(0xFFB45309), Brightness.light);

  final String label;
  final Color seedColor;
  final Brightness brightness;
  const AppThemePreset(this.label, this.seedColor, this.brightness);
}

class AppSettings extends ChangeNotifier {
  static const String defaultSupabaseUrl =
      'https://yycybsmwuixixfmocrcz.supabase.co';
  static const String defaultSupabaseAnonKey =
      'sb_publishable_e8g5bAQNbCGpuI3aC0P1SA_Lb02m1cO';
  static const String defaultOtaApiBase = 'https://globalera.com.np';

  AppThemePreset _themePreset = AppThemePreset.lightBrand;
  String _supabaseUrl = defaultSupabaseUrl;
  String _supabaseAnonKey = defaultSupabaseAnonKey;
  String _otaApiBase = defaultOtaApiBase;
  bool _biometricEnabled = false;
  bool _pinLockEnabled = true;
  String _privacyPin = '';
  UserSession? _session;

  AppThemePreset get themePreset => _themePreset;
  String get supabaseUrl => _supabaseUrl;
  String get supabaseAnonKey => _supabaseAnonKey;
  String get otaApiBase => _otaApiBase;
  bool get biometricEnabled => _biometricEnabled;
  bool get pinLockEnabled => _pinLockEnabled;
  String get privacyPin => _privacyPin;
  UserSession? get session => _session;
  bool get isLoggedIn => _session != null;
  // Compulsory 4-digit PIN lock whenever logged in; Biometric is optional
  bool get shouldShowLockOnLaunch =>
      _session != null && _privacyPin.length == 4;

  SupabaseApi get api => SupabaseApi(
        baseUrl: _supabaseUrl,
        anonKey: _supabaseAnonKey,
      );

  ThemeData get themeData {
    final scheme = ColorScheme.fromSeed(
      seedColor: _themePreset.seedColor,
      brightness: _themePreset.brightness,
    );
    Color scaffoldBg;
    if (_themePreset == AppThemePreset.sand) {
      scaffoldBg = const Color(0xFFFBF7F0);
    } else if (_themePreset == AppThemePreset.navy) {
      scaffoldBg = const Color(0xFF0B162C);
    } else if (_themePreset == AppThemePreset.darkGraphite) {
      scaffoldBg = const Color(0xFF121417);
    } else {
      scaffoldBg = const Color(0xFFF4F7FB);
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 1,
        backgroundColor: _themePreset == AppThemePreset.navy
            ? const Color(0xFF0E1C36)
            : (_themePreset == AppThemePreset.darkGraphite
                ? const Color(0xFF161920)
                : (_themePreset == AppThemePreset.sand
                    ? const Color(0xFFFFFDF9)
                    : Colors.white)),
        titleTextStyle: TextStyle(
          fontSize: 17.5,
          fontWeight: FontWeight.w800,
          color: _themePreset.brightness == Brightness.dark
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF0F172A),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: _themePreset == AppThemePreset.navy
            ? const Color(0xFF12213D)
            : (_themePreset == AppThemePreset.darkGraphite
                ? const Color(0xFF1B1F26)
                : (_themePreset == AppThemePreset.sand
                    ? const Color(0xFFFFFDF9)
                    : Colors.white)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: _themePreset == AppThemePreset.navy
            ? const Color(0xFF12213D)
            : (_themePreset == AppThemePreset.darkGraphite
                ? const Color(0xFF1B1F26)
                : (_themePreset == AppThemePreset.sand
                    ? const Color(0xFFFFFDF9)
                    : Colors.white)),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _themePreset == AppThemePreset.navy
            ? const Color(0xFF0D1930)
            : (_themePreset == AppThemePreset.darkGraphite
                ? const Color(0xFF14171D)
                : (_themePreset == AppThemePreset.sand
                    ? const Color(0xFFF6EFE4)
                    : const Color(0xFFF8FAFC))),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIdx = prefs.getInt('theme_preset') ?? 0;
    if (themeIdx >= 0 && themeIdx < AppThemePreset.values.length) {
      _themePreset = AppThemePreset.values[themeIdx];
    }
    _supabaseUrl = prefs.getString('supabase_url') ?? defaultSupabaseUrl;
    _supabaseAnonKey =
        prefs.getString('supabase_anon_key') ?? defaultSupabaseAnonKey;
    final savedOta = prefs.getString('ota_api_base');
    _otaApiBase = (savedOta == null || savedOta.trim().isEmpty)
        ? defaultOtaApiBase
        : savedOta.trim();
    _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    _pinLockEnabled = prefs.getBool('pin_lock_enabled') ?? true;
    _privacyPin = prefs.getString('privacy_pin') ?? '';

    final rawSession = prefs.getString('user_session_json');
    if (rawSession != null && rawSession.isNotEmpty) {
      try {
        _session = UserSession.fromJson(
            jsonDecode(rawSession) as Map<String, dynamic>);
      } catch (_) {
        _session = null;
      }
    }
    notifyListeners();
  }

  Future<void> completeFirstTimeLogin({
    required UserSession session,
    required String pin,
    required bool enableBiometric,
  }) async {
    _session = session;
    _privacyPin = pin;
    _pinLockEnabled = pin.length == 4;
    _biometricEnabled = enableBiometric;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_session_json', jsonEncode(session.toJson()));
    await prefs.setString('privacy_pin', _privacyPin);
    await prefs.setBool('pin_lock_enabled', _pinLockEnabled);
    await prefs.setBool('biometric_enabled', _biometricEnabled);
    notifyListeners();
  }

  Future<void> logout() async {
    _session = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_session_json');
    notifyListeners();
  }

  Future<void> setThemePreset(AppThemePreset preset) async {
    _themePreset = preset;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_preset', preset.index);
    notifyListeners();
  }

  Future<void> updateServerConfig({
    required String supabaseUrl,
    required String supabaseAnonKey,
    required String otaApiBase,
  }) async {
    _supabaseUrl =
        supabaseUrl.trim().isEmpty ? defaultSupabaseUrl : supabaseUrl.trim();
    _supabaseAnonKey = supabaseAnonKey.trim().isEmpty
        ? defaultSupabaseAnonKey
        : supabaseAnonKey.trim();
    _otaApiBase =
        otaApiBase.trim().isEmpty ? defaultOtaApiBase : otaApiBase.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('supabase_url', _supabaseUrl);
    await prefs.setString('supabase_anon_key', _supabaseAnonKey);
    await prefs.setString('ota_api_base', _otaApiBase);
    notifyListeners();
  }

  Future<void> updateSecurity({
    required bool biometricEnabled,
    bool? pinLockEnabled,
    String? privacyPin,
  }) async {
    _biometricEnabled = biometricEnabled;
    if (pinLockEnabled != null) _pinLockEnabled = pinLockEnabled;
    if (privacyPin != null && privacyPin.length == 4) {
      _privacyPin = privacyPin;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', _biometricEnabled);
    await prefs.setBool('pin_lock_enabled', _pinLockEnabled);
    await prefs.setString('privacy_pin', _privacyPin);
    notifyListeners();
  }
}
