import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:onbirlik/ekonomi.dart';
import 'package:onbirlik/mac_simulatoru.dart';
import 'package:onbirlik/oyuncu_uretici.dart';

void main() {
  final havuz = OyuncuUretici(seed: 42).havuzUret();

  List<Oyuncu> onbir() => [
        for (final e in ilkOnbirIhtiyaci.entries)
          ...havuz.where((o) => o.mevki == e.key).take(e.value),
      ];

  test('oyuncu gücü mevki değerinden okunur', () {
    for (final o in havuz) {
      expect(oyuncuGucu(o.toMap()), o.genel);
    }
    // Eski kayıtlardaki hatalı guc alanı yok sayılır.
    expect(
      oyuncuGucu({'mevki': 'forvet', 'hucum': 90, 'guc': 71}),
      90,
    );
  });

  test('satışta fiyatın %70 i geri alınır', () {
    expect(Ekonomi.satisDegeri(10), 7.0);
  });

  test('fikstürde herkes herkesle iki kez oynar', () {
    final maclar = fiksturUret(['a', 'b', 'c', 'd', 'e'], ciftDevre: true)
        .expand((h) => h)
        .toList();
    expect(maclar.length, 20);
    expect(maclar.toSet().length, 20);
  });

  test('maç olayları skorla ve kartlarla tutarlı', () {
    for (var seed = 0; seed < 500; seed++) {
      final kadro = onbir();
      final sonuc = MacSimulatoru(seed).detayliOyna(
        evId: 'ev',
        evAd: 'Ev',
        evGuc: takimGucuHesapla(kadro),
        evKadro: kadro,
        depId: 'dep',
        depAd: 'Dep',
        depGuc: takimGucuHesapla(kadro),
        depKadro: kadro,
      );
      final olaylar = sonuc.olaylar;
      expect(
        olaylar.where((o) => o.tip == OlayTipi.gol).length,
        sonuc.evGol + sonuc.depGol,
      );
      expect(olaylar.where((o) => o.tip == OlayTipi.devreArasi).length, 1);
      expect(olaylar.last.tip, OlayTipi.bitis);
    }
  });

  test('sakat oyuncu ilk 11 e girmez, yerine yedek girer', () {
    final forvetler =
        havuz.where((o) => o.mevki == Mevki.forvet).take(3).toList();
    final ilk = ilkOnbir(forvetler);
    final sakat = Oyuncu.fromMap(
      ilk.first.id,
      {...ilk.first.toMap(), 'sakatMacSayisi': 2},
    );
    final yeni = ilkOnbir([sakat, ...forvetler.where((o) => o.id != sakat.id)]);
    expect(yeni.length, 2);
    expect(yeni.map((o) => o.id), isNot(contains(sakat.id)));
  });

  test('oynayan yorulur, dinlenen toparlar, sakatlık azalır', () {
    final o = Oyuncu.fromMap(
      'x',
      {...havuz.first.toMap(), 'kondisyon': 60, 'sakatMacSayisi': 2},
    );
    final dinlendi = macSonrasiDurum(o, oynadi: false, rnd: Random(1));
    expect(dinlendi.kondisyon, 85);
    expect(dinlendi.sakatMacSayisi, 1);
    final oynadi = macSonrasiDurum(havuz.first, oynadi: true, rnd: Random(1));
    expect(oynadi.kondisyon, lessThan(100));
    expect(sakatlikRiski(40), greaterThan(sakatlikRiski(100)));
  });

  test('maç geliri sonuca göre değişir', () {
    expect(Ekonomi.macGeliri(2, 0), Ekonomi.galibiyetGeliri);
    expect(Ekonomi.macGeliri(1, 1), Ekonomi.beraberlikGeliri);
    expect(Ekonomi.macGeliri(0, 3), Ekonomi.maglubiyetGeliri);
  });
}
