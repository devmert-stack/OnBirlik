import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'theme/onbirlik_theme.dart';
import 'lig_sayfalari.dart'; // AnaSayfa buradaysa; farklıysa dosya adını değiştir

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const OnBirlikApp());
}

class OnBirlikApp extends StatelessWidget {
  const OnBirlikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OnBirlik',
      debugShowCheckedModeBanner: false,
      theme: OnBirlikTheme.darkTheme, // Tema sınıfı/alanı farklıysa kontrol ederiz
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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user != null) {
          if (user.emailVerified && !_forceVerification) {
            return const AnaSayfa();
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