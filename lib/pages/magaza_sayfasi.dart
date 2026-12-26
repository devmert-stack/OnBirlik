import 'package:flutter/material.dart';

import '../ekonomi.dart';
import '../lig_servisi.dart';
import '../oyuncu_uretici.dart' show oyuncuGucu;
import '../theme/onbirlik_theme.dart';
import '../widgets/menajer_durum_karti.dart';
import '../widgets/reklam_butonu.dart';

/// Mağaza sayfası (Sadece yeni oyuncu transfer pazarı)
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
            child: CanliMenajerDurumKarti(aktifLigId: widget.aktifLigId),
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
          child: StreamBuilder<LigBelgesi>(
            stream: LigServisi.kullaniciProfiliStream(),
            builder: (context, profilSnap) {
              final bakiye =
                  (profilSnap.data?.data()?['birlik'] as num?)?.toDouble() ??
                      LigServisi.baslangicButcesi;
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