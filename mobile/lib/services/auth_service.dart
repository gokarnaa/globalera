import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/erp_models.dart';

class PhoneCheckResult {
  final String phone;
  final bool hasCustomPin;
  final int accountCount;
  final List<String> rolesFound;

  const PhoneCheckResult({
    required this.phone,
    required this.hasCustomPin,
    required this.accountCount,
    required this.rolesFound,
  });
}

class OtpSendResponse {
  final String phone;
  final String challengeToken;
  final int accountCount;
  final List<String> rolesFound;
  final int expiresInSeconds;

  const OtpSendResponse({
    required this.phone,
    required this.challengeToken,
    required this.accountCount,
    required this.rolesFound,
    required this.expiresInSeconds,
  });
}

class OtpVerifyResult {
  final List<UserSession> accounts;
  final String pinSetupToken;

  const OtpVerifyResult({
    required this.accounts,
    required this.pinSetupToken,
  });
}

class AuthService {
  static String _cleanBase(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) return 'https://globalera.com.np';
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  static Future<PhoneCheckResult> checkPhone({
    required String apiBaseUrl,
    required String phone,
  }) async {
    final url = Uri.parse('${_cleanBase(apiBaseUrl)}/api/auth/check-phone');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': phone.trim()}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'Phone lookup failed (HTTP ${res.statusCode}).')
              .toString());
    }

    return PhoneCheckResult(
      phone: (data['phone'] ?? phone).toString(),
      hasCustomPin: data['hasCustomPin'] == true,
      accountCount: (data['accountCount'] as num?)?.toInt() ?? 1,
      rolesFound: (data['rolesFound'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  static Future<List<UserSession>> loginWithPin({
    required String apiBaseUrl,
    required String phone,
    required String pin,
  }) async {
    final url = Uri.parse('${_cleanBase(apiBaseUrl)}/api/auth/login-pin');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': phone.trim(), 'pin': pin.trim()}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'PIN login failed (HTTP ${res.statusCode}).')
              .toString());
    }

    final list = (data['accounts'] as List? ?? []);
    return list
        .map((item) => UserSession.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<void> savePinToDatabase({
    required String apiBaseUrl,
    required String phone,
    required String newPin,
    String? pinSetupToken,
    String? currentPin,
  }) async {
    final url = Uri.parse('${_cleanBase(apiBaseUrl)}/api/auth/set-pin');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'phone': phone.trim(),
            'newPin': newPin.trim(),
            if (pinSetupToken != null && pinSetupToken.isNotEmpty)
              'pinSetupToken': pinSetupToken,
            if (currentPin != null && currentPin.isNotEmpty)
              'currentPin': currentPin,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'Could not save PIN (HTTP ${res.statusCode}).')
              .toString());
    }
  }

  static Future<OtpSendResponse> sendOtp({
    required String apiBaseUrl,
    required String phone,
  }) async {
    final url = Uri.parse('${_cleanBase(apiBaseUrl)}/api/auth/send-otp');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': phone.trim()}),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'Could not send OTP (HTTP ${res.statusCode}).')
              .toString());
    }

    return OtpSendResponse(
      phone: (data['phone'] ?? phone).toString(),
      challengeToken: (data['challengeToken'] ?? '').toString(),
      accountCount: (data['accountCount'] as num?)?.toInt() ?? 1,
      rolesFound: (data['rolesFound'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
    );
  }

  static Future<OtpVerifyResult> verifyOtp({
    required String apiBaseUrl,
    required String phone,
    required String otp,
    required String challengeToken,
  }) async {
    final url = Uri.parse('${_cleanBase(apiBaseUrl)}/api/auth/verify-otp');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'phone': phone.trim(),
            'otp': otp.trim(),
            'challengeToken': challengeToken,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'OTP verification failed (HTTP ${res.statusCode}).')
              .toString());
    }

    final list = (data['accounts'] as List? ?? []);
    return OtpVerifyResult(
      accounts: list
          .map((item) => UserSession.fromJson(item as Map<String, dynamic>))
          .toList(),
      pinSetupToken: (data['pinSetupToken'] ?? '').toString(),
    );
  }
}
