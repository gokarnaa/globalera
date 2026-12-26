import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../services/app_settings.dart';
import '../services/auth_service.dart';
import '../services/ota_service.dart';
import '../widgets/ota_update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _otaCtrl;
  late final TextEditingController _pinCtrl;
  String _versionLabel = '1.0.0 (+1)';
  bool _checkingUpdate = false;
  bool _testingConn = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.settings.supabaseUrl);
    _keyCtrl = TextEditingController(text: widget.settings.supabaseAnonKey);
    _otaCtrl = TextEditingController(text: widget.settings.otaApiBase);
    _pinCtrl = TextEditingController(text: widget.settings.privacyPin);
    _loadPkgInfo();
  }

  Future<void> _loadPkgInfo() async {
    final pkg = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _versionLabel = 'v${pkg.version} (Build ${pkg.buildNumber})');
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    _otaCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkUpdates() async {
    setState(() => _checkingUpdate = true);
    try {
      final res = await OtaService.checkForUpdate(
        customApiBase: widget.settings.otaApiBase,
      );
      if (!mounted) return;
      if (res.updateAvailable) {
        await showOtaUpdateDialog(context, res);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'You are on the latest version (v${res.currentVersion}+${res.currentBuild}).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Update check failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _saveServer() async {
    await widget.settings.updateServerConfig(
      supabaseUrl: _urlCtrl.text,
      supabaseAnonKey: _keyCtrl.text,
      otaApiBase: _otaCtrl.text,
    );
    setState(() => _testingConn = true);
    try {
      final ok = await widget.settings.api.ping();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? 'Saved & Connected to Live Supabase Cloud!'
                : 'Saved, but server did not respond 200 OK.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Connection error: $e')));
      }
    } finally {
      if (mounted) setState(() => _testingConn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.settings.session != null) ...[
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(
                    widget.settings.session!.name.isNotEmpty
                        ? widget.settings.session!.name[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text(widget.settings.session!.name,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    '${widget.settings.session!.role} • ${widget.settings.session!.phone}'),
                trailing: OutlinedButton.icon(
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Logout'),
                  onPressed: () async {
                    await widget.settings.logout();
                    if (context.mounted && Navigator.of(context).canPop()) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // 1. Themes
          Text('App Theme (4 Material 3 Themes)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppThemePreset.values.map((preset) {
              final selected = widget.settings.themePreset == preset;
              return ChoiceChip(
                selected: selected,
                avatar: CircleAvatar(backgroundColor: preset.seedColor),
                label: Text(preset.label),
                onSelected: (_) => widget.settings.setThemePreset(preset),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),

          // 2. Security (Compulsory 4-Digit DB PIN + Optional Biometric)
          Text('App Lock & Biometrics',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.pin_rounded, color: Color(0xFF059669)),
                    title: Text('4-Digit PIN Lock (Compulsory)',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        'Saved in Cloud Database — works across logins without SMS'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fingerprint / Biometric (Optional)'),
                    subtitle: const Text(
                        'Allow quick fingerprint unlock alongside PIN'),
                    value: widget.settings.biometricEnabled,
                    onChanged: (v) => widget.settings.updateSecurity(
                      biometricEnabled: v,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _pinCtrl,
                          maxLength: 4,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'New 4-Digit PIN',
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () async {
                          final newPin = _pinCtrl.text.trim();
                          if (newPin.length != 4 || newPin == '1234') {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Enter a 4-digit PIN other than 1234.')),
                            );
                            return;
                          }
                          final session = widget.settings.session;
                          try {
                            if (session != null) {
                              await AuthService.savePinToDatabase(
                                apiBaseUrl: widget.settings.otaApiBase,
                                phone: session.phone,
                                newPin: newPin,
                                currentPin: widget.settings.privacyPin,
                              );
                            }
                            await widget.settings.updateSecurity(
                              biometricEnabled:
                                  widget.settings.biometricEnabled,
                              privacyPin: newPin,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'PIN updated in Cloud Database!')),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Update failed: $e')),
                              );
                            }
                          }
                        },
                        child: const Text('Update PIN'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // 3. Server Config
          Text('Backend & Cloud Sync URL',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(labelText: 'Supabase URL'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _keyCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Supabase Anon Key'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _otaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'OTA API Base URL (Optional Vercel Domain)',
                      hintText: 'Leave blank to use GitHub Releases directly',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _testingConn ? null : _saveServer,
                    icon: const Icon(Icons.cloud_done_rounded),
                    label: Text(_testingConn
                        ? 'Testing Connection...'
                        : 'Save & Test Cloud Connection'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // 4. OTA Updates
          Text('Software Updates (In-Place OTA)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.system_update_rounded),
              title: const Text('Check for Update'),
              subtitle: Text('Installed: $_versionLabel'),
              trailing: _checkingUpdate
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : FilledButton(
                      onPressed: _checkUpdates,
                      child: const Text('Check'),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
