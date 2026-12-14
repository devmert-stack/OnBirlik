import 'package:flutter/material.dart';

import '../ekonomi.dart';
import '../lig_servisi.dart';
import '../reklam_servisi.dart';
import '../theme/onbirlik_theme.dart';

/// "Reklam izle, Birlik kazan" butonu.
class ReklamButonu extends StatefulWidget {
  final String ligId;

  const ReklamButonu({super.key, required this.ligId});

  @override
  State<ReklamButonu> createState() => _ReklamButonuState();
}

class _ReklamButonuState extends State<ReklamButonu> {
  bool _calisiyor = false;

  Future<void> _izle() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _calisiyor = true);
    try {
      if (await ReklamServisi.odulluReklamGoster()) {
        await LigServisi.reklamOdulu(widget.ligId);
        messenger.showSnackBar(SnackBar(
          content: Text(
              '+${Ekonomi.reklamOdulu.toStringAsFixed(0)} Birlik kazandın.'),
        ));
      } else {
        messenger.showSnackBar(const SnackBar(
          content: Text('Reklam tamamlanmadı ya da şu an reklam yok.'),
        ));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ReklamServisi.desteklenir) return const SizedBox.shrink();

    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.benimTakim(widget.ligId),
      builder: (context, snapshot) {
        final kalan = LigServisi.kalanReklamHakki(snapshot.data?.data());
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: OnBirlikColors.goldAccent,
              side: const BorderSide(color: OnBirlikColors.goldAccent),
            ),
            onPressed: _calisiyor || kalan == 0 ? null : _izle,
            icon: const Icon(Icons.play_circle_outline),
            label: Text(
              _calisiyor
                  ? 'Reklam yükleniyor...'
                  : 'Reklam izle, +${Ekonomi.reklamOdulu.toStringAsFixed(0)} Birlik kazan '
                      '($kalan/${Ekonomi.gunlukReklamSiniri})',
            ),
          ),
        );
      },
    );
  }
}
