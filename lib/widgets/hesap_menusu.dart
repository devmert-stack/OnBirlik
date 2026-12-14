import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../lig_servisi.dart';
import '../screens/yasal_ekranlar.dart';
import '../theme/onbirlik_theme.dart';
import '../tutorial_ekrani.dart';

/// Ana sayfadaki baş harf rozetine basınca açılan menü.
void hesapMenusuAc(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: OnBirlikColors.inputFill,
    builder: (sheet) {
      Widget oge(IconData ikon, String metin, VoidCallback onTap,
              {Color? renk}) =>
          ListTile(
            leading: Icon(ikon, color: renk),
            title: Text(metin, style: TextStyle(color: renk)),
            onTap: () {
              Navigator.pop(sheet);
              onTap();
            },
          );

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              oge(Icons.school_outlined, 'Nasıl Oynanır?', () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (tutorial) => TutorialEkrani(
                    onBitti: () => Navigator.of(tutorial).pop(),
                  ),
                ));
              }),
              oge(Icons.description_outlined, 'Kullanım Koşulları',
                  () => YasalMetinEkrani.ac(context, gizlilik: false)),
              oge(Icons.privacy_tip_outlined, 'Gizlilik Politikası',
                  () => YasalMetinEkrani.ac(context, gizlilik: true)),
              oge(Icons.logout, 'Çıkış Yap',
                  () => FirebaseAuth.instance.signOut()),
              oge(
                Icons.delete_forever_outlined,
                'Hesabımı Sil',
                () => showDialog<void>(
                  context: context,
                  builder: (_) => const _HesapSilDialog(),
                ),
                renk: const Color(0xFFF87171),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _HesapSilDialog extends StatefulWidget {
  const _HesapSilDialog();

  @override
  State<_HesapSilDialog> createState() => _HesapSilDialogState();
}

class _HesapSilDialogState extends State<_HesapSilDialog> {
  final _sifre = TextEditingController();
  bool _siliniyor = false;
  String? _hata;

  @override
  void dispose() {
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _sil() async {
    final navigator = Navigator.of(context);
    setState(() {
      _siliniyor = true;
      _hata = null;
    });
    try {
      await LigServisi.hesabiSil(_sifre.text);
      if (navigator.mounted) navigator.popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _siliniyor = false;
        _hata = e.code == 'wrong-password' || e.code == 'invalid-credential'
            ? 'Şifre hatalı.'
            : 'Hesap silinemedi (${e.code}).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _siliniyor = false;
        _hata = 'Hesap silinemedi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: OnBirlikColors.inputFill,
      title: const Text('Hesabını sil'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Liglerden ayrılacaksın ve hesabın kalıcı olarak silinecek. Onaylamak için şifreni yaz.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sifre,
            obscureText: true,
            decoration: InputDecoration(labelText: 'Şifre', errorText: _hata),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _siliniyor ? null : () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),
          onPressed: _siliniyor ? null : _sil,
          child: Text(_siliniyor ? 'Siliniyor...' : 'Kalıcı Olarak Sil'),
        ),
      ],
    );
  }
}
