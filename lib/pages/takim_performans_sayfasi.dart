import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../lig_servisi.dart';
import '../mac_simulatoru.dart';
import '../oyuncu_uretici.dart' show oyuncuGucu;
import '../theme/onbirlik_theme.dart';

/// Takım performans ve istatistik sayfası (Lig varken / yokken)
class TakimPerformansSayfasi extends StatelessWidget {
  final String? aktifLigId;
  final String takimAdi;

  const TakimPerformansSayfasi({
    super.key,
    required this.aktifLigId,
    required this.takimAdi,
  });

  String _kisaMevki(String mevki) {
    final m = mevki.toLowerCase().trim();
    if (m.contains('kaleci') || m == 'kl') return 'KL';
    if (m.contains('defans') || m == 'def') return 'DEF';
    if (m.contains('forvet') || m == 'for' || m == 'fwt') return 'FOR';
    return 'OS';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      appBar: AppBar(
        backgroundColor: OnBirlikColors.bgDark,
        foregroundColor: OnBirlikColors.textPrimary,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TAKIM PERFORMANSI',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: OnBirlikColors.emeraldPrimary,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'İstatistikler',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: OnBirlikColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: aktifLigId == null
          ? StreamBuilder<LigSorgusu>(
              stream: LigServisi.benimOyuncularim(''),
              builder: (context, oyuncuSnap) {
                final oyuncuDocs = oyuncuSnap.data?.docs ?? [];
                final oyuncular = oyuncuDocs.map((doc) {
                  final d = doc.data();
                  return _OyuncuPerformansSatiri(
                    adSoyad: '${d['ad'] ?? ''} ${d['soyad'] ?? ''}'.trim(),
                    mevki: _kisaMevki((d['mevki'] ?? 'OS').toString()),
                    guc: oyuncuGucu(d),
                    macSayisi: 0,
                    dakika: 0,
                    gol: (d['gol'] as num?)?.toInt() ?? 0,
                    sariKart: (d['sariKart'] as num?)?.toInt() ?? 0,
                    kirmiziKart: (d['kirmiziKart'] as num?)?.toInt() ?? 0,
                  );
                }).toList()
                  ..sort((a, b) => b.guc.compareTo(a.guc));

                return _performansIcerigi(
                  oynanan: 0,
                  galibiyet: 0,
                  beraberlik: 0,
                  maglubiyet: 0,
                  atilanGol: 0,
                  yenilenGol: 0,
                  oyuncular: oyuncular,
                  ligYokBilgisi: true,
                );
              },
            )
          : StreamBuilder<List<Mac>>(
              stream: LigServisi.maclar(aktifLigId!),
              builder: (context, macSnap) {
                final tumMaclar = macSnap.data ?? const <Mac>[];
                final benimMaclar = tumMaclar
                    .where((m) => m.oynandi && (m.evId == uid || m.depId == uid))
                    .toList();

                int galibiyet = 0;
                int beraberlik = 0;
                int maglubiyet = 0;
                int atilanGol = 0;
                int yenilenGol = 0;

                for (final m in benimMaclar) {
                  final evMi = m.evId == uid;
                  final int attigim =
                      ((evMi ? m.evGol : m.depGol) as num?)?.toInt() ?? 0;
                  final int yedigim =
                      ((evMi ? m.depGol : m.evGol) as num?)?.toInt() ?? 0;
                  atilanGol += attigim;
                  yenilenGol += yedigim;

                  if (attigim > yedigim) {
                    galibiyet++;
                  } else if (attigim == yedigim) {
                    beraberlik++;
                  } else {
                    maglubiyet++;
                  }
                }

                return StreamBuilder<LigSorgusu>(
                  stream: LigServisi.benimOyuncularim(aktifLigId!),
                  builder: (context, oyuncuSnap) {
                    final oyuncuDocs = oyuncuSnap.data?.docs ?? [];
                    final oyuncular = oyuncuDocs.map((doc) {
                      final d = doc.data();
                      final kayitliMac = (d['oynananMac'] as num?)?.toInt() ??
                          (d['macSayisi'] as num?)?.toInt();
                      final kayitliDakika = (d['dakika'] as num?)?.toInt() ??
                          (d['oynananDakika'] as num?)?.toInt();
                      final tahminiMac = kayitliMac ?? benimMaclar.length;
                      final tahminiDakika =
                          kayitliDakika ?? (tahminiMac * 90);

                      return _OyuncuPerformansSatiri(
                        adSoyad: '${d['ad'] ?? ''} ${d['soyad'] ?? ''}'.trim(),
                        mevki: _kisaMevki((d['mevki'] ?? 'OS').toString()),
                        guc: oyuncuGucu(d),
                        macSayisi: tahminiMac,
                        dakika: tahminiDakika,
                        gol: (d['gol'] as num?)?.toInt() ?? 0,
                        sariKart: (d['sariKart'] as num?)?.toInt() ?? 0,
                        kirmiziKart: (d['kirmiziKart'] as num?)?.toInt() ?? 0,
                      );
                    }).toList()
                      ..sort((a, b) {
                        if (b.dakika != a.dakika) {
                          return b.dakika.compareTo(a.dakika);
                        }
                        return b.guc.compareTo(a.guc);
                      });

                    return _performansIcerigi(
                      oynanan: benimMaclar.length,
                      galibiyet: galibiyet,
                      beraberlik: beraberlik,
                      maglubiyet: maglubiyet,
                      atilanGol: atilanGol,
                      yenilenGol: yenilenGol,
                      oyuncular: oyuncular,
                      ligYokBilgisi: false,
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _performansIcerigi({
    required int oynanan,
    required int galibiyet,
    required int beraberlik,
    required int maglubiyet,
    required int atilanGol,
    required int yenilenGol,
    required List<_OyuncuPerformansSatiri> oyuncular,
    required bool ligYokBilgisi,
  }) {
    final double galibiyetOrani =
        oynanan == 0 ? 0.0 : (galibiyet / oynanan) * 100.0;
    final int averaj = atilanGol - yenilenGol;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF103527),
                  Color(0xFF0A1D16),
                ],
              ),
              border: Border.all(
                color: OnBirlikColors.emeraldPrimary.withValues(alpha: 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      takimAdi.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.emeraldPrimary,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: OnBirlikColors.emeraldPrimary
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '%${galibiyetOrani.toStringAsFixed(0)} Galibiyet',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: OnBirlikColors.emeraldPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _ozetKutusu('MAÇ', '$oynanan', OnBirlikColors.textPrimary),
                    _ozetKutusu(
                      'GALİBİYET',
                      '$galibiyet',
                      OnBirlikColors.emeraldPrimary,
                    ),
                    _ozetKutusu(
                      'BERABERLİK',
                      '$beraberlik',
                      OnBirlikColors.goldAccent,
                    ),
                    _ozetKutusu(
                      'MAĞLUBİYET',
                      '$maglubiyet',
                      const Color(0xFFF87171),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'Atılan Gol: $atilanGol',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: OnBirlikColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Yenilen Gol: $yenilenGol',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: OnBirlikColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Averaj: ${averaj >= 0 ? '+$averaj' : '$averaj'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: OnBirlikColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'OYUNCU SÜRE VE PERFORMANSI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: OnBirlikColors.emeraldPrimary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kadro Katkı Raporu',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (oyuncular.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: OnBirlikColors.inputFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: OnBirlikColors.borderSubtle),
              ),
              child: Text(
                ligYokBilgisi
                    ? 'Henüz aktif bir lige katılmadığın için oynanmış maç ve oyuncu süresi kaydı 0 görünüyor. Bir lige katılıp maç yaptıkça oyuncularının maç ve dakika istatistikleri burada listelenir.'
                    : 'Kadronuzda henüz oyuncu bulunmuyor.',
                style: const TextStyle(
                  fontSize: 13,
                  color: OnBirlikColors.textSecondary,
                  height: 1.45,
                ),
              ),
            )
          else
            ...oyuncular.map((o) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: OnBirlikColors.inputFill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: OnBirlikColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: OnBirlikColors.emeraldPrimary
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          o.mevki,
                          style: const TextStyle(
                            color: OnBirlikColors.emeraldPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.adSoyad,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: OnBirlikColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${o.macSayisi} Maç • ${o.dakika} dk • Güç ${o.guc}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: OnBirlikColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '⚽ ${o.gol}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: OnBirlikColors.emeraldPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '🟨 ${o.sariKart}  🟥 ${o.kirmiziKart}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: OnBirlikColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _ozetKutusu(String etiket, String deger, Color renk) {
    return Expanded(
      child: Column(
        children: [
          Text(
            deger,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: renk,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            etiket,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: OnBirlikColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _OyuncuPerformansSatiri {
  final String adSoyad;
  final String mevki;
  final int guc;
  final int macSayisi;
  final int dakika;
  final int gol;
  final int sariKart;
  final int kirmiziKart;

  const _OyuncuPerformansSatiri({
    required this.adSoyad,
    required this.mevki,
    required this.guc,
    required this.macSayisi,
    required this.dakika,
    required this.gol,
    required this.sariKart,
    required this.kirmiziKart,
  });
}