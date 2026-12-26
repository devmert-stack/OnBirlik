import 'package:flutter/material.dart';

import '../../lig_servisi.dart';
import '../../mac_simulatoru.dart';
import '../../theme/onbirlik_theme.dart';

class PuanTablosuSekmesi extends StatelessWidget {
  final String ligId;
  final Map<String, dynamic> ligData;

  const PuanTablosuSekmesi({
    super.key,
    required this.ligId,
    required this.ligData,
  });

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