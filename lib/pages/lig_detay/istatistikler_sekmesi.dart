import 'package:flutter/material.dart';

import '../../lig_servisi.dart';
import '../../theme/onbirlik_theme.dart';

class IstatistiklerSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const IstatistiklerSekmesi({
    super.key,
    required this.ligId,
    required this.ligData,
  });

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