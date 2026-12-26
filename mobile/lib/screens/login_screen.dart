import 'dart:async';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../models/erp_models.dart';
import '../services/app_settings.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onLoginComplete;

  const LoginScreen({
    super.key,
    required this.settings,
    required this.onLoginComplete,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _existingPinCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  final LocalAuthentication _localAuth = LocalAuthentication();

  // 0 = Phone, 1 = OTP Verify, 2 = Profile Picker, 3 = Create DB PIN & Optional Bio, 4 = Enter Saved DB PIN
  int _step = 0;
  bool _busy = false;
  String? _error;
  String _verifiedPhone = '';
  String _challengeToken = '';
  String _pinSetupToken = '';
  String _verifiedExistingPin = '';
  bool _fromPinLogin = false;
  List<UserSession> _matchedAccounts = [];
  UserSession? _chosenAccount;
  bool _enableBiometric = false;
  bool _biometricAvailable = false;
  int _resendCooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkBiometricHardware();
  }

  Future<void> _checkBiometricHardware() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (mounted) {
        setState(() {
          _biometricAvailable = supported && canCheck;
          _enableBiometric = false; // Optional by default
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _existingPinCtrl.dispose();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendCooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        t.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _continueWithPhone() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      setState(() => _error = 'Please enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final check = await AuthService.checkPhone(
        apiBaseUrl: widget.settings.otaApiBase,
        phone: phone,
      );
      if (!mounted) return;
      _verifiedPhone = check.phone;
      if (check.hasCustomPin) {
        // Returning user: PIN already saved in DB -> zero SMS needed!
        setState(() {
          _step = 4;
          _busy = false;
        });
      } else {
        // First-time user: send SMS OTP
        await _sendOtpForVerifiedPhone();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _busy = false;
      });
    }
  }

  Future<void> _sendOtpForVerifiedPhone() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await AuthService.sendOtp(
        apiBaseUrl: widget.settings.otaApiBase,
        phone: _verifiedPhone.isNotEmpty ? _verifiedPhone : _phoneCtrl.text.trim(),
      );
      if (!mounted) return;
      _startCooldown();
      setState(() {
        _verifiedPhone = res.phone;
        _challengeToken = res.challengeToken;
        _fromPinLogin = false;
        _step = 1;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _busy = false;
      });
    }
  }

  Future<void> _loginWithSavedPin() async {
    final pin = _existingPinCtrl.text.trim();
    if (pin.length != 4) {
      setState(() => _error = 'Please enter your 4-digit PIN.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final accounts = await AuthService.loginWithPin(
        apiBaseUrl: widget.settings.otaApiBase,
        phone: _verifiedPhone,
        pin: pin,
      );
      if (!mounted) return;
      _verifiedExistingPin = pin;
      _fromPinLogin = true;
      if (accounts.length == 1) {
        await widget.settings.completeFirstTimeLogin(
          session: accounts.first,
          pin: pin,
          enableBiometric: widget.settings.biometricEnabled,
        );
        if (mounted) widget.onLoginComplete();
      } else {
        setState(() {
          _matchedAccounts = accounts;
          _step = 2;
          _busy = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _busy = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'Please enter the 6-digit SMS code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await AuthService.verifyOtp(
        apiBaseUrl: widget.settings.otaApiBase,
        phone: _verifiedPhone,
        otp: otp,
        challengeToken: _challengeToken,
      );
      if (!mounted) return;
      _pinSetupToken = result.pinSetupToken;
      _fromPinLogin = false;
      if (result.accounts.length == 1) {
        setState(() {
          _matchedAccounts = result.accounts;
          _chosenAccount = result.accounts.first;
          _step = 3;
          _busy = false;
        });
      } else {
        setState(() {
          _matchedAccounts = result.accounts;
          _step = 2;
          _busy = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _busy = false;
      });
    }
  }

  Future<void> _finishFirstTimeSetup() async {
    final pin = _pinCtrl.text.trim();
    final confirm = _confirmPinCtrl.text.trim();
    if (pin.length != 4) {
      setState(() => _error = 'Please create a 4-digit PIN (compulsory).');
      return;
    }
    if (pin == '1234') {
      setState(
          () => _error = 'Please choose a personal 4-digit PIN other than 1234.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'PINs do not match. Please re-enter.');
      return;
    }
    if (_chosenAccount == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Save PIN permanently to Supabase Database so Logout never requires SMS again!
      await AuthService.savePinToDatabase(
        apiBaseUrl: widget.settings.otaApiBase,
        phone: _verifiedPhone,
        newPin: pin,
        pinSetupToken: _pinSetupToken,
      );
      await widget.settings.completeFirstTimeLogin(
        session: _chosenAccount!,
        pin: pin,
        enableBiometric: _biometricAvailable && _enableBiometric,
      );
      if (!mounted) return;
      widget.onLoginComplete();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _busy = false;
      });
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'ADMIN':
        return const Color(0xFFDC2626);
      case 'STAFF':
        return const Color(0xFF7C3AED);
      case 'TRAINER':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF059669);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            cs.primary,
                            cs.primary.withValues(alpha: 0.78)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.school_rounded,
                          color: Colors.amberAccent, size: 38),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Global Era ERP',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Admin • Staff • Trainer • Student Portal',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),

                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: cs.onErrorContainer,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),

                  // STEP 0: PHONE INPUT
                  if (_step == 0)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Sign In with Mobile Number',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Returning users sign in instantly with their saved 4-digit PIN (no SMS). New users verify once via SMS OTP.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              decoration: const InputDecoration(
                                labelText: 'Mobile Number',
                                prefixText: '+977 ',
                                prefixIcon: Icon(Icons.phone_android_rounded),
                                counterText: '',
                              ),
                              onSubmitted: (_) => _continueWithPhone(),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _busy ? null : _continueWithPhone,
                              icon: _busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.arrow_forward_rounded),
                              label: Text(_busy ? 'Checking...' : 'Continue'),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // STEP 4: RETURNING USER — ENTER SAVED DB PIN (ZERO SMS!)
                  if (_step == 4)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Enter Your 4-Digit PIN',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Welcome back (+977 $_verifiedPhone). Enter your saved PIN to sign in instantly.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _existingPinCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 4,
                              obscureText: true,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                letterSpacing: 12,
                                fontWeight: FontWeight.w800,
                              ),
                              decoration: const InputDecoration(
                                labelText: '4-Digit PIN',
                                counterText: '',
                              ),
                              onSubmitted: (_) => _loginWithSavedPin(),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _busy ? null : _loginWithSavedPin,
                              icon: const Icon(Icons.lock_open_rounded),
                              label: Text(_busy ? 'Signing In...' : 'Sign In'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => setState(() {
                                            _step = 0;
                                            _error = null;
                                          }),
                                  child: const Text('Change Number'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : _sendOtpForVerifiedPhone,
                                  child: const Text('Forgot PIN (SMS OTP)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  // STEP 1: OTP VERIFY (First time or Forgot PIN)
                  if (_step == 1)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Verify SMS Code',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Enter the 6-digit code sent to +977 $_verifiedPhone',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                letterSpacing: 10,
                                fontWeight: FontWeight.w800,
                              ),
                              decoration: const InputDecoration(
                                labelText: '6-Digit OTP',
                                counterText: '',
                              ),
                              onSubmitted: (_) => _verifyOtp(),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _busy ? null : _verifyOtp,
                              icon: const Icon(Icons.verified_user_rounded),
                              label: Text(
                                  _busy ? 'Verifying...' : 'Verify & Continue'),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => setState(() {
                                            _step = 0;
                                            _error = null;
                                          }),
                                  child: const Text('Change Number'),
                                ),
                                TextButton(
                                  onPressed: (_busy || _resendCooldown > 0)
                                      ? null
                                      : _sendOtpForVerifiedPhone,
                                  child: Text(_resendCooldown > 0
                                      ? 'Resend (${_resendCooldown}s)'
                                      : 'Resend OTP'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  // STEP 2: PROFILE PICKER
                  if (_step == 2)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Select Your Profile',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 12),
                            ..._matchedAccounts.map((acc) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _roleColor(acc.role)
                                          .withValues(alpha: 0.15),
                                      child: Icon(Icons.person_rounded,
                                          color: _roleColor(acc.role)),
                                    ),
                                    title: Text(acc.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    subtitle: Text(acc.title),
                                    trailing: Chip(label: Text(acc.role)),
                                    onTap: () async {
                                      if (_fromPinLogin) {
                                        await widget.settings
                                            .completeFirstTimeLogin(
                                          session: acc,
                                          pin: _verifiedExistingPin,
                                          enableBiometric:
                                              widget.settings.biometricEnabled,
                                        );
                                        if (mounted) widget.onLoginComplete();
                                      } else {
                                        setState(() {
                                          _chosenAccount = acc;
                                          _step = 3;
                                        });
                                      }
                                    },
                                  ),
                                )),
                          ],
                        ),
                      ),
                    ),

                  // STEP 3: SET COMPULSORY 4-DIGIT PIN (SAVED TO DB) + OPTIONAL BIOMETRIC
                  if (_step == 3 && _chosenAccount != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      _roleColor(_chosenAccount!.role)
                                          .withValues(alpha: 0.15),
                                  child: Icon(Icons.verified_rounded,
                                      color: _roleColor(_chosenAccount!.role)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(_chosenAccount!.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15)),
                                      Text(
                                        '${_chosenAccount!.role} • ${_chosenAccount!.phone}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            const Text(
                              'Set Your Permanent 4-Digit PIN (Required)',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your PIN is saved securely in the cloud database. Even if you log out, sign back in with this PIN — no SMS needed.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _pinCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 4,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Create 4-Digit PIN *',
                                counterText: '',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _confirmPinCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 4,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Confirm 4-Digit PIN *',
                                counterText: '',
                              ),
                              onSubmitted: (_) => _finishFirstTimeSetup(),
                            ),
                            if (_biometricAvailable) ...[
                              const SizedBox(height: 8),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                    'Enable Fingerprint Unlock (Optional)'),
                                value: _enableBiometric,
                                onChanged: (v) =>
                                    setState(() => _enableBiometric = v),
                              ),
                            ],
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: _busy ? null : _finishFirstTimeSetup,
                              icon: const Icon(Icons.lock_open_rounded),
                              label: Text(_busy
                                  ? 'Saving PIN to Cloud...'
                                  : 'Save PIN & Open App'),
                            ),
                          ],
                        ),
                      ),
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
