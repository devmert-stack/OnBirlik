import 'package:flutter/material.dart';

import '../../canli_mac_ekrani.dart';
import '../../kadro_ekrani.dart';
import '../../lig_servisi.dart';
import '../../theme/onbirlik_theme.dart';
import '../magaza_sayfasi.dart';
import '../takim_performans_sayfasi.dart';
import 'fikstur_sekmesi.dart';
import 'istatistikler_sekmesi.dart';
import 'kadrom_sekmesi.dart';
import 'lobi_sekmesi.dart';
import 'oyuncu_pazari_sekmesi.dart';
import 'puan_tablosu_sekmesi.dart';

class LigDetaySayfasi extends StatefulWidget {
  final String ligId;
  final int baslangicSekmesi;

  const LigDetaySayfasi({
    super.key,
    required this.ligId,
    this.baslangicSekmesi = 0,
  });

  @override
  State<LigDetaySayfasi> createState() => _LigDetaySayfasiState();
}

class _LigDetaySayfasiState extends State<LigDetaySayfasi> {
  late int _seciliSekme;

  @override
  void initState() {
    super.initState();
    _seciliSekme = widget.baslangicSekmesi;
  }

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
                await LigServisi.ligdenAyril(widget.ligId);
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

  void _anaMenuGit(BuildContext context, int index, String takimAdi) {
    if (index == 0) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final Widget hedefSayfa = switch (index) {
      1 => KadroEkrani(ligId: widget.ligId),
      2 => MagazaSayfasi(aktifLigId: widget.ligId),
      3 => const CanliMacEkrani(
          evSahibiAdi: 'Ev Sahibi',
          deplasmanAdi: 'Deplasman',
          tumOlaylar: [],
        ),
      _ => TakimPerformansSayfasi(
          aktifLigId: widget.ligId,
          takimAdi: takimAdi,
        ),
    };

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => hedefSayfa),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LigBelgesi>(
      stream: LigServisi.lig(widget.ligId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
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

        final uyeler =
            Map<String, dynamic>.from((ligData['uyeler'] as Map?) ?? {});
        final benimTakimAdi = uyeler.values.isNotEmpty
            ? uyeler.values.first.toString()
            : 'Takımın';

        final sayfalar = <Widget>[
          LobiSekmesi(ligId: widget.ligId, ligData: ligData),
          OyuncuPazariSekmesi(ligId: widget.ligId, ligData: ligData),
          KadromSekmesi(ligId: widget.ligId),
          FiksturSekmesi(ligId: widget.ligId, ligData: ligData),
          PuanTablosuSekmesi(ligId: widget.ligId, ligData: ligData),
          IstatistiklerSekmesi(ligId: widget.ligId, ligData: ligData),
        ];

        final aktifIndex = _seciliSekme < sayfalar.length ? _seciliSekme : 0;

        return Scaffold(
          backgroundColor: OnBirlikColors.bgDark,
          appBar: AppBar(
            backgroundColor: OnBirlikColors.inputFill,
            foregroundColor: OnBirlikColors.textPrimary,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ligAdi,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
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
          ),
          body: IndexedStack(
            index: aktifIndex,
            children: sayfalar,
          ),
          bottomNavigationBar: _AnaSayfaAltBari(
            seciliIndex: 0,
            onSecildi: (index) => _anaMenuGit(context, index, benimTakimAdi),
          ),
        );
      },
    );
  }
}

class _AnaSayfaAltBari extends StatelessWidget {
  final int seciliIndex;
  final ValueChanged<int> onSecildi;

  const _AnaSayfaAltBari({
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
      child: SafeArea(
        top: false,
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
      ),
    );
  }
}