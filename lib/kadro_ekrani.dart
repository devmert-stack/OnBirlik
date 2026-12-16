import 'package:flutter/material.dart';

import 'ekonomi.dart';
import 'lig_servisi.dart';
import 'mac_simulatoru.dart';
import 'oyuncu_uretici.dart';
import 'theme/onbirlik_theme.dart';
import 'widgets/saha_gorunumu.dart';

enum _Dizilis {
  dortDortIki(
    '4-4-2',
    ['ST1', 'ST2', 'LM', 'LCM', 'RCM', 'RM', 'LB', 'CB1', 'CB2', 'RB', 'GK'],
  ),
  dortUcUc(
    '4-3-3',
    ['LW', 'ST', 'RW', 'LCM', 'CM', 'RCM', 'LB', 'CB1', 'CB2', 'RB', 'GK'],
  ),
  dortIkiUcBir(
    '4-2-3-1',
    ['ST', 'LAM', 'CAM', 'RAM', 'LDM', 'RDM', 'LB', 'CB1', 'CB2', 'RB', 'GK'],
  ),
  ucBesIki(
    '3-5-2',
    ['ST1', 'ST2', 'LM', 'LCM', 'CM', 'RCM', 'RM', 'LCB', 'CB', 'RCB', 'GK'],
  ),
  besUcIki(
    '5-3-2',
    ['ST1', 'ST2', 'LCM', 'CM', 'RCM', 'LWB', 'LCB', 'CB', 'RCB', 'RWB', 'GK'],
  );

  const _Dizilis(this.etiket, this.slotlar);
  final String etiket;
  final List<String> slotlar;

  static _Dizilis? etiketIleBul(String? deger) {
    if (deger == null || deger.trim().isEmpty) return null;
    for (final d in _Dizilis.values) {
      if (d.etiket == deger.trim()) return d;
    }
    return null;
  }
}

class KadroEkrani extends StatefulWidget {
  final String ligId;

  const KadroEkrani({super.key, required this.ligId});

  @override
  State<KadroEkrani> createState() => _KadroEkraniState();
}

class _KadroEkraniState extends State<KadroEkrani> {
  _Dizilis? _yerelSecim;
  bool _baslangicKadroKontrolEdildi = false;

  Map<String, Oyuncu?> _bosKadroOlustur(_Dizilis dizilis) => {
        for (final slot in dizilis.slotlar) slot: null,
      };

  Mevki _slotMevkisi(String slot) {
    final s = slot.toUpperCase();
    if (s.startsWith('GK')) return Mevki.kaleci;
    if (s.startsWith('ST') || s.endsWith('W') || s.endsWith('F')) {
      return Mevki.forvet;
    }
    if (s.endsWith('B') && !s.endsWith('WB')) return Mevki.defans;
    return Mevki.ortaSaha;
  }

  void _mevkiyeYerlestir(
    Map<String, Oyuncu?> kadro,
    Oyuncu oyuncu,
    List<String> slotSirasi,
  ) {
    // 1. Önce oyuncunun kendi mevkisine uygun boş slota yerleştir
    for (final slot in slotSirasi) {
      if (kadro[slot] == null && _slotMevkisi(slot) == oyuncu.mevki) {
        kadro[slot] = oyuncu;
        return;
      }
    }
    // 2. Uygun mevki slotu doluysa kalan ilk boş slota yerleştir
    for (final slot in slotSirasi) {
      if (kadro[slot] == null) {
        kadro[slot] = oyuncu;
        return;
      }
    }
  }

  Future<void> _dizilisDegistir(_Dizilis yeniDizilis) async {
    setState(() => _yerelSecim = yeniDizilis);
    try {
      await LigServisi.dizilisKaydetVeKadroHazirla(
        ligId: widget.ligId,
        dizilis: yeniDizilis.etiket,
        kadroBosIseOnBirVer: true,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Diziliş güncellenemedi: $e'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  Widget _dizilisSeciciButon(_Dizilis aktifDizilis) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Center(
        child: PopupMenuButton<_Dizilis>(
          initialValue: aktifDizilis,
          onSelected: _dizilisDegistir,
          color: OnBirlikColors.inputFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: OnBirlikColors.borderSubtle),
          ),
          itemBuilder: (context) => _Dizilis.values
              .map(
                (d) => PopupMenuItem<_Dizilis>(
                  value: d,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        d.etiket,
                        style: const TextStyle(
                          color: OnBirlikColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (d == aktifDizilis)
                        const Icon(
                          Icons.check,
                          size: 16,
                          color: OnBirlikColors.emeraldPrimary,
                        ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: OnBirlikColors.inputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: OnBirlikColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.grid_view_rounded,
                  size: 16,
                  color: OnBirlikColors.emeraldPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  aktifDizilis.etiket,
                  style: const TextStyle(
                    color: OnBirlikColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: OnBirlikColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.benimTakim(widget.ligId),
      builder: (context, takimSnap) {
        final takimDizilis = takimSnap.data?.data()?['dizilis']?.toString();

        return StreamBuilder<LigBelgesi>(
          stream: LigServisi.kullaniciProfiliStream(),
          builder: (context, profilSnap) {
            final profilDizilis =
                profilSnap.data?.data()?['seciliDizilis']?.toString();

            final _Dizilis seciliDizilis = _yerelSecim ??
                _Dizilis.etiketIleBul(takimDizilis) ??
                _Dizilis.etiketIleBul(profilDizilis) ??
                _Dizilis.dortDortIki;

            return Scaffold(
              backgroundColor: OnBirlikColors.bgDark,
              appBar: AppBar(
                backgroundColor: OnBirlikColors.bgDark,
                foregroundColor: OnBirlikColors.textPrimary,
                elevation: 0,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'KALICI KADRO & SAĞLIK',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: OnBirlikColors.emeraldPrimary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'Kadro & Taktik (${seciliDizilis.etiket})',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                actions: [_dizilisSeciciButon(seciliDizilis)],
              ),
              body: StreamBuilder<LigSorgusu>(
                stream: LigServisi.benimOyuncularim(widget.ligId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      widget.ligId.trim().isNotEmpty) {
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
                        style: const TextStyle(
                          color: OnBirlikColors.textSecondary,
                        ),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  if (!_baslangicKadroKontrolEdildi &&
                      snapshot.connectionState == ConnectionState.active &&
                      docs.isEmpty) {
                    _baslangicKadroKontrolEdildi = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        LigServisi.dizilisKaydetVeKadroHazirla(
                          ligId: widget.ligId,
                          dizilis: seciliDizilis.etiket,
                          kadroBosIseOnBirVer: true,
                        );
                      }
                    });
                  }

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
                      fiyatVal =
                          double.tryParse(data['fiyat'].toString()) ?? 0.0;
                    }

                    final int gucVal = oyuncuGucu(data).clamp(1, 100);

                    final int kondisyonVal = (data['kondisyon'] is num)
                        ? (data['kondisyon'] as num).toInt().clamp(0, 100)
                        : 100;

                    final int sakatMacVal = (data['sakatMacSayisi'] is num)
                        ? (data['sakatMacSayisi'] as num).toInt().clamp(0, 30)
                        : 0;

                    final oyuncu = Oyuncu(
                      id: doc.id,
                      ad: (data['ad'] ?? '').toString(),
                      soyad: (data['soyad'] ?? '').toString(),
                      mevki: mevkiEnum,
                      yas: (data['yas'] is num)
                          ? (data['yas'] as num).toInt()
                          : 20,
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
                      kondisyon: kondisyonVal,
                      sakatMacSayisi: sakatMacVal,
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

                  final Map<String, Oyuncu?> kadro =
                      _bosKadroOlustur(seciliDizilis);
                  final tumOyuncular = tumKartlar.map((k) => k.oyuncu).toList();
                  for (final oyuncu in ilkOnbir(tumOyuncular)) {
                    _mevkiyeYerlestir(kadro, oyuncu, seciliDizilis.slotlar);
                  }

                  final double toplamDeger = tumKartlar.fold<double>(
                    0.0,
                    (toplam, item) => toplam + item.oyuncu.fiyat,
                  );
                  final double toplamMaas = tumKartlar.fold<double>(
                    0.0,
                    (toplam, item) => toplam + Ekonomi.maas(item.guc),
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
                              vertical: 12,
                              horizontal: 14,
                            ),
                            decoration: BoxDecoration(
                              color: OnBirlikColors.inputFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: OnBirlikColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _ozetSutun(
                                  baslik: 'KADRO LİMİTİ',
                                  deger:
                                      '${tumKartlar.length}/${LigServisi.kadroSiniri}',
                                  renk: OnBirlikColors.goldAccent,
                                ),
                                _ozetSutun(
                                  baslik: 'KADRO DEĞERİ',
                                  deger:
                                      '${toplamDeger.toStringAsFixed(1)} Birlik',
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

                        // 2. SAHA DİZİLİŞİ
                        SahaGorunumu(
                          key: ValueKey(seciliDizilis.etiket),
                          dizilis: seciliDizilis.etiket,
                          kadro: kadro,
                        ),

                        // 3. OYUNCU KARTLARI LİSTESİ (SAĞLIK, GELİŞTİR, SAT)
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
                              border: Border.all(
                                color: OnBirlikColors.borderSubtle,
                              ),
                            ),
                            child: const Text(
                              'Kadronuzda henüz oyuncu bulunmuyor. Mağaza sekmesinden transfer yapabilirsin.',
                              style: TextStyle(
                                color: OnBirlikColors.textSecondary,
                              ),
                            ),
                          )
                        else
                          ...tumKartlar.map(
                            (item) => _OyuncuKartiWidget(
                              item: item,
                              onSat: () => _islemYap(
                                context,
                                () => LigServisi.oyuncuSat(
                                  ligId: widget.ligId,
                                  oyuncuId: item.docId,
                                ),
                                '${item.oyuncu.tamAd} satıldı.',
                              ),
                              onGelistir: () => _islemYap(
                                context,
                                () => LigServisi.oyuncuGelistir(
                                  ligId: widget.ligId,
                                  oyuncuId: item.docId,
                                ),
                                '${item.oyuncu.tamAd} +1 güç kazandı.',
                              ),
                              onSaglik: () => _islemYap(
                                context,
                                () => LigServisi.oyuncuSaglikYenile(
                                  ligId: widget.ligId,
                                  oyuncuId: item.docId,
                                  tedaviMi: item.sakatMacSayisi > 0,
                                ),
                                '${item.oyuncu.tamAd} tam forma döndü.',
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _islemYap(
    BuildContext context,
    Future<void> Function() islem,
    String basariMesaji,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await islem();
      messenger.showSnackBar(SnackBar(content: Text(basariMesaji)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: Colors.red[700]),
      );
    }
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
  final Future<void> Function() onSat;
  final Future<void> Function() onGelistir;
  final Future<void> Function() onSaglik;

  const _OyuncuKartiWidget({
    required this.item,
    required this.onSat,
    required this.onGelistir,
    required this.onSaglik,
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

  @override
  Widget build(BuildContext context) {
    final mevkiStr = _mevkiEtiket(item.oyuncu.mevki);
    final renk = _mevkiRenk(item.oyuncu.mevki);
    final maas = Ekonomi.maas(item.guc);
    final gelistirUcreti = Ekonomi.gelistirmeMaliyeti(item.guc);
    final satisUcreti = Ekonomi.satisDegeri(item.oyuncu.fiyat);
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                sakatMi
                    ? 'Sakatlık: ${item.sakatMacSayisi} maç oynayamaz'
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
                sakatMi
                    ? 'İLK 11 DIŞI'
                    : item.kondisyon < 70
                        ? 'YORGUN • SAKATLIK RİSKİ'
                        : 'FORMDA',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: sakatMi
                      ? const Color(0xFFF87171)
                      : item.kondisyon < 70
                          ? OnBirlikColors.goldAccent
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
                  onPressed: maxGucMu ? null : onGelistir,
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
                  onPressed: onSaglik,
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
                onPressed: onSat,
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