import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../lig_servisi.dart';
import '../theme/onbirlik_theme.dart';
import 'lig_detay/lig_detay_sayfasi.dart';

/// Global ligler keşfet sayfası (kodsuz katılım)
class GlobalLiglerSayfasi extends StatelessWidget {
  const GlobalLiglerSayfasi({super.key});

  void _takimAdiSorVeKatil(
    BuildContext context,
    String ligId,
    String ligAdi,
  ) {
    final takimAdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OnBirlikColors.inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$ligAdi - Katıl'),
        content: TextField(
          controller: takimAdCtrl,
          decoration: const InputDecoration(
            labelText: 'Takım Adınız',
            hintText: 'Örn: Boğaziçi FC',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OnBirlikColors.emeraldPrimary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final takimAdi = takimAdCtrl.text.trim();
              if (takimAdi.isEmpty) return;
              Navigator.pop(ctx);
              try {
                await LigServisi.globalLigeKatil(
                  ligId: ligId,
                  takimAdi: takimAdi,
                );
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LigDetaySayfasi(ligId: ligId),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hata: $e')),
                  );
                }
              }
            },
            child: const Text('Hemen Katıl'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suankiUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      appBar: AppBar(
        title: const Text(
          'Global Ligler',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: OnBirlikColors.inputFill,
        foregroundColor: OnBirlikColors.textPrimary,
      ),
      body: StreamBuilder<LigSorgusu>(
        stream: LigServisi.globalLigler(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: OnBirlikColors.emeraldPrimary,
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final musaitLigler = docs.where((doc) {
            final data = doc.data();
            final uyeIdleri = List<String>.from(data['uyeIdleri'] ?? []);
            final maxUye = data['maxUye'] ?? LigServisi.maxUye;
            return uyeIdleri.length < maxUye && !uyeIdleri.contains(suankiUid);
          }).toList();

          if (musaitLigler.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Şu an katılıma açık boş Global Lig bulunmuyor.\nAna sayfadan "Lig Kur -> Global Lig" seçerek yeni bir lig başlatabilirsin!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: OnBirlikColors.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: musaitLigler.length,
            itemBuilder: (context, index) {
              final doc = musaitLigler[index];
              final data = doc.data();
              final ligAdi = data['ad'] ?? 'Global Lig';
              final uyeIdleri = List<String>.from(data['uyeIdleri'] ?? []);
              final uyeler = Map<String, dynamic>.from(data['uyeler'] ?? {});
              final kurucuId = data['kurucuId'] ?? '';
              final kurucuTakim = uyeler[kurucuId]?.toString() ?? 'Menajer';
              final maxUye = data['maxUye'] ?? LigServisi.maxUye;

              return Card(
                color: OnBirlikColors.inputFill,
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: OnBirlikColors.borderSubtle),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: OnBirlikColors.emeraldPrimary
                            .withValues(alpha: 0.16),
                        child: const Icon(
                          Icons.public,
                          color: OnBirlikColors.emeraldPrimary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ligAdi,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: OnBirlikColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kurucu: $kurucuTakim',
                              style: const TextStyle(
                                color: OnBirlikColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kontenjan: ${uyeIdleri.length} / $maxUye Takım',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: OnBirlikColors.emeraldPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OnBirlikColors.emeraldPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            _takimAdiSorVeKatil(context, doc.id, ligAdi),
                        child: const Text(
                          'Katıl',
                          style: TextStyle(fontWeight: FontWeight.bold),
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
    );
  }
}