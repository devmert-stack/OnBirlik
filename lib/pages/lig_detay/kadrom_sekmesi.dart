import 'package:flutter/material.dart';

import '../../ekonomi.dart';
import '../../kadro_ekrani.dart';
import '../../lig_servisi.dart';
import '../../oyuncu_uretici.dart' show oyuncuGucu;
import '../../theme/onbirlik_theme.dart';

class KadromSekmesi extends StatelessWidget {
  final String ligId;

  const KadromSekmesi({super.key, required this.ligId});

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
                      '${((d['sakatMacSayisi'] as num?) ?? 0) > 0 ? 'Sakat: ${d['sakatMacSayisi']} maç' : 'Kondisyon: %${d['kondisyon'] ?? 100}'}',
                    ),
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