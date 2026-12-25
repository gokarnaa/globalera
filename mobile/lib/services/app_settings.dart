import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  static const String defaultOtaApiBase = '';

  AppThemePreset _themePreset = AppThemePreset.lightBrand;
  String _supabaseUrl = defaultSupabaseUrl;
  String _supabaseAnonKey = defaultSupabaseAnonKey;
  String _otaApiBase = defaultOtaApiBase;
  bool _biometricEnabled = false;
  String _privacyPin = '1234';

  AppThemePreset get themePreset => _themePreset;
  String get supabaseUrl => _supabaseUrl;
  String get supabaseAnonKey => _supabaseAnonKey;
  String get otaApiBase => _otaApiBase;
  bool get biometricEnabled => _biometricEnabled;
  String get privacyPin => _privacyPin;

  SupabaseApi get api => SupabaseApi(
        baseUrl: _supabaseUrl,
        anonKey: _supabaseAnonKey,
      );

  ThemeData get themeData {
    final scheme = ColorScheme.fromSeed(
      seedColor: _themePreset.seedColor,
      brightness: _themePreset.brightness,
    );
    Color? scaffoldBg;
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
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
    _otaApiBase = prefs.getString('ota_api_base') ?? defaultOtaApiBase;
    _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    _privacyPin = prefs.getString('privacy_pin') ?? '1234';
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
    _otaApiBase = otaApiBase.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('supabase_url', _supabaseUrl);
    await prefs.setString('supabase_anon_key', _supabaseAnonKey);
    await prefs.setString('ota_api_base', _otaApiBase);
    notifyListeners();
  }

  Future<void> updateSecurity({
    required bool biometricEnabled,
    String? privacyPin,
  }) async {
    _biometricEnabled = biometricEnabled;
    if (privacyPin != null && privacyPin.length == 4) {
      _privacyPin = privacyPin;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', _biometricEnabled);
    await prefs.setString('privacy_pin', _privacyPin);
    notifyListeners();
  }
}
