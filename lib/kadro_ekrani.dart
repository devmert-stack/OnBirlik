import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'lig_servisi.dart';
import 'mac_simulatoru.dart';
import 'oyuncu_uretici.dart';
import 'theme/onbirlik_theme.dart';
import 'widgets/saha_gorunumu.dart';

class KadroEkrani extends StatelessWidget {
  final String ligId;

  const KadroEkrani({super.key, required this.ligId});

  @override
  Widget build(BuildContext context) {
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
              'KALICI KADRO & SAĞLIK',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: OnBirlikColors.emeraldPrimary,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Kadro & Taktik (4-4-2)',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: OnBirlikColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<LigSorgusu>(
        stream: LigServisi.benimOyuncularim(ligId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: OnBirlikColors.emeraldPrimary,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Hata: ${snapshot.error}',
                style: const TextStyle(color: OnBirlikColors.textSecondary),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final List<_KadroOyuncuItem> tumKartlar = docs.map((doc) {
            final data = doc.data();

            Mevki mevkiEnum = Mevki.ortaSaha;
            final dynamic rawMevki = data['mevki'];
            if (rawMevki != null) {
              final str = rawMevki.toString().toLowerCase();
              if (str.contains('kale') || str == 'kl') {
                mevkiEnum = Mevki.kaleci;
              } else if (str.contains('defan') ||
                  str == 'def' ||
                  str.contains('stoper')) {
                mevkiEnum = Mevki.defans;
              } else if (str.contains('forvet') ||
                  str == 'for' ||
                  str == 'fwt' ||
                  str.contains('snt')) {
                mevkiEnum = Mevki.forvet;
              }
            }

            double fiyatVal = 0.0;
            if (data['fiyat'] is num) {
              fiyatVal = (data['fiyat'] as num).toDouble();
            } else if (data['fiyat'] != null) {
              fiyatVal = double.tryParse(data['fiyat'].toString()) ?? 0.0;
            }

            final int gucVal = (data['guc'] is num)
                ? (data['guc'] as num).toInt().clamp(1, 100)
                : ((data['hucum'] is num)
                    ? (data['hucum'] as num).toInt().clamp(1, 100)
                    : 70);

            final int kondisyonVal = (data['kondisyon'] is num)
                ? (data['kondisyon'] as num).toInt().clamp(0, 100)
                : 92;

            final int sakatMacVal = (data['sakatMacSayisi'] is num)
                ? (data['sakatMacSayisi'] as num).toInt().clamp(0, 30)
                : 0;

            final oyuncu = Oyuncu(
              id: doc.id,
              ad: (data['ad'] ?? '').toString(),
              soyad: (data['soyad'] ?? '').toString(),
              mevki: mevkiEnum,
              yas: (data['yas'] is num) ? (data['yas'] as num).toInt() : 20,
              hucum: (data['hucum'] is num)
                  ? (data['hucum'] as num).toInt()
                  : gucVal,
              ortaSaha: (data['ortaSaha'] is num)
                  ? (data['ortaSaha'] as num).toInt()
                  : gucVal,
              savunma: (data['savunma'] is num)
                  ? (data['savunma'] as num).toInt()
                  : gucVal,
              kaleci: (data['kaleci'] is num)
                  ? (data['kaleci'] as num).toInt()
                  : gucVal,
              fiyat: fiyatVal,
            );

            return _KadroOyuncuItem(
              docId: doc.id,
              oyuncu: oyuncu,
              guc: gucVal,
              kondisyon: kondisyonVal,
              sakatMacSayisi: sakatMacVal,
            );
          }).toList();

          tumKartlar.sort((a, b) => b.guc.compareTo(a.guc));

          // 4-4-2 Şablonu (1 GK, 4 DEF, 4 MID, 2 FWD)
          final Map<String, Oyuncu?> kadro = {
            'ST1': null,
            'ST2': null,
            'LM': null,
            'LCM': null,
            'RCM': null,
            'RM': null,
            'LB': null,
            'CB1': null,
            'CB2': null,
            'RB': null,
            'GK': null,
          };

          for (final item in tumKartlar) {
            if (item.sakatMacSayisi > 0) continue;
            _mevkiyeYerlestir(kadro, item.oyuncu);
          }

          final sahadaOlanlar = kadro.values.whereType<Oyuncu>().toList();
          final double toplamDeger = tumKartlar.fold<double>(
            0.0,
            (toplam, item) => toplam + item.oyuncu.fiyat,
          );
          final double toplamMaas = tumKartlar.fold<double>(
            0.0,
            (toplam, item) => toplam + _oyuncuMaasi(item.guc),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. ÜST KADRO & MAAŞ ÖZETİ
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 14),
                    decoration: BoxDecoration(
                      color: OnBirlikColors.inputFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: OnBirlikColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ozetSutun(
                          baslik: 'KADRO LİMİTİ',
                          deger: '${tumKartlar.length}/20',
                          renk: OnBirlikColors.goldAccent,
                        ),
                        _ozetSutun(
                          baslik: 'KADRO DEĞERİ',
                          deger: '${toplamDeger.toStringAsFixed(1)} Birlik',
                          renk: OnBirlikColors.emeraldPrimary,
                        ),
                        _ozetSutun(
                          baslik: 'MAAŞ / MAÇ',
                          deger: '-${toplamMaas.toStringAsFixed(1)}',
                          renk: OnBirlikColors.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. SAHA DİZİLİŞİ (4-4-2)
                SahaGorunumu(kadro: kadro),

                // 3. HIZLI MAÇ SİMÜLASYONU BUTONU
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OnBirlikColors.emeraldPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.sports_soccer_rounded),
                      label: Text(
                        'Simülasyon Maçı Yap (${sahadaOlanlar.length}/11 Sahada)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      onPressed: () => _maciBaslat(context, sahadaOlanlar),
                    ),
                  ),
                ),

                // 4. OYUNCU KARTLARI LİSTESİ (SAĞLIK, GELİŞTİR, SAT)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OYUNCU KARTLARI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: OnBirlikColors.emeraldPrimary,
                              letterSpacing: 1.2,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Kondisyon, sakatlık ve geliştirme',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: OnBirlikColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Max 100 Güç',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: OnBirlikColors.goldAccent,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                if (tumKartlar.isEmpty)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: OnBirlikColors.inputFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: OnBirlikColors.borderSubtle),
                    ),
                    child: const Text(
                      'Kadronuzda henüz oyuncu bulunmuyor. Mağaza sekmesinden transfer yapabilirsin.',
                      style: TextStyle(color: OnBirlikColors.textSecondary),
                    ),
                  )
                else
                  ...tumKartlar.map(
                    (item) => _OyuncuKartiWidget(
                      item: item,
                      toplamKadroSayisi: tumKartlar.length,
                      onSat: () => LigServisi.oyuncuSat(
                        ligId: ligId,
                        oyuncuId: item.docId,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _ozetSutun({
    required String baslik,
    required String deger,
    required Color renk,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          baslik,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: OnBirlikColors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          deger,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: renk,
          ),
        ),
      ],
    );
  }

  double _oyuncuMaasi(int guc) {
    if (guc <= 72) return 0.8;
    if (guc <= 82) return 1.8;
    if (guc <= 91) return 3.5;
    return 6.5;
  }

  void _maciBaslat(BuildContext context, List<Oyuncu> oyuncularim) {
    final eksikler = eksikMevkiler(oyuncularim);
    if (eksikler.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Maç yapılamaz: ${eksikler.join(', ')}'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    final evGucu = takimGucuHesapla(oyuncularim);
    final depGucu = TakimGucu(
      (evGucu.hucum + (Random().nextInt(10) - 5)).clamp(30.0, 95.0),
      (evGucu.savunma + (Random().nextInt(10) - 5)).clamp(30.0, 95.0),
    );

    final simulator = MacSimulatoru();
    final (evGol, depGol) = simulator.oyna(evGucu, depGucu);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OnBirlikColors.inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Center(
          child: Text(
            'MAÇ SONUCU',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.textPrimary,
            ),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0E3B2B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: OnBirlikColors.emeraldPrimary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  const Expanded(
                    child: Text(
                      'Takımım\n(Ev)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '$evGol - $depGol',
                    style: const TextStyle(
                      color: OnBirlikColors.goldAccent,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Rakip\n(Dep)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              evGol > depGol
                  ? '🎉 Tebrikler, maçı kazandınız!'
                  : (evGol == depGol
                      ? '🤝 Berabere bitti!'
                      : '❌ Maçı kaybettiniz!'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: evGol > depGol
                    ? OnBirlikColors.emeraldPrimary
                    : (evGol == depGol
                        ? OnBirlikColors.goldAccent
                        : const Color(0xFFF87171)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _mevkiyeYerlestir(Map<String, Oyuncu?> kadro, Oyuncu oyuncu) {
    switch (oyuncu.mevki) {
      case Mevki.kaleci:
        kadro['GK'] ??= oyuncu;
        break;
      case Mevki.forvet:
        if (kadro['ST1'] == null) {
          kadro['ST1'] = oyuncu;
        } else if (kadro['ST2'] == null) {
          kadro['ST2'] = oyuncu;
        }
        break;
      case Mevki.ortaSaha:
        if (kadro['LCM'] == null) {
          kadro['LCM'] = oyuncu;
        } else if (kadro['RCM'] == null) {
          kadro['RCM'] = oyuncu;
        } else if (kadro['LM'] == null) {
          kadro['LM'] = oyuncu;
        } else if (kadro['RM'] == null) {
          kadro['RM'] = oyuncu;
        }
        break;
      case Mevki.defans:
        if (kadro['CB1'] == null) {
          kadro['CB1'] = oyuncu;
        } else if (kadro['CB2'] == null) {
          kadro['CB2'] = oyuncu;
        } else if (kadro['LB'] == null) {
          kadro['LB'] = oyuncu;
        } else if (kadro['RB'] == null) {
          kadro['RB'] = oyuncu;
        }
        break;
    }
  }
}

class _KadroOyuncuItem {
  final String docId;
  final Oyuncu oyuncu;
  final int guc;
  final int kondisyon;
  final int sakatMacSayisi;

  const _KadroOyuncuItem({
    required this.docId,
    required this.oyuncu,
    required this.guc,
    required this.kondisyon,
    required this.sakatMacSayisi,
  });
}

class _OyuncuKartiWidget extends StatelessWidget {
  final _KadroOyuncuItem item;
  final int toplamKadroSayisi;
  final VoidCallback onSat;

  const _OyuncuKartiWidget({
    required this.item,
    required this.toplamKadroSayisi,
    required this.onSat,
  });

  String _mevkiEtiket(Mevki mevki) {
    switch (mevki) {
      case Mevki.kaleci:
        return 'KL';
      case Mevki.defans:
        return 'DEF';
      case Mevki.ortaSaha:
        return 'OS';
      case Mevki.forvet:
        return 'FOR';
    }
  }

  Color _mevkiRenk(Mevki mevki) {
    switch (mevki) {
      case Mevki.kaleci:
        return Colors.amber.shade500;
      case Mevki.defans:
        return Colors.blue.shade400;
      case Mevki.ortaSaha:
        return OnBirlikColors.emeraldPrimary;
      case Mevki.forvet:
        return Colors.red.shade400;
    }
  }

  double _maas(int guc) {
    if (guc <= 72) return 0.8;
    if (guc <= 82) return 1.8;
    if (guc <= 91) return 3.5;
    return 6.5;
  }

  double _gelistirmeMaliyeti(int guc) {
    if (guc >= 100) return 0;
    if (guc < 75) return 6.0;
    if (guc < 85) return 14.0;
    if (guc < 93) return 26.0;
    return 42.0;
  }

  @override
  Widget build(BuildContext context) {
    final mevkiStr = _mevkiEtiket(item.oyuncu.mevki);
    final renk = _mevkiRenk(item.oyuncu.mevki);
    final maas = _maas(item.guc);
    final gelistirUcreti = _gelistirmeMaliyeti(item.guc);
    final satisUcreti =
        double.parse((item.oyuncu.fiyat * 0.7).toStringAsFixed(1));
    final sakatMi = item.sakatMacSayisi > 0;
    final maxGucMu = item.guc >= 100;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: OnBirlikColors.inputFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: sakatMi
              ? const Color(0xFFF87171).withValues(alpha: 0.45)
              : OnBirlikColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ÜST SATIR: MEVKİ, AD SOYAD, GÜÇ & MAAŞ
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: renk.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    mevkiStr,
                    style: TextStyle(
                      color: renk,
                      fontWeight: FontWeight.w900,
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
                      '${item.oyuncu.ad} ${item.oyuncu.soyad}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: OnBirlikColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Maaş: ${maas.toStringAsFixed(1)} Birlik/maç',
                      style: const TextStyle(
                        fontSize: 12,
                        color: OnBirlikColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: OnBirlikColors.goldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: OnBirlikColors.goldAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'GÜÇ ${item.guc}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: OnBirlikColors.goldAccent,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // KONDİSYON / SAKATLIK DURUMU
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                sakatMi
                    ? 'Sakatlık: ${item.sakatMacSayisi} maç oynamayamaz'
                    : 'Kondisyon: %${item.kondisyon}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: sakatMi
                      ? const Color(0xFFF87171)
                      : OnBirlikColors.textSecondary,
                ),
              ),
              Text(
                sakatMi ? 'SAĞLIK RİSKİ' : 'FORMDA',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: sakatMi
                      ? const Color(0xFFF87171)
                      : OnBirlikColors.emeraldPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.kondisyon / 100.0,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                sakatMi
                    ? const Color(0xFFF87171)
                    : (item.kondisyon >= 70
                        ? OnBirlikColors.emeraldPrimary
                        : OnBirlikColors.goldAccent),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // AKSİYON BUTONLARI (+1 GÜÇ, DİNLENDİR/TEDAVİ, SAT)
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: maxGucMu
                        ? Colors.grey.shade800
                        : OnBirlikColors.emeraldPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: maxGucMu
                      ? null
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${item.oyuncu.ad} +1 Güç (${gelistirUcreti.toStringAsFixed(0)} Birlik) servisi bağlanmaya hazır.',
                              ),
                            ),
                          );
                        },
                  child: Text(
                    maxGucMu
                        ? 'MAX 100'
                        : '+1 Güç (${gelistirUcreti.toStringAsFixed(0)}B)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OnBirlikColors.textPrimary,
                    side: const BorderSide(color: OnBirlikColors.borderSubtle),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          sakatMi
                              ? '${item.oyuncu.ad} tedavi (6 Birlik) servisi bağlanmaya hazır.'
                              : '${item.oyuncu.ad} kondisyon yenileme (3 Birlik) servisi bağlanmaya hazır.',
                        ),
                      ),
                    );
                  },
                  child: Text(
                    sakatMi ? 'Tedavi (6B)' : 'Dinlendir (3B)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF87171),
                  side: BorderSide(
                    color: const Color(0xFFF87171).withValues(alpha: 0.4),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: toplamKadroSayisi <= 11
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Kadron en az 11 oyuncudan oluşmalıdır.'),
                          ),
                        );
                      }
                    : onSat,
                child: Text(
                  'Sat +${satisUcreti.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}