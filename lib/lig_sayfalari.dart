import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'canli_mac_ekrani.dart';
import 'ekonomi.dart';
import 'kadro_ekrani.dart';
import 'lig_servisi.dart';
import 'mac_simulatoru.dart';
import 'oyuncu_uretici.dart' show oyuncuGucu;
import 'theme/onbirlik_theme.dart';
import 'widgets/hesap_menusu.dart';
import 'widgets/reklam_butonu.dart';

/// Giriş sonrası ana sayfa: Stadyum temalı Liglerim ekranı
class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  int _seciliSekme = 0;

  String _selamlamaMetni() {
    final saat = DateTime.now().hour;
    if (saat >= 6 && saat < 12) return 'GÜNAYDIN';
    if (saat >= 12 && saat < 18) return 'İYİ GÜNLER';
    return 'İYİ AKŞAMLAR';
  }

  String _kullaniciAdi(User? user) {
    final display = user?.displayName?.trim() ?? '';
    if (display.isNotEmpty) return display.toUpperCase();
    final email = user?.email ?? '';
    if (email.contains('@')) {
      return email.split('@').first.toUpperCase();
    }
    return 'MENAJER';
  }

  String _basHarfler(String isim) {
    final parcalar = isim
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parcalar.isEmpty) return 'OB';
    if (parcalar.length == 1) {
      return parcalar.first.length >= 2
          ? parcalar.first.substring(0, 2).toUpperCase()
          : parcalar.first.toUpperCase();
    }
    return '${parcalar[0][0]}${parcalar[1][0]}'.toUpperCase();
  }

  Color _ligRozetRengi(int index) {
    const renkler = [
      Color(0xFF0E3B2B),
      Color(0xFF172B4D),
      Color(0xFF421C22),
      Color(0xFF2D234A),
    ];
    return renkler[index % renkler.length];
  }

  Color _ligRozetYaziRengi(int index) {
    const renkler = [
      Color(0xFF34D399),
      Color(0xFF60A5FA),
      Color(0xFFF87171),
      Color(0xFFA78BFA),
    ];
    return renkler[index % renkler.length];
  }

  bool _aktifGlobalLigVarMi(List<LigBelgesi> docs) {
    return docs.any((d) {
      final data = d.data() ?? {};
      final isGlobal = data['isGlobal'] == true;
      final durum = (data['durum'] ?? 'kurulum').toString();
      return isGlobal && durum != 'bitti';
    });
  }

  bool _aktifArkadasLigiVarMi(List<LigBelgesi> docs) {
    return docs.any((d) {
      final data = d.data() ?? {};
      final isGlobal = data['isGlobal'] == true;
      final durum = (data['durum'] ?? 'kurulum').toString();
      return !isGlobal && durum != 'bitti';
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid ?? '';
    final ad = _kullaniciAdi(user);
    final basHarf = _basHarfler(ad);

    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      body: SafeArea(
        child: StreamBuilder<LigSorgusu>(
          stream: LigServisi.benimLigler(),
          builder: (context, snapshot) {
            final docs = snapshot.data?.docs ?? [];
            LigBelgesi? ilkLig;
            for (final doc in docs) {
              final d = doc.data();
              if (d['durum'] != 'bitti') {
                ilkLig = doc;
                break;
              }
            }
            ilkLig ??= docs.isNotEmpty ? docs.first : null;
            final ilkLigData = ilkLig?.data();

            final String? aktifLigId = ilkLig?.id;
            final uyelerMap = Map<String, dynamic>.from(
              (ilkLigData?['uyeler'] as Map?) ?? {},
            );
            final benimTakimAdi = uyelerMap[uid]?.toString() ?? 'Takımın';

            final bool globalDolu = _aktifGlobalLigVarMi(docs);
            final bool arkadasDolu = _aktifArkadasLigiVarMi(docs);

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. ÜST BAŞLIK
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_selamlamaMetni()}, $ad',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: OnBirlikColors.emeraldPrimary,
                                      letterSpacing: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Liglerim',
                                    style: TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: OnBirlikColors.textPrimary,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (globalDolu) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Zaten aktif bir Global Ligin var. Sezon bitmeden yeni bir Global Lige katılamazsın.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const GlobalLiglerSayfasi(),
                                  ),
                                );
                              },
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: OnBirlikColors.inputFill,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: OnBirlikColors.borderSubtle,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.public,
                                  color: OnBirlikColors.textPrimary,
                                  size: 21,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () => hesapMenusuAc(context),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF13221C),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: OnBirlikColors.goldAccent
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    basHarf,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: OnBirlikColors.goldAccent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // 2. MENAJER CÜZDAN, KADRO VE MAAŞ GÜVENCESİ KARTI
                        _CanliMenajerDurumKarti(aktifLigId: aktifLigId),

                        const SizedBox(height: 18),

                        // 3. HAFTANIN MAÇI BEKLENİYOR KARTI
                        _HaftaninMaciBolumu(
                          ligId: aktifLigId,
                          ligData: ilkLigData,
                          uid: uid,
                          takimAdi: benimTakimAdi,
                          takimKisaltma: _basHarfler(benimTakimAdi),
                          onTap: () {
                            if (aktifLigId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LigDetaySayfasi(
                                    ligId: aktifLigId,
                                    baslangicSekmesi: 3,
                                  ),
                                ),
                              );
                            } else {
                              _kodaKatilDialog(context);
                            }
                          },
                        ),

                        const SizedBox(height: 24),

                        // 4. AKTİF LİGLER BAŞLIK
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'AKTİF LİGLER',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: OnBirlikColors.emeraldPrimary,
                                      letterSpacing: 1.3,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Rekabet devam ediyor',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: OnBirlikColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (globalDolu) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Zaten aktif bir Global Ligin var. Sezon bitmeden yeni bir Global Lige katılamazsın.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const GlobalLiglerSayfasi(),
                                  ),
                                );
                              },
                              child: const Padding(
                                padding: EdgeInsets.only(bottom: 2),
                                child: Text(
                                  'Global Ligler',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: OnBirlikColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // LİG KARTLARI
                        if (snapshot.connectionState == ConnectionState.waiting)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: OnBirlikColors.emeraldPrimary,
                              ),
                            ),
                          )
                        else if (docs.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: OnBirlikColors.inputFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: OnBirlikColors.borderSubtle,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Şu an herhangi bir ligde değilsiniz.',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: OnBirlikColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Davet koduyla bir arkadaş ligine katılabilir, Global Liglere girebilir veya kendi ligini kurabilirsin.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: OnBirlikColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GestureDetector(
                                  onTap: () => _kodaKatilDialog(context),
                                  child: const Text(
                                    'Lige Katıl →',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: OnBirlikColors.emeraldPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...List.generate(docs.length, (index) {
                            final doc = docs[index];
                            final data = doc.data();
                            final ligAdi =
                                (data['ad'] ?? 'İsimsiz Lig').toString();
                            final durum =
                                (data['durum'] ?? 'kurulum').toString();
                            final isGlobal = data['isGlobal'] == true;
                            final hafta =
                                (data['aktifHafta'] as num?)?.toInt() ?? 1;
                            final uyeMap =
                                (data['uyeler'] as Map?)?.length ?? 1;
                            final rozetHarf = _basHarfler(ligAdi);
                            final turEtiketi =
                                isGlobal ? 'Global' : 'Arkadaş Ligi';

                            final altBilgi = durum == 'bitti'
                                ? '$uyeMap takım • Tamamlandı'
                                : durum == 'kurulum'
                                    ? '$uyeMap takım • Lobi ($turEtiketi)'
                                    : '$uyeMap takım • $hafta. Hafta';

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        LigDetaySayfasi(ligId: doc.id),
                                  ),
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: OnBirlikColors.inputFill,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: OnBirlikColors.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: _ligRozetRengi(index),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Center(
                                        child: Text(
                                          rozetHarf,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: _ligRozetYaziRengi(index),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ligAdi,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  OnBirlikColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.people_outline_rounded,
                                                size: 14,
                                                color: OnBirlikColors
                                                    .textSecondary,
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  altBilgi,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: OnBirlikColors
                                                        .textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          isGlobal ? 'GLOBAL' : 'ÖZEL',
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: OnBirlikColors.textSecondary,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: OnBirlikColors.textSecondary,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),

                        const SizedBox(height: 8),

                        // 5. YENİ BİR MÜCADELE KARTI (KESİKLİ ÇERÇEVE)
                        CustomPaint(
                          painter: _DashedBorderPainter(
                            color: OnBirlikColors.goldAccent
                                .withValues(alpha: 0.35),
                            radius: 20,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0B120F),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: OnBirlikColors.goldAccent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        color: OnBirlikColors.goldAccent,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Yeni bir mücadele',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  OnBirlikColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            (globalDolu && arkadasDolu)
                                                ? 'Global ve arkadaş ligi slotların dolu.'
                                                : 'Davet koduyla katıl veya kendi ligini kur.',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color:
                                                  OnBirlikColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: OutlinedButton(
                                          onPressed: arkadasDolu
                                              ? () {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Zaten aktif bir Arkadaş Ligin var. Sezon bitmeden yeni özel lige katılamazsın.',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              : () => _kodaKatilDialog(context),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                OnBirlikColors.textPrimary,
                                            backgroundColor:
                                                OnBirlikColors.inputFill,
                                            side: const BorderSide(
                                              color:
                                                  OnBirlikColors.borderSubtle,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: const Text(
                                            'Kodla Katıl',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: ElevatedButton(
                                          onPressed: (globalDolu && arkadasDolu)
                                              ? () {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Hem Global hem Arkadaş ligi slotun dolu. Mevcut lig bitmeden yeni lig kuramazsın.',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              : () => _ligKurDialog(
                                                    context,
                                                    globalDolu: globalDolu,
                                                    arkadasDolu: arkadasDolu,
                                                  ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                OnBirlikColors.emeraldPrimary,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: const Text(
                                            'Lig Kur',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 6. ALT NAVİGASYON BARI (UYARISIZ TÜM SAYFALARA GEÇİŞ)
                _AltNavigasyonBari(
                  seciliIndex: _seciliSekme,
                  onSecildi: (index) {
                    setState(() => _seciliSekme = index);
                    if (index == 0) return;

                    final Widget hedefSayfa = switch (index) {
                      1 => KadroEkrani(ligId: aktifLigId ?? ''),
                      2 => MagazaSayfasi(aktifLigId: aktifLigId),
                      3 => aktifLigId != null
                          ? LigDetaySayfasi(
                              ligId: aktifLigId,
                              baslangicSekmesi: 3,
                            )
                          : const CanliMacEkrani(
                              evSahibiAdi: 'Ev Sahibi',
                              deplasmanAdi: 'Deplasman',
                              tumOlaylar: [],
                            ),
                      _ => TakimPerformansSayfasi(
                          aktifLigId: aktifLigId,
                          takimAdi: benimTakimAdi,
                        ),
                    };

                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => hedefSayfa),
                    ).then((_) {
                      if (mounted) setState(() => _seciliSekme = 0);
                    });
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _ligKurDialog(
    BuildContext context, {
    required bool globalDolu,
    required bool arkadasDolu,
  }) {
    final ligAdCtrl = TextEditingController();
    final takimAdCtrl = TextEditingController();
    bool isGlobal = arkadasDolu && !globalDolu;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: OnBirlikColors.inputFill,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Yeni Lig Kur'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ligAdCtrl,
                  decoration: const InputDecoration(labelText: 'Lig Adı'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: takimAdCtrl,
                  decoration: const InputDecoration(labelText: 'Takım Adınız'),
                ),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      enabled: !arkadasDolu,
                      label: const Text('Özel Lig'),
                      icon: const Icon(Icons.lock_outline, size: 18),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      enabled: !globalDolu,
                      label: const Text('Global Lig'),
                      icon: const Icon(Icons.public, size: 18),
                    ),
                  ],
                  selected: {isGlobal},
                  onSelectionChanged: (secim) {
                    setDialogState(() {
                      isGlobal = secim.first;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  isGlobal
                      ? 'Herkese açık, en fazla ${LigServisi.maxUye} takımlı Global Lig başlatılır (aynı anda 1 aktif Global Lig).'
                      : 'Arkadaşlarınla 2–${LigServisi.maxUye} takımlı özel lig kurarsın (aynı anda 1 aktif Arkadaş Ligi).',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: OnBirlikColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('İptal')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: OnBirlikColors.emeraldPrimary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (ligAdCtrl.text.isEmpty || takimAdCtrl.text.isEmpty) return;
                  Navigator.pop(ctx);
                  try {
                    final id = await LigServisi.ligKur(
                      ligAdi: ligAdCtrl.text.trim(),
                      takimAdi: takimAdCtrl.text.trim(),
                      isGlobal: isGlobal,
                    );
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => LigDetaySayfasi(ligId: id)),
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
                child: const Text('Kur'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _kodaKatilDialog(BuildContext context) {
    final kodCtrl = TextEditingController();
    final takimAdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OnBirlikColors.inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Lige Katıl'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: kodCtrl,
              decoration:
                  const InputDecoration(labelText: '6 Haneli Davet Kodu'),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: takimAdCtrl,
              decoration: const InputDecoration(labelText: 'Takım Adınız'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OnBirlikColors.emeraldPrimary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (kodCtrl.text.isEmpty || takimAdCtrl.text.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final id = await LigServisi.ligeKatil(
                  kod: kodCtrl.text.trim(),
                  takimAdi: takimAdCtrl.text.trim(),
                );
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LigDetaySayfasi(ligId: id)),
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
            child: const Text('Katıl'),
          ),
        ],
      ),
    );
  }
}

/// ========================================================
/// TAKIM PERFORMANS & İSTATİSTİK SAYFASI (Lig Varken / Yokken)
/// ========================================================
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
                    .where((m) =>
                        m.oynandi && (m.evId == uid || m.depId == uid))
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
                      final kayitliMac =
                          (d['oynananMac'] as num?)?.toInt() ??
                              (d['macSayisi'] as num?)?.toInt();
                      final kayitliDakika =
                          (d['dakika'] as num?)?.toInt() ??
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
          // TAKIM GENEL PERFORMANS KARTI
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
                        'GALİBİYET', '$galibiyet', OnBirlikColors.emeraldPrimary),
                    _ozetKutusu(
                        'BERABERLİK', '$beraberlik', OnBirlikColors.goldAccent),
                    _ozetKutusu(
                        'MAĞLUBİYET', '$maglubiyet', const Color(0xFFF87171)),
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

/// ========================================================
/// CANLI MENAJER DURUM KARTI (Birlik + Kadro + Maaş)
/// ========================================================
class _CanliMenajerDurumKarti extends StatelessWidget {
  final String? aktifLigId;

  const _CanliMenajerDurumKarti({required this.aktifLigId});

  @override
  Widget build(BuildContext context) {
    if (aktifLigId == null) {
      return StreamBuilder<LigBelgesi>(
        stream: LigServisi.kullaniciProfiliStream(),
        builder: (context, profilSnap) {
          final bakiye =
              (profilSnap.data?.data()?['birlik'] as num?)?.toDouble() ??
                  LigServisi.baslangicButcesi;

          return StreamBuilder<LigSorgusu>(
            stream: LigServisi.benimOyuncularim(''),
            builder: (context, kadroSnap) {
              final oyuncular = kadroSnap.data?.docs ?? [];
              var toplamMaas = 0.0;
              for (final doc in oyuncular) {
                toplamMaas += Ekonomi.maas(oyuncuGucu(doc.data()));
              }

              return _MenajerDurumKarti(
                birlikBakiye: bakiye,
                kadroSayisi: oyuncular.length,
                macBasiMaas: toplamMaas,
              );
            },
          );
        },
      );
    }

    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.benimTakim(aktifLigId!),
      builder: (context, takimSnap) {
        final bakiye =
            (takimSnap.data?.data()?['butce'] as num?)?.toDouble() ?? 0.0;

        return StreamBuilder<LigSorgusu>(
          stream: LigServisi.benimOyuncularim(aktifLigId!),
          builder: (context, kadroSnap) {
            final oyuncular = kadroSnap.data?.docs ?? [];
            var toplamMaas = 0.0;
            for (final doc in oyuncular) {
              toplamMaas += Ekonomi.maas(oyuncuGucu(doc.data()));
            }

            return _MenajerDurumKarti(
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

class _MenajerDurumKarti extends StatelessWidget {
  final double birlikBakiye;
  final int kadroSayisi;
  final double macBasiMaas;

  const _MenajerDurumKarti({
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
          // 1. BİRLİK BAKİYE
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

          Container(
            width: 1,
            height: 28,
            color: OnBirlikColors.borderSubtle,
          ),

          // 2. KADRO SAYISI
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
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

          Container(
            width: 1,
            height: 28,
            color: OnBirlikColors.borderSubtle,
          ),

          // 3. MAAŞ GÜVENCESİ (KAÇ MAÇ YETER)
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

/// Ligdeki sıradaki maçı bulup kartta gösterir.
class _HaftaninMaciBolumu extends StatelessWidget {
  final String? ligId;
  final Map<String, dynamic>? ligData;
  final String uid;
  final String takimAdi;
  final String takimKisaltma;
  final VoidCallback onTap;

  const _HaftaninMaciBolumu({
    required this.ligId,
    required this.ligData,
    required this.uid,
    required this.takimAdi,
    required this.takimKisaltma,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (ligId == null) {
      return _HaftaninMaciKarti(
        baslik: 'LİG DURUMU',
        sagBaslik: 'LİG YOK',
        takimAdi: 'Ligde Değilsin',
        takimKisaltma: 'OB',
        rakipAdi: 'Rakip Takım',
        rakipKisaltma: '?',
        durumMetni: 'Lige Katıl',
        altMetin: 'Şu an herhangi bir ligde değilsiniz',
        butonMetni: 'Lige Katıl',
        onTap: onTap,
      );
    }

    final durum = (ligData?['durum'] ?? 'kurulum').toString();

    return StreamBuilder<List<Mac>>(
      stream: LigServisi.maclar(ligId!),
      builder: (context, snapshot) {
        final siradaki = (snapshot.data ?? <Mac>[])
            .where((m) => !m.oynandi && (m.evId == uid || m.depId == uid))
            .firstOrNull;
        final rakip = siradaki == null
            ? null
            : (siradaki.evId == uid ? siradaki.depAd : siradaki.evAd);

        final (baslik, sagBaslik, durumMetni, altMetin) = switch (durum) {
          'kurulum' => (
              'LİG LOBİSİ',
              'SEZON BAŞLAMADI',
              'Bekleniyor',
              'Kadronu kur, sezonun başlamasını bekle',
            ),
          'bitti' => (
              'SEZON SONU',
              'TAMAMLANDI',
              'Bitti',
              'Puan tablosunu görmek için dokun',
            ),
          _ => (
              'SIRADAKİ MAÇ',
              siradaki == null ? '' : '${siradaki.hafta}. HAFTA',
              siradaki == null ? 'Bay' : 'Henüz oynanmadı',
              'Fikstür için dokun',
            ),
        };

        return _HaftaninMaciKarti(
          baslik: baslik,
          sagBaslik: sagBaslik,
          takimAdi: takimAdi,
          takimKisaltma: takimKisaltma,
          rakipAdi: rakip ?? 'Rakip yok',
          rakipKisaltma:
              rakip == null || rakip.isEmpty ? '?' : rakip[0].toUpperCase(),
          durumMetni: durumMetni,
          altMetin: altMetin,
          butonMetni: 'Lige Git',
          onTap: onTap,
        );
      },
    );
  }
}

class _HaftaninMaciKarti extends StatelessWidget {
  final String baslik;
  final String sagBaslik;
  final String takimAdi;
  final String takimKisaltma;
  final String rakipAdi;
  final String rakipKisaltma;
  final String durumMetni;
  final String altMetin;
  final String butonMetni;
  final VoidCallback onTap;

  const _HaftaninMaciKarti({
    required this.baslik,
    required this.sagBaslik,
    required this.takimAdi,
    required this.takimKisaltma,
    required this.rakipAdi,
    required this.rakipKisaltma,
    required this.durumMetni,
    required this.altMetin,
    required this.butonMetni,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: OnBirlikColors.emeraldPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      baslik,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.emeraldPrimary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                Text(
                  sagBaslik,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: OnBirlikColors.textSecondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _TakimRozeti(
                  kisaltma: takimKisaltma,
                  isim: takimAdi,
                  renk: OnBirlikColors.emeraldPrimary,
                ),
                Column(
                  children: [
                    const Text(
                      'VS',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: OnBirlikColors.textPrimary,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: OnBirlikColors.emeraldPrimary
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        durumMetni,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: OnBirlikColors.emeraldPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                _TakimRozeti(
                  kisaltma: rakipKisaltma,
                  isim: rakipAdi,
                  renk: OnBirlikColors.goldAccent,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.08),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    altMetin,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: OnBirlikColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Text(
                      butonMetni,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: OnBirlikColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: OnBirlikColors.textPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TakimRozeti extends StatelessWidget {
  final String kisaltma;
  final String isim;
  final Color renk;

  const _TakimRozeti({
    required this.kisaltma,
    required this.isim,
    required this.renk,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  renk.withValues(alpha: 0.85),
                  renk.withValues(alpha: 0.35),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Center(
              child: Text(
                kisaltma,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isim,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: OnBirlikColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AltNavigasyonBari extends StatelessWidget {
  final int seciliIndex;
  final ValueChanged<int> onSecildi;

  const _AltNavigasyonBari({
    required this.seciliIndex,
    required this.onSecildi,
  });

  @override
  Widget build(BuildContext context) {
    final ogeler = [
      (Icons.home_outlined, Icons.home_rounded, 'Ligler'),
      (Icons.checkroom_outlined, Icons.checkroom_rounded, 'Kadro'),
      (Icons.storefront_outlined, Icons.storefront_rounded, 'Mağaza'),
      (Icons.sports_soccer_outlined, Icons.sports_soccer_rounded, 'Canlı'),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'İstatistik'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0A110E),
        border: Border(
          top: BorderSide(color: OnBirlikColors.borderSubtle),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(ogeler.length, (i) {
          final (ikonPasif, ikonAktif, etiket) = ogeler[i];
          final aktif = seciliIndex == i;
          final renk = aktif
              ? OnBirlikColors.emeraldPrimary
              : OnBirlikColors.textSecondary;

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSecildi(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(aktif ? ikonAktif : ikonPasif, color: renk, size: 22),
                  const SizedBox(height: 4),
                  Text(
                    etiket,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                      color: renk,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0.0, metric.length)),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// ========================================================
/// MAĞAZA SAYFASI (Sadece Yeni Oyuncu Transfer Pazarı)
/// ========================================================
class MagazaSayfasi extends StatefulWidget {
  final String? aktifLigId;

  const MagazaSayfasi({super.key, required this.aktifLigId});

  @override
  State<MagazaSayfasi> createState() => _MagazaSayfasiState();
}

class _MagazaSayfasiState extends State<MagazaSayfasi> {
  String _seciliMevki = 'TÜMÜ';

  int _mevkiOncelik(String mevki) {
    final m = mevki.toLowerCase().trim();
    if (m.contains('kaleci') || m == 'kl') return 1;
    if (m.contains('defans') || m == 'def') return 2;
    if (m.contains('orta') || m == 'os') return 3;
    if (m.contains('forvet') || m == 'for' || m == 'fwt') return 4;
    return 5;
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

  Color _mevkiRenk(String mevki) {
    switch (_mevkiOncelik(mevki)) {
      case 1:
        return Colors.amber.shade500;
      case 2:
        return Colors.blue.shade400;
      case 3:
        return OnBirlikColors.emeraldPrimary;
      case 4:
        return Colors.red.shade400;
      default:
        return OnBirlikColors.textSecondary;
    }
  }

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
              'TRANSFER PAZARI',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: OnBirlikColors.emeraldPrimary,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Mağaza',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: OnBirlikColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: _CanliMenajerDurumKarti(aktifLigId: widget.aktifLigId),
          ),
          if (widget.aktifLigId != null && widget.aktifLigId!.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ReklamButonu(ligId: widget.aktifLigId!),
            ),
          Expanded(
            child: _transferSekmesi(context),
          ),
        ],
      ),
    );
  }

  Widget _transferSekmesi(BuildContext context) {
    final mevkiler = ['TÜMÜ', 'KL', 'DEF', 'OS', 'FOR'];
    final ligId = widget.aktifLigId ?? '';
    final ligYok = ligId.trim().isEmpty;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: mevkiler.map((m) {
              final secili = _seciliMevki == m;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(m),
                  selected: secili,
                  selectedColor: OnBirlikColors.emeraldPrimary,
                  backgroundColor: OnBirlikColors.inputFill,
                  labelStyle: TextStyle(
                    color: secili ? Colors.white : OnBirlikColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: secili
                        ? OnBirlikColors.emeraldPrimary
                        : OnBirlikColors.borderSubtle,
                  ),
                  onSelected: (_) => setState(() => _seciliMevki = m),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: ligYok
              ? StreamBuilder<LigBelgesi>(
                  stream: LigServisi.kullaniciProfiliStream(),
                  builder: (context, profilSnap) {
                    final bakiye = (profilSnap.data?.data()?['birlik'] as num?)
                            ?.toDouble() ??
                        LigServisi.baslangicButcesi;
                    return _pazarListesi(
                      context: context,
                      ligId: '',
                      bakiye: bakiye,
                    );
                  },
                )
              : StreamBuilder<LigBelgesi>(
                  stream: LigServisi.benimTakim(ligId),
                  builder: (context, takimSnap) {
                    final bakiye = (takimSnap.data?.data()?['butce'] as num?)
                            ?.toDouble() ??
                        0.0;
                    return _pazarListesi(
                      context: context,
                      ligId: ligId,
                      bakiye: bakiye,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _pazarListesi({
    required BuildContext context,
    required String ligId,
    required double bakiye,
  }) {
    return StreamBuilder<LigSorgusu>(
      stream: LigServisi.benimOyuncularim(ligId),
      builder: (context, kadroSnap) {
        final kadroSayisi = kadroSnap.data?.docs.length ?? 0;
        final bool kadroDolu = kadroSayisi >= LigServisi.kadroSiniri;

        return StreamBuilder<LigSorgusu>(
          stream: LigServisi.oyuncular(ligId),
          builder: (context, pazarSnap) {
            if (!pazarSnap.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: OnBirlikColors.emeraldPrimary,
                ),
              );
            }

            var liste = pazarSnap.data!.docs
                .where((d) => d.data()['takimId'] == null)
                .toList();

            if (_seciliMevki != 'TÜMÜ') {
              liste = liste
                  .where((d) =>
                      _kisaMevki((d.data()['mevki'] ?? '').toString()) ==
                      _seciliMevki)
                  .toList();
            }

            if (liste.isEmpty) {
              return const Center(
                child: Text(
                  'Bu mevkide uygun oyuncu bulunamadı.',
                  style: TextStyle(color: OnBirlikColors.textSecondary),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: liste.length,
              itemBuilder: (context, i) {
                final doc = liste[i];
                final d = doc.data();
                final mevki = _kisaMevki((d['mevki'] ?? 'OS').toString());
                final renk = _mevkiRenk((d['mevki'] ?? 'OS').toString());
                final guc = oyuncuGucu(d);
                final fiyat = (d['fiyat'] as num?)?.toDouble() ?? 25.0;
                final maas = Ekonomi.maas(guc);
                final alabilir = !kadroDolu && bakiye >= fiyat;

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
                          color: renk.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            mevki,
                            style: TextStyle(
                              color: renk,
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
                              '${d['ad']} ${d['soyad']}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: OnBirlikColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _etiketChip(
                                  'GÜÇ $guc',
                                  OnBirlikColors.goldAccent,
                                ),
                                _etiketChip(
                                  '${fiyat.toStringAsFixed(1)} Birlik',
                                  OnBirlikColors.emeraldPrimary,
                                ),
                                _etiketChip(
                                  'Maaş: -${maas.toStringAsFixed(1)}/maç',
                                  OnBirlikColors.textSecondary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: alabilir
                              ? OnBirlikColors.emeraldPrimary
                              : Colors.grey.shade800,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: alabilir
                            ? () async {
                                try {
                                  await LigServisi.oyuncuAl(
                                    ligId: ligId,
                                    oyuncuId: doc.id,
                                  );
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                }
                              }
                            : null,
                        child: Text(kadroDolu ? 'Dolu' : 'Al'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _etiketChip(String metin, Color renk) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        metin,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: renk,
        ),
      ),
    );
  }
}

/// ========================================================
/// GLOBAL LİGLER KEŞFET SAYFASI (Kodsuz Katılım)
/// ========================================================
class GlobalLiglerSayfasi extends StatelessWidget {
  const GlobalLiglerSayfasi({super.key});

  void _takimAdiSorVeKatil(
      BuildContext context, String ligId, String ligAdi) {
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
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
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
        title: const Text('Global Ligler',
            style: TextStyle(fontWeight: FontWeight.bold)),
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
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () =>
                            _takimAdiSorVeKatil(context, doc.id, ligAdi),
                        child: const Text('Katıl',
                            style: TextStyle(fontWeight: FontWeight.bold)),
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

/// ========================================================
/// LİG DETAY SAYFASI (6 Sekmeli Yapı: + Ligden Çıkma)
/// ========================================================
class LigDetaySayfasi extends StatelessWidget {
  final String ligId;
  final int baslangicSekmesi;

  const LigDetaySayfasi({
    super.key,
    required this.ligId,
    this.baslangicSekmesi = 0,
  });

  void _ligdenCikOnayi(BuildContext context, String ligAdi) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: OnBirlikColors.inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Ligden Çık'),
        content: Text(
          '$ligAdi liginden ayrılmak istediğine emin misin? Ayrıldığında lig slotun tekrar açılır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await LigServisi.ligdenAyril(ligId);
                if (context.mounted && Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Hata: $e')),
                  );
                }
              }
            },
            child: const Text('Ligden Çık'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.lig(ligId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final ligDoc = snapshot.data;
        if (ligDoc == null || !ligDoc.exists || ligDoc.data() == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.canPop(context)) {
              Navigator.of(context).pop();
            }
          });
          return const Scaffold(body: Center(child: Text('Lig bulunamadı.')));
        }

        final ligData = ligDoc.data()!;
        final String ligAdi = ligData['ad'] ?? 'Lig';
        final String durum = ligData['durum'] ?? 'kurulum';
        final String davetKodu = ligData['davetKodu'] ?? '';
        final int aktifHafta = ligData['aktifHafta'] ?? 1;
        final int toplamHafta = ligData['toplamHafta'] ?? 1;

        final bool isKurulum = (durum == 'kurulum');
        final int tabSayisi = isKurulum ? 3 : 6;

        return DefaultTabController(
          key: ValueKey(isKurulum),
          length: tabSayisi,
          initialIndex:
              baslangicSekmesi < tabSayisi ? baslangicSekmesi : 0,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: OnBirlikColors.inputFill,
              foregroundColor: OnBirlikColors.textPrimary,
              elevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ligAdi,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    isKurulum
                        ? 'Lobi (Kod: $davetKodu)'
                        : 'Hafta: $aktifHafta / $toplamHafta',
                    style: const TextStyle(
                      fontSize: 12,
                      color: OnBirlikColors.textSecondary,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Ligden Çık',
                  icon: const Icon(
                    Icons.exit_to_app_rounded,
                    color: Color(0xFFF87171),
                  ),
                  onPressed: () => _ligdenCikOnayi(context, ligAdi),
                ),
              ],
              bottom: TabBar(
                isScrollable: true,
                labelColor: OnBirlikColors.emeraldPrimary,
                unselectedLabelColor: OnBirlikColors.textSecondary,
                indicatorColor: OnBirlikColors.emeraldPrimary,
                tabs: [
                  const Tab(icon: Icon(Icons.people), text: 'Lobi'),
                  const Tab(icon: Icon(Icons.storefront), text: 'Oyuncu Pazarı'),
                  const Tab(icon: Icon(Icons.shield), text: 'Kadrom'),
                  if (!isKurulum) ...[
                    const Tab(
                        icon: Icon(Icons.calendar_month), text: 'Fikstür & Maç'),
                    const Tab(
                        icon: Icon(Icons.leaderboard), text: 'Puan Tablosu'),
                    const Tab(
                        icon: Icon(Icons.emoji_events), text: 'İstatistikler'),
                  ],
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _LobiSekmesi(
                  ligId: ligId,
                  ligData: ligData,
                  onLigdenCik: () => _ligdenCikOnayi(context, ligAdi),
                ),
                _OyuncuPazariSekmesi(ligId: ligId, ligData: ligData),
                _KadromSekmesi(ligId: ligId),
                if (!isKurulum) ...[
                  _FiksturSekmesi(ligId: ligId, ligData: ligData),
                  _PuanTablosuSekmesi(ligId: ligId, ligData: ligData),
                  _IstatistiklerSekmesi(ligId: ligId, ligData: ligData),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ========================================================
/// 1. LOBİ SEKMESİ
/// ========================================================
class _LobiSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;
  final VoidCallback onLigdenCik;

  const _LobiSekmesi({
    required this.ligId,
    required this.ligData,
    required this.onLigdenCik,
  });

  @override
  Widget build(BuildContext context) {
    final davetKodu = ligData['davetKodu'] ?? '';
    final maxUye = ligData['maxUye'] ?? LigServisi.maxUye;
    final kurucuId = ligData['kurucuId'] ?? '';
    final durum = ligData['durum'] ?? 'kurulum';
    final suankiUid = FirebaseAuth.instance.currentUser?.uid;
    final bool benKurucuyum = (suankiUid == kurucuId);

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
              padding: const EdgeInsets.only(bottom: 10.0),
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
                  child: const Text('Sezonu Başlat & Fikstürü Kur',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFF87171),
                  side: BorderSide(
                    color: const Color(0xFFF87171).withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.exit_to_app_rounded, size: 19),
                label: const Text(
                  'Ligden Çık',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                onPressed: onLigdenCik,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ========================================================
/// 2. OYUNCU PAZARI SEKMESİ (Lig İçi Görünüm)
/// ========================================================
class _OyuncuPazariSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const _OyuncuPazariSekmesi({required this.ligId, required this.ligData});

  int _mevkiOncelik(String mevki) {
    final m = mevki.toLowerCase().trim();
    if (m.contains('kaleci') || m == 'kl') return 1;
    if (m.contains('defans') || m == 'def') return 2;
    if (m.contains('orta') || m == 'os') return 3;
    if (m.contains('forvet') || m == 'for' || m == 'fwt') return 4;
    return 5;
  }

  Color _mevkiRenk(String mevki) {
    final oncelik = _mevkiOncelik(mevki);
    switch (oncelik) {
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
    final oncelik = _mevkiOncelik(mevki);
    switch (oncelik) {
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
      stream: LigServisi.benimTakim(ligId),
      builder: (context, takimSnap) {
        final butce =
            (takimSnap.data?.data()?['butce'] as num?)?.toDouble() ?? 0.0;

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

/// ========================================================
/// 3. KADROM SEKMESİ
/// ========================================================
class _KadromSekmesi extends StatelessWidget {
  final String ligId;

  const _KadromSekmesi({required this.ligId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: StreamBuilder<LigBelgesi>(
              stream: LigServisi.benimTakim(ligId),
              builder: (context, takimSnap) {
                final dizilis =
                    (takimSnap.data?.data()?['dizilis'] ?? '4-4-2').toString();
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OnBirlikColors.emeraldPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.sports_soccer),
                  label: Text(
                    'Kadro Kartları & Saha ($dizilis)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => KadroEkrani(ligId: ligId),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<LigSorgusu>(
            stream: LigServisi.benimOyuncularim(ligId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;

              if (docs.isEmpty) {
                return const Center(
                    child: Text('Takımınızda henüz oyuncu yok.'));
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final d = doc.data();
                  final fiyat = (d['fiyat'] as num?)?.toDouble() ?? 0.0;
                  final guc = oyuncuGucu(d);
                  final maas = Ekonomi.maas(guc);

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          OnBirlikColors.emeraldPrimary.withValues(alpha: 0.16),
                      child: Text(
                        switch (d['mevki']) {
                          'kaleci' => 'KL',
                          'defans' => 'DEF',
                          'forvet' => 'FOR',
                          _ => 'OS',
                        },
                        style: const TextStyle(
                          color: OnBirlikColors.emeraldPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text('${d['ad']} ${d['soyad']} (Güç $guc)'),
                    subtitle: Text(
                        '${fiyat.toStringAsFixed(1)} Birlik • Maaş: ${maas.toStringAsFixed(1)}\n'
                        '${((d['sakatMacSayisi'] as num?) ?? 0) > 0 ? 'Sakat: ${d['sakatMacSayisi']} maç' : 'Kondisyon: %${d['kondisyon'] ?? 100}'}'),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Colors.redAccent),
                      tooltip:
                          'Sat +${Ekonomi.satisDegeri(fiyat).toStringAsFixed(1)}',
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await LigServisi.oyuncuSat(
                              ligId: ligId, oyuncuId: doc.id);
                        } catch (e) {
                          messenger
                              .showSnackBar(SnackBar(content: Text('$e')));
                        }
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// ========================================================
/// 4. FİKSTÜR & MAÇ SEKMESİ (Canlı Spiker Entegreli)
/// ========================================================
class _FiksturSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const _FiksturSekmesi({required this.ligId, required this.ligData});

  @override
  Widget build(BuildContext context) {
    final String durum = ligData['durum'] ?? 'kurulum';
    final String kurucuId = ligData['kurucuId'] ?? '';
    final String uid = FirebaseAuth.instance.currentUser!.uid;
    final bool benKurucuyum = (uid == kurucuId);
    final int aktifHafta = ligData['aktifHafta'] ?? 1;

    return StreamBuilder<List<Mac>>(
      stream: LigServisi.maclar(ligId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final maclar = snapshot.data!;

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (durum == 'devam_ediyor' && benKurucuyum) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: _BeklemeliButon(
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
                      width: 1.5),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.emoji_events,
                        color: OnBirlikColors.goldAccent, size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '🏆 Sezon Sona Erdi!\nPuan Tablosundan şampiyonu görebilirsiniz.',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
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
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('Ligi Sonlandır ve Sil',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      onPressed: () => _ligiSilOnayi(context, ligId),
                    ),
                  ),
                ),
            ],
            ...maclar.map((mac) {
              final buHaftaMi =
                  (mac.hafta == aktifHafta && durum == 'devam_ediyor');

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
                            Text('${mac.hafta}. Hafta',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            if (buHaftaMi)
                              const Text('Oynanacak Hafta',
                                  style: TextStyle(
                                      color: OnBirlikColors.emeraldPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12))
                            else if (mac.oynandi)
                              Row(
                                children: [
                                  const Text('Tamamlandı',
                                      style: TextStyle(
                                          color: OnBirlikColors.emeraldPrimary,
                                          fontSize: 12)),
                                  if (mac.olaylar.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.mic,
                                        size: 14,
                                        color: OnBirlikColors.textSecondary),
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
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: OnBirlikColors.bgDark,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: OnBirlikColors.borderSubtle),
                              ),
                              child: Text(
                                mac.oynandi
                                    ? '${mac.evGol} - ${mac.depGol}'
                                    : 'VS',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                mac.depAd,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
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
              onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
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
            child:
                const Text('Evet, Sil', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// ========================================================
/// 5. PUAN TABLOSU SEKMESİ
/// ========================================================
class _PuanTablosuSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const _PuanTablosuSekmesi({required this.ligId, required this.ligData});

  @override
  Widget build(BuildContext context) {
    final uyeler = Map<String, String>.from(
      (ligData['uyeler'] as Map?)
              ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
          {},
    );

    return StreamBuilder<List<Mac>>(
      stream: LigServisi.maclar(ligId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final maclar = snapshot.data!;
        final tablo = puanTablosuHesapla(uyeler, maclar);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 16,
              headingRowColor:
                  WidgetStateProperty.all(OnBirlikColors.inputFill),
              columns: const [
                DataColumn(
                    label: Text('Takım',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('O', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
                DataColumn(
                    label: Text('G', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
                DataColumn(
                    label: Text('B', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
                DataColumn(
                    label: Text('M', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
                DataColumn(
                    label:
                        Text('AV', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
                DataColumn(
                    label: Text('P', style: TextStyle(fontWeight: FontWeight.bold)),
                    numeric: true),
              ],
              rows: tablo.map((satir) {
                return DataRow(
                  cells: [
                    DataCell(Text(satir.takimAdi,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Text('${satir.oynanan}')),
                    DataCell(Text('${satir.galibiyet}')),
                    DataCell(Text('${satir.beraberlik}')),
                    DataCell(Text('${satir.maglubiyet}')),
                    DataCell(Text('${satir.averaj}')),
                    DataCell(Text('${satir.puan}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: OnBirlikColors.emeraldPrimary))),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}

/// ========================================================
/// 6. İSTATİSTİKLER SEKMESİ (Gol Krallığı & Kart Raporu)
/// ========================================================
class _IstatistiklerSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const _IstatistiklerSekmesi({required this.ligId, required this.ligData});

  int _intDeger(dynamic v) => (v as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    final uyeler = Map<String, String>.from(
      (ligData['uyeler'] as Map?)
              ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
          {},
    );

    return StreamBuilder<LigSorgusu>(
      stream: LigServisi.oyuncular(ligId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final tumDocs = snapshot.data!.docs;

        final golculer = tumDocs
            .where((d) => _intDeger(d.data()['gol']) > 0)
            .toList()
          ..sort((a, b) =>
              _intDeger(b.data()['gol']).compareTo(_intDeger(a.data()['gol'])));

        final kartlilar = tumDocs.where((d) {
          final sari = _intDeger(d.data()['sariKart']);
          final kirmizi = _intDeger(d.data()['kirmiziKart']);
          return sari > 0 || kirmizi > 0;
        }).toList()
          ..sort((a, b) {
            final kA = _intDeger(a.data()['kirmiziKart']);
            final kB = _intDeger(b.data()['kirmiziKart']);
            if (kB != kA) return kB.compareTo(kA);
            final sA = _intDeger(a.data()['sariKart']);
            final sB = _intDeger(b.data()['sariKart']);
            return sB.compareTo(sA);
          });

        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(
                labelColor: OnBirlikColors.emeraldPrimary,
                unselectedLabelColor: OnBirlikColors.textSecondary,
                indicatorColor: OnBirlikColors.emeraldPrimary,
                tabs: [
                  Tab(icon: Icon(Icons.sports_soccer), text: 'Gol Krallığı'),
                  Tab(icon: Icon(Icons.style), text: 'Kart Raporu'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    golculer.isEmpty
                        ? const Center(child: Text('Henüz gol atılmadı.'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: golculer.length,
                            itemBuilder: (context, index) {
                              final d = golculer[index].data();
                              final int golSayisi = _intDeger(d['gol']);
                              final takimId = d['takimId']?.toString() ?? '';
                              final takimAdi =
                                  uyeler[takimId] ?? 'Serbest Oyuncu';

                              return Card(
                                color: OnBirlikColors.inputFill,
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: index == 0
                                        ? OnBirlikColors.goldAccent
                                        : OnBirlikColors.emeraldPrimary,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(
                                    '${d['ad']} ${d['soyad']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(takimAdi),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: OnBirlikColors.emeraldPrimary
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '⚽ $golSayisi',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: OnBirlikColors.emeraldPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                    kartlilar.isEmpty
                        ? const Center(child: Text('Henüz kart gösterilmedi.'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: kartlilar.length,
                            itemBuilder: (context, index) {
                              final d = kartlilar[index].data();
                              final int sari = _intDeger(d['sariKart']);
                              final int kirmizi = _intDeger(d['kirmiziKart']);
                              final takimId = d['takimId']?.toString() ?? '';
                              final takimAdi =
                                  uyeler[takimId] ?? 'Serbest Oyuncu';

                              return Card(
                                color: OnBirlikColors.inputFill,
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                    '${d['ad']} ${d['soyad']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(takimAdi),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _kartRozeti(Colors.amber, sari),
                                      const SizedBox(width: 8),
                                      _kartRozeti(Colors.red, kirmizi),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _kartRozeti(Color renk, int adet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: renk),
      ),
      child: Row(
        children: [
          Container(width: 10, height: 14, color: renk),
          const SizedBox(width: 6),
          Text('$adet', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// İşlem bitene kadar ikinci kez basılamayan buton.
class _BeklemeliButon extends StatefulWidget {
  final IconData ikon;
  final String etiket;
  final Future<void> Function() onPressed;

  const _BeklemeliButon({
    required this.ikon,
    required this.etiket,
    required this.onPressed,
  });

  @override
  State<_BeklemeliButon> createState() => _BeklemeliButonState();
}

class _BeklemeliButonState extends State<_BeklemeliButon> {
  bool _calisiyor = false;

  Future<void> _calistir() async {
    setState(() => _calisiyor = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: OnBirlikColors.emeraldPrimary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      icon: _calisiyor
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(widget.ikon),
      label: Text(
        widget.etiket,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onPressed: _calisiyor ? null : _calistir,
    );
  }
}