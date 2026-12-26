import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:onbirlik/pages/ana_sayfa.dart';
import 'firebase_options.dart';
import 'lig_servisi.dart';
import 'reklam_servisi.dart';
import 'screens/auth_screens.dart';
import 'theme/onbirlik_theme.dart';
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
  String? _hazirlananUid;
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

  Future<void> _profilSenkronizeEt(User user) async {
    if (_hazirlananUid == user.uid) return;
    _hazirlananUid = user.uid;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final kayitliDizilis =
          (userDoc.data()?['seciliDizilis'] ?? '4-4-2').toString();

      await LigServisi.kullaniciProfiliHazirla(
        uid: user.uid,
        kullaniciAdi: user.displayName,
        email: user.email,
        seciliDizilis: kayitliDizilis,
      );
    } catch (e) {
      debugPrint('Kullanıcı profili senkronize edilemedi: $e');
    }
  }

  Future<void> _tutorialBitti() async {
    setState(() => _tutorialGoruldu = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tutorial_goruldu', true);
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({'tutorialGoruldu': true}, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Tanıtım durumu kaydedilemedi: $e');
    }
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
            unawaited(_profilSenkronizeEt(user));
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
                _hazirlananUid = null;
              });
            },
            onSignOutToLogin: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              setState(() {
                _forceVerification = false;
                _showRegister = false;
                _pendingEmail = null;
                _hazirlananUid = null;
              });
            },
          );
        }

        _hazirlananUid = null;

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
              _hazirlananUid = null;
            });
          },
        );
      },
    );
  }
}