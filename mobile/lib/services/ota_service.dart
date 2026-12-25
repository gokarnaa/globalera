import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../models/erp_models.dart';

class OtaCheckResult {
  final String currentVersion;
  final int currentBuild;
  final AppReleaseInfo? remote;
  final bool updateAvailable;

  const OtaCheckResult({
    required this.currentVersion,
    required this.currentBuild,
    this.remote,
    required this.updateAvailable,
  });
}

class OtaService {
  static const String defaultGitHubRepo = 'gokarnaa/globalera';

  static Future<OtaCheckResult> checkForUpdate({String? customApiBase}) async {
    final pkg = await PackageInfo.fromPlatform();
    final currentBuild = int.tryParse(pkg.buildNumber) ?? 1;
    AppReleaseInfo? remote;

    if (customApiBase != null && customApiBase.trim().isNotEmpty) {
      try {
        final clean = customApiBase.trim().replaceAll(RegExp(r'/+$'), '');
        final res = await http
            .get(Uri.parse('$clean/api/app/version'))
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          remote = AppReleaseInfo.fromJson(
              jsonDecode(res.body) as Map<String, dynamic>);
        }
      } catch (_) {}
    }

    if (remote == null) {
      try {
        final res = await http.get(
          Uri.parse(
              'https://api.github.com/repos/$defaultGitHubRepo/releases/latest'),
          headers: {'Accept': 'application/vnd.github+json'},
        ).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final tag = (data['tag_name'] ?? 'v1.0.0+1').toString();
          final parsed = _parseVersionTag(tag);
          final assets = (data['assets'] as List? ?? []);
          String apkUrl = '';
          for (final a in assets) {
            final name = (a['name'] ?? '').toString().toLowerCase();
            if (name.endsWith('.apk')) {
              apkUrl = (a['browser_download_url'] ?? '').toString();
              break;
            }
          }
          if (apkUrl.isNotEmpty) {
            remote = AppReleaseInfo(
              version: parsed.$1,
              versionCode: parsed.$2,
              apkUrl: apkUrl,
              releaseNotes:
                  (data['body'] ?? 'New performance improvements & fixes.')
                      .toString(),
            );
          }
        }
      } catch (_) {}
    }

    final available = remote != null &&
        remote.versionCode > currentBuild &&
        remote.apkUrl.isNotEmpty;

    return OtaCheckResult(
      currentVersion: pkg.version,
      currentBuild: currentBuild,
      remote: remote,
      updateAvailable: available,
    );
  }

  static (String, int) _parseVersionTag(String tag) {
    final clean = tag.replaceFirst(RegExp(r'^(v|android-v)'), '');
    if (clean.contains('+')) {
      final parts = clean.split('+');
      return (parts[0], int.tryParse(parts[1]) ?? 1);
    }
    return (clean, 1);
  }

  static Future<String> downloadApk({
    required String apkUrl,
    required void Function(double progress) onProgress,
  }) async {
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(apkUrl));
      final res = await client.send(req);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('APK download failed (HTTP ${res.statusCode})');
      }
      final total = res.contentLength ?? 0;
      final dir =
          (await getExternalStorageDirectory()) ?? await getTemporaryDirectory();
      final apkFile = File('${dir.path}/global_era_erp_update.apk');
      if (await apkFile.exists()) {
        await apkFile.delete();
      }
      final sink = apkFile.openWrite();
      int received = 0;

      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      onProgress(1.0);
      return apkFile.path;
    } finally {
      client.close();
    }
  }

  static Future<void> openDownloadedApk(String apkPath) async {
    final result = await OpenFilex.open(
      apkPath,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      throw Exception(result.message.isEmpty
          ? 'Could not launch Android installer. Please allow "Install unknown apps" for Global Era ERP.'
          : result.message);
    }
  }
}
