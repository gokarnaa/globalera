import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/ota_service.dart';

Future<void> showOtaUpdateDialog(
  BuildContext context,
  OtaCheckResult check,
) async {
  final remote = check.remote;
  if (remote == null) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !remote.mandatory,
    builder: (ctx) => _OtaDialogBody(check: check),
  );
}

class _OtaDialogBody extends StatefulWidget {
  final OtaCheckResult check;
  const _OtaDialogBody({required this.check});

  @override
  State<_OtaDialogBody> createState() => _OtaDialogBodyState();
}

class _OtaDialogBodyState extends State<_OtaDialogBody> {
  bool _downloading = false;
  double _progress = 0;
  String? _downloadedPath;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });
    try {
      final path = await OtaService.downloadApk(
        apkUrl: widget.check.remote!.apkUrl,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadedPath = path;
        _downloading = false;
      });
      await OtaService.openDownloadedApk(path);
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _installAgain() async {
    if (_downloadedPath == null) return;
    setState(() => _error = null);
    try {
      await OtaService.openDownloadedApk(_downloadedPath!);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _openInBrowser() async {
    final url = Uri.parse(widget.check.remote!.apkUrl);
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final remote = widget.check.remote!;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update_rounded,
              color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          const Expanded(child: Text('App Update Available')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'v${widget.check.currentVersion} (+${widget.check.currentBuild})  →  v${remote.version} (+${remote.versionCode})',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            remote.releaseNotes.isEmpty
                ? 'Bug fixes and performance improvements.'
                : remote.releaseNotes,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (_downloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text(
              'Downloading APK... ${(_progress * 100).toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (!_downloading && _downloadedPath != null) ...[
            const SizedBox(height: 12),
            Text(
              'APK downloaded! Tap "Install Now" if the installer did not open automatically (allow "Install unknown apps" for Global Era ERP).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.error, fontSize: 12),
            ),
          ],
        ],
      ),
      actions: [
        if (!remote.mandatory && !_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        if (!_downloading && (_error != null || _downloadedPath != null))
          TextButton(
            onPressed: _openInBrowser,
            child: const Text('Browser'),
          ),
        FilledButton.icon(
          onPressed: _downloading
              ? null
              : (_downloadedPath != null ? _installAgain : _startUpdate),
          icon: Icon(_downloadedPath != null
              ? Icons.install_mobile_rounded
              : Icons.download_rounded),
          label: Text(_downloading
              ? 'Downloading...'
              : (_downloadedPath != null ? 'Install Now' : 'Update Now')),
        ),
      ],
    );
  }
}
