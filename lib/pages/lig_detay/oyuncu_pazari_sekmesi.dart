import 'package:flutter/material.dart';

import '../../ekonomi.dart';
import '../../lig_servisi.dart';
import '../../oyuncu_uretici.dart' show oyuncuGucu;
import '../../theme/onbirlik_theme.dart';

class OyuncuPazariSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const OyuncuPazariSekmesi({
    super.key,
    required this.ligId,
    required this.ligData,
  });

  int _mevkiOncelik(String mevki) {
    final m = mevki.toLowerCase().trim();
    if (m.contains('kaleci') || m == 'kl') return 1;
    if (m.contains('defans') || m == 'def') return 2;
    if (m.contains('orta') || m == 'os') return 3;
    if (m.contains('forvet') || m == 'for' || m == 'fwt') return 4;
    return 5;
  }

  Color _mevkiRenk(String mevki) {
    switch (_mevkiOncelik(mevki)) {
      case 1:
        return Colors.amber.shade600;
      case 2:
        return Colors.blue.shade400;
      case 3:
        return OnBirlikColors.emeraldPrimary;
      case 4:
        return Colors.red.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  String _kisaMevki(String mevki) {
    switch (_mevkiOncelik(mevki)) {
      case 1:
        return 'KL';
      case 2:
        return 'DEF';
      case 3:
        return 'OS';
      case 4:
        return 'FOR';
      default:
        return mevki.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.kullaniciProfiliStream(),
      builder: (context, profilSnap) {
        final butce =
            (profilSnap.data?.data()?['birlik'] as num?)?.toDouble() ??
                LigServisi.baslangicButcesi;

        return StreamBuilder<LigSorgusu>(
          stream: LigServisi.benimOyuncularim(ligId),
          builder: (context, benimKadroSnap) {
            final benimOyuncular = benimKadroSnap.data?.docs ?? [];
            final bool kadroDolu =
                benimOyuncular.length >= LigServisi.kadroSiniri;

            return Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: OnBirlikColors.inputFill,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.account_balance_wallet,
                              color: OnBirlikColors.emeraldPrimary, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            '${butce.toStringAsFixed(1)} Birlik',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 17),
                          ),
                        ],
                      ),
                      Text(
                        'Kadro: ${benimOyuncular.length}/${LigServisi.kadroSiniri}',
                        style: const TextStyle(
                          color: OnBirlikColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                Expanded(
                  child: StreamBuilder<LigSorgusu>(
                    stream: LigServisi.oyuncular(ligId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      var tumOyuncular = snapshot.data!.docs.where((doc) {
                        return doc.data()['takimId'] == null;
                      }).toList();

                      tumOyuncular.sort((a, b) {
                        final ma =
                            _mevkiOncelik((a.data()['mevki'] ?? '').toString());
                        final mb =
                            _mevkiOncelik((b.data()['mevki'] ?? '').toString());
                        if (ma != mb) return ma.compareTo(mb);

                        final fa =
                            (a.data()['fiyat'] as num?)?.toDouble() ?? 0.0;
                        final fb =
                            (b.data()['fiyat'] as num?)?.toDouble() ?? 0.0;
                        return fb.compareTo(fa);
                      });

                      if (tumOyuncular.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Text(
                              'Şu an uygun oyuncu kalmadı.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: OnBirlikColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        itemCount: tumOyuncular.length,
                        itemBuilder: (context, index) {
                          final doc = tumOyuncular[index];
                          final d = doc.data();
                          final mevkiRaw = (d['mevki'] ?? 'OS').toString();
                          final mevkiLabel = _kisaMevki(mevkiRaw);
                          final mevkiColor = _mevkiRenk(mevkiRaw);
                          final fiyat = (d['fiyat'] as num?)?.toDouble() ?? 0.0;
                          final guc = oyuncuGucu(d);
                          final maas = Ekonomi.maas(guc);
                          final adSoyad = '${d['ad']} ${d['soyad']}';
                          final parasiYetiyor = !kadroDolu && butce >= fiyat;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: OnBirlikColors.inputFill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: OnBirlikColors.borderSubtle),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: mevkiColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        mevkiLabel,
                                        style: TextStyle(
                                          color: mevkiColor,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          adSoyad,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'GÜÇ $guc • ${fiyat.toStringAsFixed(1)} Birlik • Maaş: ${maas.toStringAsFixed(1)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color:
                                                OnBirlikColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: parasiYetiyor
                                          ? OnBirlikColors.emeraldPrimary
                                          : Colors.grey.shade700,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18, vertical: 10),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: parasiYetiyor
                                        ? () async {
                                            try {
                                              await LigServisi.oyuncuAl(
                                                  ligId: ligId,
                                                  oyuncuId: doc.id);
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content:
                                                          Text(e.toString())),
                                                );
                                              }
                                            }
                                          }
                                        : null,
                                    child: const Text(
                                      'Al',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}