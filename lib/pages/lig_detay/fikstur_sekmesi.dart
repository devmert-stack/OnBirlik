import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../mac_simulatoru.dart';
import '../../canli_mac_ekrani.dart';
import '../../lig_servisi.dart';
import '../../theme/onbirlik_theme.dart';
import '../../widgets/beklemeli_buton.dart';

class FiksturSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const FiksturSekmesi({super.key, required this.ligId, required this.ligData});

  @override
  Widget build(BuildContext context) {
    final String durum = ligData['durum'] ?? 'kurulum';
    final String kurucuId = ligData['kurucuId'] ?? '';
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    final bool benKurucuyum = (uid != null && uid == kurucuId);
    final int aktifHafta = ligData['aktifHafta'] ?? 1;

    return StreamBuilder<List<Mac>>(
      stream: LigServisi.maclar(ligId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final maclar = snapshot.data ?? const <Mac>[];

        if (maclar.isEmpty && durum == 'kurulum') {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: OnBirlikColors.inputFill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: OnBirlikColors.borderSubtle),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 40,
                      color: OnBirlikColors.emeraldPrimary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Fikstür Henüz Oluşmadı',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      benKurucuyum
                          ? 'Sezonu başlattığında haftalık maç programı burada listelenecek.'
                          : 'Kurucu sezonu başlattığında maç programı burada görünecek.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: OnBirlikColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (durum == 'devam_ediyor' && benKurucuyum) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: BeklemeliButon(
                    ikon: Icons.mic,
                    etiket: '$aktifHafta. Haftayı Canlı Oynat',
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        final oynananMaclar =
                            await LigServisi.haftayiOyna(ligId);
                        if (oynananMaclar.isNotEmpty && navigator.mounted) {
                          final benimMac = oynananMaclar.firstWhere(
                            (m) => m.evId == uid || m.depId == uid,
                            orElse: () => oynananMaclar.first,
                          );
                          navigator.push(
                            MaterialPageRoute(
                              builder: (_) => CanliMacEkrani(
                                evSahibiAdi: benimMac.evAd,
                                deplasmanAdi: benimMac.depAd,
                                tumOlaylar: benimMac.olaylar,
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    },
                  ),
                ),
              ),
            ],
            if (durum == 'bitti') ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: OnBirlikColors.goldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: OnBirlikColors.goldAccent.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.emoji_events,
                      color: OnBirlikColors.goldAccent,
                      size: 32,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '🏆 Sezon Sona Erdi!\nPuan Tablosundan şampiyonu görebilirsiniz.',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              if (benKurucuyum)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[800],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text(
                        'Ligi Sonlandır ve Sil',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      onPressed: () => _ligiSilOnayi(context, ligId),
                    ),
                  ),
                ),
            ],
            ...maclar.map((mac) {
              final buHaftaMi = (mac.hafta == aktifHafta && durum == 'devam_ediyor');

              return GestureDetector(
                onTap: (mac.oynandi && mac.olaylar.isNotEmpty)
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CanliMacEkrani(
                              evSahibiAdi: mac.evAd,
                              deplasmanAdi: mac.depAd,
                              tumOlaylar: mac.olaylar,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: OnBirlikColors.inputFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: buHaftaMi
                          ? OnBirlikColors.emeraldPrimary
                          : OnBirlikColors.borderSubtle,
                      width: buHaftaMi ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${mac.hafta}. Hafta',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (buHaftaMi)
                              const Text(
                                'Oynanacak Hafta',
                                style: TextStyle(
                                  color: OnBirlikColors.emeraldPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              )
                            else if (mac.oynandi)
                              Row(
                                children: [
                                  const Text(
                                    'Tamamlandı',
                                    style: TextStyle(
                                      color: OnBirlikColors.emeraldPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (mac.olaylar.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.mic,
                                      size: 14,
                                      color: OnBirlikColors.textSecondary,
                                    ),
                                  ],
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Expanded(
                              child: Text(
                                mac.evAd,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: OnBirlikColors.bgDark,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: OnBirlikColors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                mac.oynandi ? '${mac.evGol} - ${mac.depGol}' : 'VS',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                mac.depAd,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  void _ligiSilOnayi(BuildContext context, String ligId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OnBirlikColors.inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Ligi Silmek İstiyor musunuz?'),
        content: const Text(
          'Sezon bittiği için bu lig ve altındaki tüm takımlar, oyuncular ve maç kayıtları veritabanından kalıcı olarak silinecektir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await LigServisi.ligiSil(ligId);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hata: $e')),
                  );
                }
              }
            },
            child: const Text('Evet, Sil', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}