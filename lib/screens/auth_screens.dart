import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../lig_servisi.dart';
import '../theme/onbirlik_theme.dart';
import '../widgets/stadium_auth_shell.dart';
import 'yasal_ekranlar.dart';

bool get _hasFirebaseApp => Firebase.apps.isNotEmpty;

String _mapFirebaseAuthError(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'Geçersiz bir e-posta adresi girdin.';
    case 'user-not-found':
      return 'Bu e-posta adresiyle kayıtlı hesap bulunamadı.';
    case 'wrong-password':
    case 'invalid-credential':
      return 'E-posta veya şifre hatalı.';
    case 'email-already-in-use':
      return 'Bu e-posta adresi zaten kullanılıyor.';
    case 'weak-password':
      return 'Şifren en az 8 karakter olmalı ve daha güçlü seçilmeli.';
    case 'too-many-requests':
      return 'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar dene.';
    case 'network-request-failed':
      return 'İnternet bağlantını kontrol et.';
    default:
      return e.message ?? 'Bir kimlik doğrulama hatası oluştu.';
  }
}

class LoginScreen extends StatefulWidget {
  final VoidCallback onNavigateRegister;
  final VoidCallback onAuthenticated;

  const LoginScreen({
    super.key,
    required this.onNavigateRegister,
    required this.onAuthenticated,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFF991B1B) : const Color(0xFF065F46),
      ),
    );
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnack('Lütfen e-posta ve şifreni gir.');
      return;
    }

    if (!_hasFirebaseApp) {
      _showSnack(
        'Firebase henüz bağlı değil. Ön izleme için Kayıt Ol akışını deneyebilirsin.',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        try {
          await LigServisi.kullaniciProfiliHazirla(
            uid: user.uid,
            kullaniciAdi: user.displayName,
            email: user.email,
          );
        } catch (e) {
          debugPrint('Giriş sonrası profil hazırlanamadı: $e');
        }
      }
      if (!mounted) return;
      widget.onAuthenticated();
    } on FirebaseAuthException catch (e) {
      _showSnack('${_mapFirebaseAuthError(e)} (${e.code})');
    } catch (e) {
      _showSnack('Giriş hatası: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      _showSnack('Şifre sıfırlama linki için önce e-posta adresini yaz.');
      return;
    }

    if (!_hasFirebaseApp) {
      _showSnack('Firebase bağlı değil; şifre sıfırlama şu an gönderilemez.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showSnack(
        '$email adresine şifre sıfırlama bağlantısı gönderildi.',
        isError: false,
      );
    } on FirebaseAuthException catch (e) {
      _showSnack('${_mapFirebaseAuthError(e)} (${e.code})');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StadiumAuthShell(
      bottomFooter: const YasalAltYazi(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SAHAYA DÖN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: OnBirlikColors.emeraldPrimary,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tekrar hoş geldin.',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Takımın, ligin ve yeni hafta seni bekliyor.',
            style: TextStyle(
              fontSize: 13.5,
              color: OnBirlikColors.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          const _FieldLabel('E-POSTA'),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'ornek@eposta.com',
              prefixIcon: Icon(
                Icons.mail_outline,
                color: OnBirlikColors.textSecondary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('ŞİFRE'),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              hintText: 'En az 8 karakter',
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: OnBirlikColors.textSecondary,
                size: 20,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: OnBirlikColors.textSecondary,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _handleForgotPassword,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Şifremi Unuttum?',
                style: TextStyle(
                  color: OnBirlikColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _PrimaryEmeraldButton(
            label: 'Giriş Yap',
            isLoading: _isLoading,
            onPressed: _handleLogin,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Henüz hesabın yok mu? ',
                style: TextStyle(
                  color: OnBirlikColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              GestureDetector(
                onTap: widget.onNavigateRegister,
                child: const Text(
                  'Ücretsiz Kayıt Ol',
                  style: TextStyle(
                    color: OnBirlikColors.emeraldPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  final VoidCallback onNavigateLogin;
  final void Function(String email) onRegistered;

  const RegisterScreen({
    super.key,
    required this.onNavigateLogin,
    required this.onRegistered,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegistering = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFF991B1B) : const Color(0xFF065F46),
      ),
    );
  }

  Future<void> _handleRegister() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (username.length < 3) {
      _showSnack('Kullanıcı adı en az 3 karakter olmalı.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _showSnack('Geçerli bir e-posta adresi gir.');
      return;
    }
    if (password.length < 8) {
      _showSnack('Şifren en az 8 karakter olmalı.');
      return;
    }

    setState(() => _isRegistering = true);
    try {
      if (_hasFirebaseApp) {
        final credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final user = credential.user;
        if (user != null) {
          try {
            await user.updateDisplayName(username);
          } catch (e) {
            debugPrint('DisplayName güncellenemedi: $e');
          }

          try {
            await LigServisi.kullaniciProfiliHazirla(
              uid: user.uid,
              kullaniciAdi: username,
              email: email,
            );
          } catch (e) {
            debugPrint('Kayıt sonrası profil hazırlanamadı: $e');
          }

          try {
            await user.sendEmailVerification();
          } catch (e) {
            debugPrint('Doğrulama linki gönderilemedi: $e');
          }
        }
      } else {
        await Future.delayed(const Duration(milliseconds: 300));
      }

      if (!mounted) return;
      widget.onRegistered(email);
    } on FirebaseAuthException catch (e) {
      _showSnack('${_mapFirebaseAuthError(e)} (${e.code})');
    } catch (e) {
      _showSnack('Kayıt sırasında hata oluştu: $e');
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StadiumAuthShell(
      bottomFooter: const YasalAltYazi(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TAKIMINI KUR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: OnBirlikColors.emeraldPrimary,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Aramıza katıl.',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kendi ligini oluştur, arkadaşlarına meydan oku.',
            style: TextStyle(
              fontSize: 13.5,
              color: OnBirlikColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          const _FieldLabel('KULLANICI ADI'),
          TextField(
            controller: _usernameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Takım menajeri',
              prefixIcon: Icon(
                Icons.person_outline,
                color: OnBirlikColors.textSecondary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('E-POSTA'),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'ornek@eposta.com',
              prefixIcon: Icon(
                Icons.mail_outline,
                color: OnBirlikColors.textSecondary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('ŞİFRE'),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _handleRegister(),
            decoration: InputDecoration(
              hintText: 'En az 8 karakter',
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: OnBirlikColors.textSecondary,
                size: 20,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: OnBirlikColors.textSecondary,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _PrimaryEmeraldButton(
            label: 'Kayıt Ol',
            isLoading: _isRegistering,
            onPressed: _handleRegister,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Zaten bir hesabın var mı? ',
                style: TextStyle(
                  color: OnBirlikColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              GestureDetector(
                onTap: widget.onNavigateLogin,
                child: const Text(
                  'Giriş Yap',
                  style: TextStyle(
                    color: OnBirlikColors.emeraldPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EmailVerificationScreen extends StatefulWidget {
  final String? fallbackEmail;
  final VoidCallback onVerified;
  final Future<void> Function() onSignOutToLogin;

  const EmailVerificationScreen({
    super.key,
    this.fallbackEmail,
    required this.onVerified,
    required this.onSignOutToLogin,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  Timer? _resendTimer;
  Timer? _autoCheckTimer;
  int _secondsLeft = 45;
  bool _isChecking = false;
  bool _isResending = false;
  bool _didNavigate = false;

  String get _userEmail {
    final authEmail =
        _hasFirebaseApp ? FirebaseAuth.instance.currentUser?.email : null;
    if (authEmail != null && authEmail.isNotEmpty) return authEmail;
    if (widget.fallbackEmail != null && widget.fallbackEmail!.isNotEmpty) {
      return widget.fallbackEmail!;
    }
    return 'e-posta adresin';
  }

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
    if (_hasFirebaseApp) {
      _autoCheckTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _checkLinkApproval(silent: true),
      );
    }
  }

  void _completeVerification() {
    if (_didNavigate || !mounted) return;
    _didNavigate = true;
    _autoCheckTimer?.cancel();
    _resendTimer?.cancel();
    widget.onVerified();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = 45);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        if (mounted) setState(() => _secondsLeft = 0);
      } else {
        if (mounted) setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _checkLinkApproval({bool silent = false}) async {
    if (_didNavigate) return;

    if (!_hasFirebaseApp) {
      if (!silent && mounted) {
        _completeVerification();
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (!silent && mounted) setState(() => _isChecking = true);
    try {
      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;
      final isVerified = refreshedUser?.emailVerified ?? false;

      if (isVerified) {
        _completeVerification();
      } else if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bağlantı henüz onaylanmadı. Maildeki linke tıklayıp tekrar dene.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Doğrulama kontrol hatası: $e');
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Onay durumu kontrol edilirken bir hata oluştu.'),
          ),
        );
      }
    } finally {
      if (!silent && mounted && !_didNavigate) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resendLink() async {
    if (_secondsLeft > 0) return;

    setState(() => _isResending = true);
    try {
      if (_hasFirebaseApp && FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.currentUser!.sendEmailVerification();
      }
      _startResendCountdown();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_userEmail adresine yeni doğrulama linki gönderildi.'),
          backgroundColor: const Color(0xFF065F46),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_mapFirebaseAuthError(e)} (${e.code})'),
          backgroundColor: const Color(0xFF991B1B),
        ),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _autoCheckTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StadiumAuthShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BAĞLANTI ONAYI BEKLENİYOR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: OnBirlikColors.emeraldPrimary,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Linki onayla.',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_userEmail adresine onay bağlantısı gönderdik. Bağlantıyı onayladığında hesabın aktifleşecek.',
            style: const TextStyle(
              fontSize: 13.5,
              color: OnBirlikColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1714),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: OnBirlikColors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: OnBirlikColors.emeraldPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.link_rounded,
                    color: OnBirlikColors.emeraldPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Bağlantının onaylanıp onaylanmadığı kontrol ediliyor. Gelen kutusu veya Spam klasörüne bakabilirsin.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: OnBirlikColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              TextButton(
                onPressed: widget.onSignOutToLogin,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Farklı hesapla giriş yap',
                  style: TextStyle(
                    color: OnBirlikColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ),
              TextButton(
                onPressed:
                    (_secondsLeft == 0 && !_isResending) ? _resendLink : null,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _secondsLeft > 0
                      ? 'Tekrar Gönder (00:${_secondsLeft.toString().padLeft(2, '0')})'
                      : 'Linki Tekrar Gönder',
                  style: TextStyle(
                    color: _secondsLeft > 0
                        ? OnBirlikColors.textSecondary
                        : OnBirlikColors.emeraldPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _PrimaryEmeraldButton(
            label: 'Onaylandı mı Kontrol Et',
            isLoading: _isChecking,
            onPressed: () => _checkLinkApproval(silent: false),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: OnBirlikColors.textSecondary,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _PrimaryEmeraldButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PrimaryEmeraldButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: OnBirlikColors.emeraldPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
      ),
    );
  }
}