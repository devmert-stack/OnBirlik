import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../canli_mac_ekrani.dart';
import '../kadro_ekrani.dart';
import '../lig_servisi.dart';
import '../mac_simulatoru.dart';
import '../theme/onbirlik_theme.dart';
import '../widgets/hesap_menusu.dart';
import '../widgets/menajer_durum_karti.dart';
import 'global_ligler_sayfasi.dart';
import 'lig_detay/lig_detay_sayfasi.dart';
import 'magaza_sayfasi.dart';
import 'takim_performans_sayfasi.dart';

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
                        CanliMenajerDurumKarti(aktifLigId: aktifLigId),
                        const SizedBox(height: 18),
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
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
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
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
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
        border: Border(top: BorderSide(color: OnBirlikColors.borderSubtle)),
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