import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'theme/onbirlik_theme.dart';
import 'lig_sayfalari.dart';
import 'reklam_servisi.dart';
import 'tutorial_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  unawaited(ReklamServisi.baslat());
  runApp(const OnBirlikApp());
}

class OnBirlikApp extends StatelessWidget {
  const OnBirlikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OnBirlik',
      debugShowCheckedModeBanner: false,
      theme: OnBirlikTheme.darkTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _pendingEmail;
  bool _showRegister = false;
  bool _forceVerification = false;

  /// null: henüz okunmadı.
  bool? _tutorialGoruldu;

  @override
  void initState() {
    super.initState();
    _tutorialDurumunuOku();
  }

  Future<void> _tutorialDurumunuOku() async {
    var goruldu = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      goruldu = prefs.getBool('tutorial_goruldu') ?? false;
    } catch (e) {
      debugPrint('Tanıtım durumu okunamadı: $e');
    }
    if (mounted) setState(() => _tutorialGoruldu = goruldu);
  }

  Future<void> _tutorialBitti() async {
    setState(() => _tutorialGoruldu = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_goruldu', true);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // userChanges, e-posta doğrulaması sonrası reload'u da bildirir.
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user != null) {
          _showRegister = false;
          if (user.emailVerified && !_forceVerification) {
            return switch (_tutorialGoruldu) {
              null => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
              false => TutorialEkrani(onBitti: _tutorialBitti),
              true => const AnaSayfa(),
            };
          }
          return EmailVerificationScreen(
            fallbackEmail: _pendingEmail ?? user.email,
            onVerified: () async {
              await user.reload();
              if (!mounted) return;
              setState(() {
                _forceVerification = false;
                _pendingEmail = null;
              });
            },
            onSignOutToLogin: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              setState(() {
                _forceVerification = false;
                _showRegister = false;
                _pendingEmail = null;
              });
            },
          );
        }

        if (_showRegister) {
          return RegisterScreen(
            onNavigateLogin: () => setState(() => _showRegister = false),
            onRegistered: (email) {
              setState(() {
                _pendingEmail = email;
                _forceVerification = true;
                _showRegister = false;
              });
            },
          );
        }

        return LoginScreen(
          onNavigateRegister: () => setState(() => _showRegister = true),
          onAuthenticated: () {
            setState(() {
              _forceVerification = false;
            });
          },
        );
      },
    );
  }
}