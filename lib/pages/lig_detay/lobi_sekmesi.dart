import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../lig_servisi.dart';
import '../../theme/onbirlik_theme.dart';

class LobiSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const LobiSekmesi({
    super.key,
    required this.ligId,
    required this.ligData,
  });

  @override
  Widget build(BuildContext context) {
    final davetKodu = ligData['davetKodu'] ?? '';
    final maxUye = ligData['maxUye'] ?? LigServisi.maxUye;
    final kurucuId = ligData['kurucuId'] ?? '';
    final durum = ligData['durum'] ?? 'kurulum';
    final suankiUid = FirebaseAuth.instance.currentUser?.uid;
    final bool benKurucuyum = (suankiUid != null && suankiUid == kurucuId);

    final uyeler =
        Map<String, dynamic>.from((ligData['uyeler'] as Map?) ?? {});
    final List<MapEntry<String, dynamic>> uyeListesi = uyeler.entries.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: OnBirlikColors.inputFill,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: OnBirlikColors.borderSubtle),
            ),
            child: Column(
              children: [
                const Text(
                  'Davet Kodu',
                  style: TextStyle(
                    color: OnBirlikColors.textSecondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: davetKodu));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Davet kodu kopyalandı!')),
                    );
                  },
                  child: Text(
                    davetKodu,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                      color: OnBirlikColors.emeraldPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Arkadaşların bu kodla lige katılabilir\n(Maksimum $maxUye takım).',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: OnBirlikColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Katılan Takımlar (${uyeler.length}/$maxUye)',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Divider(thickness: 1),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: uyeListesi.length,
              itemBuilder: (context, index) {
                final entry = uyeListesi[index];
                final uid = entry.key;
                final takimAdi = entry.value.toString();
                final isKurucu = (uid == kurucuId);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: OnBirlikColors.emeraldPrimary
                              .withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: OnBirlikColors.emeraldPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          takimAdi,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      if (isKurucu)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: OnBirlikColors.inputFill,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: OnBirlikColors.goldAccent
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: const Text(
                            'Kurucu',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: OnBirlikColors.goldAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (durum == 'kurulum' && benKurucuyum)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OnBirlikColors.emeraldPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    try {
                      await LigServisi.sezonuBaslat(ligId);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Hata: $e')),
                        );
                      }
                    }
                  },
                  child: const Text(
                    'Sezonu Başlat & Fikstürü Kur',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}