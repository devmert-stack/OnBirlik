import 'package:flutter/material.dart';

import '../ekonomi.dart';
import '../lig_servisi.dart';
import '../oyuncu_uretici.dart' show oyuncuGucu;
import '../theme/onbirlik_theme.dart';

class CanliMenajerDurumKarti extends StatelessWidget {
  final String? aktifLigId;

  const CanliMenajerDurumKarti({super.key, required this.aktifLigId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.kullaniciProfiliStream(),
      builder: (context, profilSnap) {
        final bakiye =
            (profilSnap.data?.data()?['birlik'] as num?)?.toDouble() ??
                LigServisi.baslangicButcesi;

        return StreamBuilder<LigSorgusu>(
          stream: LigServisi.benimOyuncularim(aktifLigId ?? ''),
          builder: (context, kadroSnap) {
            final oyuncular = kadroSnap.data?.docs ?? [];
            var toplamMaas = 0.0;
            for (final doc in oyuncular) {
              toplamMaas += Ekonomi.maas(oyuncuGucu(doc.data()));
            }

            return MenajerDurumKarti(
              birlikBakiye: bakiye,
              kadroSayisi: oyuncular.length,
              macBasiMaas: toplamMaas,
            );
          },
        );
      },
    );
  }
}

class MenajerDurumKarti extends StatelessWidget {
  final double birlikBakiye;
  final int kadroSayisi;
  final double macBasiMaas;

  const MenajerDurumKarti({
    super.key,
    required this.birlikBakiye,
    required this.kadroSayisi,
    required this.macBasiMaas,
  });

  @override
  Widget build(BuildContext context) {
    final int yetecekMac = macBasiMaas <= 0
        ? 0
        : (birlikBakiye / macBasiMaas).floor().clamp(0, 99);
    final bool maasKritik = macBasiMaas > 0 && yetecekMac <= 2;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: OnBirlikColors.inputFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OnBirlikColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: OnBirlikColors.emeraldPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: OnBirlikColors.emeraldPrimary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        birlikBakiye.toStringAsFixed(1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: OnBirlikColors.textPrimary,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'BİRLİK BAKİYE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: OnBirlikColors.textSecondary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: OnBirlikColors.borderSubtle),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.groups_2_outlined,
                      size: 15,
                      color: OnBirlikColors.goldAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$kadroSayisi/${LigServisi.kadroSiniri}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'OYUNCU',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: OnBirlikColors.textSecondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 28, color: OnBirlikColors.borderSubtle),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.payments_outlined,
                      size: 14,
                      color: maasKritik
                          ? const Color(0xFFF87171)
                          : OnBirlikColors.emeraldPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      macBasiMaas <= 0 ? '—' : '$yetecekMac MAÇ',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: maasKritik
                            ? const Color(0xFFF87171)
                            : OnBirlikColors.emeraldPrimary,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'MAAŞ YETER',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: OnBirlikColors.textSecondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}