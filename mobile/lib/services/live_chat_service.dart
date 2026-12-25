import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/erp_models.dart';
import 'app_settings.dart';

class LiveChatService {
  static String _cleanBase(String base) {
    final t = base.trim();
    if (t.isEmpty) return 'https://globalera.com.np';
    return t.replaceAll(RegExp(r'/+$'), '');
  }

  static Future<(String, Map<String, dynamic>)> fetchGlobalReplyMode(
      AppSettings settings) async {
    final logs = await settings.api.fetchCommunicationLogs(limit: 80);
    for (final l in logs) {
      if (l.channel == 'WA_Config_Sync') {
        try {
          final cfg = jsonDecode(l.message) as Map<String, dynamic>;
          final mode = (cfg['replyMode'] ?? '').toString().toLowerCase();
          if (mode == 'ai' || mode == 'bot' || mode == 'manual') {
            return (mode, cfg);
          }
          if (cfg['aiCounselorEnabled'] == true) return ('ai', cfg);
          if (cfg['autoBotEnabled'] == false) return ('manual', cfg);
          return ('bot', cfg);
        } catch (_) {}
      }
    }
    return ('ai', <String, dynamic>{});
  }

  static Future<void> saveGlobalReplyMode({
    required AppSettings settings,
    required String nextMode,
  }) async {
    final (_, existing) = await fetchGlobalReplyMode(settings);
    final updated = <String, dynamic>{
      ...existing,
      'replyMode': nextMode,
      'autoBotEnabled': nextMode != 'manual',
      'aiCounselorEnabled': nextMode == 'ai',
      'updatedFrom': 'flutter_mobile_app',
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await settings.api.insertCommunicationLog(
      CommunicationLogModel(
        id: 'WACFG-${DateTime.now().millisecondsSinceEpoch}',
        channel: 'WA_Config_Sync',
        recipientName: settings.session?.name ?? 'Admin',
        recipientPhone: 'SYSTEM',
        message: jsonEncode(updated),
        status: 'synced',
        sentAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  static Future<void> sendFacebookReply({
    required AppSettings settings,
    required String targetId,
    required String targetName,
    required String text,
    required bool isComment,
  }) async {
    final url =
        Uri.parse('${_cleanBase(settings.otaApiBase)}/api/facebook-send');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'targetId': targetId,
            'targetName': targetName,
            'channel': isComment ? 'fb_comment' : 'messenger',
            'text': text.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'Facebook reply failed (${res.statusCode})')
              .toString());
    }
  }

  static Future<String> triggerFacebookCatchUp(AppSettings settings) async {
    final url =
        Uri.parse('${_cleanBase(settings.otaApiBase)}/api/facebook-sync');
    final res = await http
        .post(url, headers: {'Content-Type': 'application/json'}, body: '{}')
        .timeout(const Duration(seconds: 25));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return 'Facebook Messenger & Comments synced!';
    }
    throw Exception('FB Catch-Up returned HTTP ${res.statusCode}');
  }

  static Future<void> sendAakashSms({
    required AppSettings settings,
    required String to,
    required String text,
    String recipientName = 'Recipient',
  }) async {
    final url =
        Uri.parse('${_cleanBase(settings.otaApiBase)}/api/aakash-sms');
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'action': 'send',
            'to': to,
            'text': text.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300 || data['ok'] != true) {
      throw Exception(
          (data['error'] ?? 'SMS failed (${res.statusCode})').toString());
    }
    await settings.api.insertCommunicationLog(
      CommunicationLogModel(
        id: 'SMS-${DateTime.now().millisecondsSinceEpoch}',
        channel: 'SMS',
        recipientName: recipientName,
        recipientPhone: to,
        message: text.trim(),
        status: 'sent',
        sentAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  static Future<void> sendWhatsAppReply({
    required AppSettings settings,
    required String phone,
    required String recipientName,
    required String text,
  }) async {
    // Load WhatsApp Cloud API token & phoneNumberId from WA_Config_Sync
    final logs = await settings.api.fetchCommunicationLogs(limit: 60);
    String accessToken = '';
    String phoneNumberId = '';
    for (final l in logs) {
      if (l.channel == 'WA_Config_Sync') {
        try {
          final parsed = jsonDecode(l.message) as Map<String, dynamic>;
          accessToken = (parsed['accessToken'] ?? '').toString().trim();
          phoneNumberId = (parsed['phoneNumberId'] ?? '').toString().trim();
          if (accessToken.isNotEmpty && phoneNumberId.isNotEmpty) break;
        } catch (_) {}
      }
    }

    var clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length == 10 && clean.startsWith('9')) {
      clean = '977$clean';
    }

    if (accessToken.isNotEmpty && phoneNumberId.isNotEmpty) {
      final res = await http
          .post(
            Uri.parse(
                'https://graph.facebook.com/v19.0/$phoneNumberId/messages'),
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'messaging_product': 'whatsapp',
              'to': clean,
              'type': 'text',
              'text': {'body': text.trim()},
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final body = jsonDecode(res.body);
        throw Exception(body['error']?['message'] ??
            'WhatsApp API error (${res.statusCode})');
      }
    }

    await settings.api.insertCommunicationLog(
      CommunicationLogModel(
        id: 'WA-${DateTime.now().millisecondsSinceEpoch}',
        channel: 'WhatsApp_Outbound',
        recipientName: recipientName,
        recipientPhone: clean,
        message: text.trim(),
        status: 'sent',
        sentAt: DateTime.now().toIso8601String(),
      ),
    );
  }
}
