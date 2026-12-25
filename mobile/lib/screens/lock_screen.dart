import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../services/app_settings.dart';

class LockScreen extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onUnlocked;
  final VoidCallback onForgotPin;

  const LockScreen({
    super.key,
    required this.settings,
    required this.onUnlocked,
    required this.onForgotPin,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final LocalAuthentication _auth = LocalAuthentication();
  final TextEditingController _pinCtrl = TextEditingController();
  String? _error;
  bool _checkingBio = false;

  @override
  void initState() {
    super.initState();
    if (widget.settings.biometricEnabled) {
      _tryBiometric();
    }
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    if (_checkingBio) return;
    setState(() => _checkingBio = true);
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (supported && canCheck) {
        final ok = await _auth.authenticate(
          localizedReason: 'Unlock Global Era ERP with Fingerprint / Biometrics',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: false,
          ),
        );
        if (ok && mounted) {
          widget.onUnlocked();
          return;
        }
      }
    } catch (_) {
      // Fallback to 4-digit PIN
    } finally {
      if (mounted) setState(() => _checkingBio = false);
    }
  }

  void _verifyPin() {
    if (_pinCtrl.text.trim() == widget.settings.privacyPin) {
      widget.onUnlocked();
    } else {
      setState(() => _error = 'Incorrect 4-digit PIN. Please try again.');
      _pinCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = widget.settings.session;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: cs.primaryContainer,
                    child: Icon(Icons.lock_rounded, size: 36, color: cs.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.name ?? 'Global Era ERP',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  if (user != null)
                    Chip(
                      label: Text('${user.role} • ${user.phone}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Unlock with Fingerprint or your 4-digit PIN',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    obscureText: true,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24,
                        letterSpacing: 12,
                        fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      labelText: '4-Digit PIN',
                      errorText: _error,
                      counterText: '',
                    ),
                    onSubmitted: (_) => _verifyPin(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _verifyPin,
                      child: const Text('Unlock with PIN'),
                    ),
                  ),
                  if (widget.settings.biometricEnabled) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _checkingBio ? null : _tryBiometric,
                      icon: const Icon(Icons.fingerprint_rounded),
                      label: const Text('Use Fingerprint / Biometric'),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: widget.onForgotPin,
                    child: const Text('Forgot PIN / Switch Account (SMS OTP)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
