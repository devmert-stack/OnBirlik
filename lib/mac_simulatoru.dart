import 'dart:math';

import 'oyuncu_uretici.dart' show Mevki, Oyuncu;

/// İlk 11 dizilişi: 4-4-2 (1 kaleci, 4 defans, 4 orta saha, 2 forvet).
const ilkOnbirIhtiyaci = {
  Mevki.kaleci: 1,
  Mevki.defans: 4,
  Mevki.ortaSaha: 4,
  Mevki.forvet: 2,
};

const _mevkiAdi = {
  Mevki.kaleci: 'kaleci',
  Mevki.defans: 'defans',
  Mevki.ortaSaha: 'orta saha',
  Mevki.forvet: 'forvet',
};

List<String> eksikMevkiler(List<Oyuncu> kadro) {
  final eksik = <String>[];
  ilkOnbirIhtiyaci.forEach((mevki, gereken) {
    final sayi = kadro.where((o) => o.mevki == mevki).length;
    if (sayi < gereken) {
      eksik.add('${gereken - sayi} ${_mevkiAdi[mevki]} eksik');
    }
  });
  return eksik;
}

class TakimGucu {
  const TakimGucu(this.hucum, this.savunma);
  final double hucum;
  final double savunma;
}

/// Sağlam oyunculardan, yorgunluğu da hesaba katarak en iyi 4-4-2.
List<Oyuncu> ilkOnbir(List<Oyuncu> kadro) => [
      for (final e in ilkOnbirIhtiyaci.entries)
        ...(kadro.where((o) => o.mevki == e.key && !o.sakat).toList()
              ..sort((a, b) => b.etkin(b.genel).compareTo(a.etkin(a.genel))))
            .take(e.value),
    ];

/// Sakatlık yüzünden boş kalan yere oynayan altyapı oyuncusunun değeri.
const _altyapiDegeri = 40.0;

TakimGucu takimGucuHesapla(List<Oyuncu> kadro) {
  final onbir = ilkOnbir(kadro);

  double ort(Mevki m, int Function(Oyuncu) deger) {
    final gereken = ilkOnbirIhtiyaci[m]!;
    final oynayan = onbir.where((o) => o.mevki == m).toList();
    var toplam = oynayan.fold(0.0, (t, o) => t + o.etkin(deger(o)));
    toplam += (gereken - oynayan.length) * _altyapiDegeri;
    return toplam / gereken;
  }

  final hucum = 0.6 * ort(Mevki.forvet, (o) => o.hucum) +
      0.4 * ort(Mevki.ortaSaha, (o) => o.ortaSaha);
  final savunma = 0.6 * ort(Mevki.defans, (o) => o.savunma) +
      0.4 * ort(Mevki.kaleci, (o) => o.kaleci);
  return TakimGucu(hucum, savunma);
}

/// Bir oyuncunun tek maçta sakatlanma ihtimali; yoruldukça artar.
double sakatlikRiski(int kondisyon) => 0.005 + (100 - kondisyon) * 0.0008;

/// Hafta oynandıktan sonra oyuncunun kondisyon ve sakatlık durumu.
/// [yeniSakatlik] bu maçta sakatlandıysa kaçıracağı maç sayısıdır.
({int kondisyon, int sakatMacSayisi}) macSonrasiDurum(
  Oyuncu o, {
  required bool oynadi,
  required Random rnd,
  int? yeniSakatlik,
}) {
  var kayipVeyaKazanc = 20; // dinlenen oyuncu
  if (oynadi) {
    var yorgunluk = 10 + rnd.nextInt(9);
    if (o.yas >= 32) yorgunluk += 4;
    if (o.mevki == Mevki.kaleci) yorgunluk ~/= 2;
    kayipVeyaKazanc = -yorgunluk;
  } else if (o.sakat) {
    kayipVeyaKazanc = 25;
  }
  return (
    kondisyon: (o.kondisyon + kayipVeyaKazanc).clamp(20, 100),
    sakatMacSayisi: yeniSakatlik ?? (o.sakat ? o.sakatMacSayisi - 1 : 0),
  );
}

/// Spikerin anlatacağı maç içi olay tipleri
enum OlayTipi {
  baslangic,
  gol,
  kacanFirsat,
  kurtaris,
  sariKart,
  kirmiziKart,
  sakatlik,
  devreArasi,
  bitis,
}

class MacOlayi {
  final int dakika;
  final OlayTipi tip;
  final String takimId;
  final String takimAdi;
  final String? oyuncuId;
  final String? oyuncuAdi;
  final String spikerMetni;
  final int evSahibiSkor;
  final int deplasmanSkor;

  const MacOlayi({
    required this.dakika,
    required this.tip,
    required this.takimId,
    required this.takimAdi,
    this.oyuncuId,
    this.oyuncuAdi,
    required this.spikerMetni,
    required this.evSahibiSkor,
    required this.deplasmanSkor,
  });

  Map<String, dynamic> toMap() => {
        'dakika': dakika,
        'tip': tip.name,
        'takimId': takimId,
        'takimAdi': takimAdi,
        'oyuncuId': oyuncuId,
        'oyuncuAdi': oyuncuAdi,
        'spikerMetni': spikerMetni,
        'evSahibiSkor': evSahibiSkor,
        'deplasmanSkor': deplasmanSkor,
      };

  factory MacOlayi.fromMap(Map<String, dynamic> map) => MacOlayi(
        dakika: (map['dakika'] as num?)?.toInt() ?? 1,
        tip: OlayTipi.values.firstWhere(
          (e) => e.name == map['tip'],
          orElse: () => OlayTipi.kacanFirsat,
        ),
        takimId: map['takimId']?.toString() ?? '',
        takimAdi: map['takimAdi']?.toString() ?? '',
        oyuncuId: map['oyuncuId']?.toString(),
        oyuncuAdi: map['oyuncuAdi']?.toString(),
        spikerMetni: map['spikerMetni']?.toString() ?? '',
        evSahibiSkor: (map['evSahibiSkor'] as num?)?.toInt() ?? 0,
        deplasmanSkor: (map['deplasmanSkor'] as num?)?.toInt() ?? 0,
      );
}

class MacSimulasyonSonucu {
  final int evGol;
  final int depGol;
  final List<MacOlayi> olaylar;

  /// Sakatlanan oyuncu id'si -> kaçıracağı maç sayısı.
  final Map<String, int> sakatlar;

  const MacSimulasyonSonucu({
    required this.evGol,
    required this.depGol,
    required this.olaylar,
    this.sakatlar = const {},
  });
}

class MacSimulatoru {
  MacSimulatoru([int? seed]) : _rnd = Random(seed);

  final Random _rnd;

  (int, int) oyna(TakimGucu ev, TakimGucu dep) {
    final lamEv = _lambda(1.45, ev.hucum, dep.savunma);
    final lamDep = _lambda(1.2, dep.hucum, ev.savunma);
    return (_poisson(lamEv), _poisson(lamDep));
  }

  /// Golleri, kartları ve spiker anlatımlarını 1-90 dakika arasına dağıtır.
  MacSimulasyonSonucu detayliOyna({
    required String evId,
    required String evAd,
    required TakimGucu evGuc,
    required List<Oyuncu> evKadro,
    required String depId,
    required String depAd,
    required TakimGucu depGuc,
    required List<Oyuncu> depKadro,
  }) {
    final skor = oyna(evGuc, depGuc);
    final hedefEvGol = skor.$1;
    final hedefDepGol = skor.$2;

    final hamOlaylar = <({
      int dakika,
      OlayTipi tip,
      bool evMi,
      Oyuncu? oyuncu,
      String metin,
    })>[];

    // Sakatlık veya kırmızı kartla oyundan çıkılan dakika.
    final cikisDakikasi = <String, int>{};
    List<Oyuncu> sahadakiler(List<Oyuncu> kadro, int dk) => kadro
        .where((o) => (cikisDakikasi[o.id] ?? 91) > dk)
        .toList();

    // Sakatlıklar (takım başına en fazla bir)
    final sakatlar = <String, int>{};
    for (final evMi in [true, false]) {
      final adaylar = [...(evMi ? evKadro : depKadro)]..shuffle(_rnd);
      for (final o in adaylar) {
        if (_rnd.nextDouble() >= sakatlikRiski(o.kondisyon)) continue;
        final dk = 5 + _rnd.nextInt(80);
        final takimAdi = evMi ? evAd : depAd;
        cikisDakikasi[o.id] = dk;
        sakatlar[o.id] = 1 + _rnd.nextInt(3);
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.sakatlik,
          evMi: evMi,
          oyuncu: o,
          metin: 'SAKATLIK! $takimAdi oyuncusu ${o.tamAd} devam edemiyor, '
              '${sakatlar[o.id]} maç yok.',
        ));
        break;
      }
    }

    // 1. Kartları dakika sırasıyla üret (0 ile 4 arası toplam kart)
    final kartDakikalari = [
      for (var i = _rnd.nextInt(5); i > 0; i--) 5 + _rnd.nextInt(84),
    ]..sort();
    final sariGorenler = <String>{};

    for (final dk in kartDakikalari) {
      final evMi = _rnd.nextBool();
      final takimAdi = evMi ? evAd : depAd;
      final oyuncu =
          _kartOyuncusuSec(sahadakiler(evMi ? evKadro : depKadro, dk));
      if (oyuncu == null) continue;

      final ad = '${oyuncu.ad} ${oyuncu.soyad}';

      if (sariGorenler.contains(oyuncu.id)) {
        // İkinci sarıdan kırmızı kart
        cikisDakikasi[oyuncu.id] = dk;
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.kirmiziKart,
          evMi: evMi,
          oyuncu: oyuncu,
          metin: 'İKİNCİ SARI VE KIRMIZI KART! $takimAdi oyuncusu $ad oyun dışı kalıyor!',
        ));
      } else if (_rnd.nextDouble() < 0.08) {
        // Direkt kırmızı kart (%8 ihtimal)
        cikisDakikasi[oyuncu.id] = dk;
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.kirmiziKart,
          evMi: evMi,
          oyuncu: oyuncu,
          metin: 'DİREKT KIRMIZI KART! Hakem $ad ($takimAdi) için tereddütsüz kırmızı kartını çıkardı!',
        ));
      } else {
        // Sarı kart
        sariGorenler.add(oyuncu.id);
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.sariKart,
          evMi: evMi,
          oyuncu: oyuncu,
          metin: _sariKartMetni(takimAdi, ad),
        ));
      }
    }

    // 2. Golleri üret ve dakikalara dağıt
    void golEkle(int adet, bool evMi) {
      for (var i = 0; i < adet; i++) {
        final dk = 2 + _rnd.nextInt(88);
        final golcu =
            _golcuSec(sahadakiler(evMi ? evKadro : depKadro, dk));
        final ad =
            golcu != null ? '${golcu.ad} ${golcu.soyad}' : 'Forvet Oyuncusu';
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.gol,
          evMi: evMi,
          oyuncu: golcu,
          metin: _golMetni(evMi ? evAd : depAd, ad),
        ));
      }
    }

    golEkle(hedefEvGol, true);
    golEkle(hedefDepGol, false);

    // 3. Heyecan katan pozisyonlar (Kaçan fırsat ve kaleci kurtarışı)
    final aksiyonSayisi = 3 + _rnd.nextInt(4);
    for (int i = 0; i < aksiyonSayisi; i++) {
      final evMi = _rnd.nextBool();
      final takimAdi = evMi ? evAd : depAd;
      final dk = 3 + _rnd.nextInt(86);
      final oyuncu = _golcuSec(sahadakiler(evMi ? evKadro : depKadro, dk));
      final ad = oyuncu != null ? '${oyuncu.ad} ${oyuncu.soyad}' : 'Hücum Oyuncusu';

      if (_rnd.nextBool()) {
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.kacanFirsat,
          evMi: evMi,
          oyuncu: oyuncu,
          metin: _kacanFirsatMetni(takimAdi, ad),
        ));
      } else {
        hamOlaylar.add((
          dakika: dk,
          tip: OlayTipi.kurtaris,
          evMi: evMi,
          oyuncu: oyuncu,
          metin: _kurtarisMetni(ad),
        ));
      }
    }

    // Kronolojik sırala ve anlık skoru hesapla
    hamOlaylar.sort((a, b) => a.dakika.compareTo(b.dakika));

    final sonucOlaylar = <MacOlayi>[
      MacOlayi(
        dakika: 1,
        tip: OlayTipi.baslangic,
        takimId: evId,
        takimAdi: evAd,
        spikerMetni: 'İlk düdük çaldı! $evAd - $depAd mücadelesi başladı.',
        evSahibiSkor: 0,
        deplasmanSkor: 0,
      ),
    ];

    MacOlayi devreArasiOlayi(int ev, int dep) => MacOlayi(
          dakika: 45,
          tip: OlayTipi.devreArasi,
          takimId: evId,
          takimAdi: evAd,
          spikerMetni: 'İlk yarı sona erdi. Soyunma odasına $ev - $dep skorla gidiliyor.',
          evSahibiSkor: ev,
          deplasmanSkor: dep,
        );

    int anlikEv = 0;
    int anlikDep = 0;
    bool devreEklendi = false;

    for (final o in hamOlaylar) {
      if (!devreEklendi && o.dakika > 45) {
        devreEklendi = true;
        sonucOlaylar.add(devreArasiOlayi(anlikEv, anlikDep));
      }

      if (o.tip == OlayTipi.gol) {
        if (o.evMi) {
          anlikEv++;
        } else {
          anlikDep++;
        }
      }

      sonucOlaylar.add(
        MacOlayi(
          dakika: o.dakika,
          tip: o.tip,
          takimId: o.evMi ? evId : depId,
          takimAdi: o.evMi ? evAd : depAd,
          oyuncuId: o.oyuncu?.id,
          oyuncuAdi: o.oyuncu != null ? '${o.oyuncu!.ad} ${o.oyuncu!.soyad}' : null,
          spikerMetni: o.metin,
          evSahibiSkor: anlikEv,
          deplasmanSkor: anlikDep,
        ),
      );
    }

    if (!devreEklendi) {
      sonucOlaylar.add(devreArasiOlayi(anlikEv, anlikDep));
    }

    sonucOlaylar.add(
      MacOlayi(
        dakika: 90,
        tip: OlayTipi.bitis,
        takimId: evId,
        takimAdi: evAd,
        spikerMetni: 'Son düdük geldi! Maç sonucu: $evAd $anlikEv - $anlikDep $depAd.',
        evSahibiSkor: anlikEv,
        deplasmanSkor: anlikDep,
      ),
    );

    return MacSimulasyonSonucu(
      evGol: anlikEv,
      depGol: anlikDep,
      olaylar: sonucOlaylar,
      sakatlar: sakatlar,
    );
  }

  Oyuncu? _golcuSec(List<Oyuncu> kadro) {
    if (kadro.isEmpty) return null;
    final r = _rnd.nextDouble();
    List<Oyuncu> havuz;
    if (r < 0.55) {
      havuz = kadro.where((o) => o.mevki == Mevki.forvet).toList();
    } else if (r < 0.90) {
      havuz = kadro.where((o) => o.mevki == Mevki.ortaSaha).toList();
    } else {
      havuz = kadro.where((o) => o.mevki == Mevki.defans).toList();
    }
    if (havuz.isEmpty) havuz = kadro;
    return havuz[_rnd.nextInt(havuz.length)];
  }

  Oyuncu? _kartOyuncusuSec(List<Oyuncu> kadro) {
    if (kadro.isEmpty) return null;
    final r = _rnd.nextDouble();
    List<Oyuncu> havuz;
    if (r < 0.50) {
      havuz = kadro.where((o) => o.mevki == Mevki.defans).toList();
    } else if (r < 0.85) {
      havuz = kadro.where((o) => o.mevki == Mevki.ortaSaha).toList();
    } else {
      havuz = kadro;
    }
    if (havuz.isEmpty) havuz = kadro;
    return havuz[_rnd.nextInt(havuz.length)];
  }

  String _golMetni(String takim, String oyuncu) {
    final sablonlar = [
      "GOOOOL! $oyuncu ceza sahası dışından müthiş vurdu, top ağlarda! $takim golü buluyor!",
      "GOOOL! Kaleciyle karşı karşıya kalan $oyuncu soğukkanlı bir vuruşla fileleri havalandırdı!",
      "GOOOOL! Köşe vuruşunda iyi yükselen $oyuncu kafayı vurdu ve topu köşeye bıraktı!",
      "GOOOL! Savunma arkasına sarkan $oyuncu kaleciyi çalımlayıp topu ağlara gönderdi!",
    ];
    return sablonlar[_rnd.nextInt(sablonlar.length)];
  }

  String _kacanFirsatMetni(String takim, String oyuncu) {
    final sablonlar = [
      "$takim etkili geldi! $oyuncu altıpas üzerinden vurdu ama top direğin hemen yanından auta gitti.",
      "$oyuncu çok sert vurdu, top üst direkten oyun alanına geri döndü! Tribünler ayağa kalktı.",
      "$takim hızlı hücuma çıktı, $oyuncu son vuruşta çerçeveyi bulamadı.",
    ];
    return sablonlar[_rnd.nextInt(sablonlar.length)];
  }

  String _kurtarisMetni(String forvet) {
    final sablonlar = [
      "İnanılmaz bir kurtarış! $forvet'in köşeye giden şutunu kaleci parmaklarının ucuyla kornere çeldi!",
      "Mutlak gol pozisyonu! Kaleci kalesinde devleşti ve $forvet'e geçit vermedi.",
    ];
    return sablonlar[_rnd.nextInt(sablonlar.length)];
  }

  String _sariKartMetni(String takim, String oyuncu) {
    final sablonlar = [
      "Hakem oyunu durdurdu. Sert müdahalesi sonrası $takim oyuncusu $oyuncu sarı kart görüyor.",
      "Kontra atağı faulle kesen $oyuncu ($takim) sarı kartla cezalandırıldı.",
    ];
    return sablonlar[_rnd.nextInt(sablonlar.length)];
  }

  double _lambda(double taban, double hucum, double savunma) {
    final oran = hucum / savunma;
    return (taban * pow(oran, 3)).clamp(0.2, 4.5).toDouble();
  }

  int _poisson(double lambda) {
    final l = exp(-lambda);
    var k = 0;
    var p = 1.0;
    do {
      k++;
      p *= _rnd.nextDouble();
    } while (p > l);
    return min(k - 1, 9);
  }
}

List<List<(String, String)>> fiksturUret(
  List<String> takimIdleri, {
  bool ciftDevre = false,
}) {
  final t = <String?>[...takimIdleri];
  if (t.length.isOdd) t.add(null);
  final m = t.length;

  final haftalar = <List<(String, String)>>[];
  for (var r = 0; r < m - 1; r++) {
    final hafta = <(String, String)>[];
    for (var i = 0; i < m ~/ 2; i++) {
      final a = t[i];
      final b = t[m - 1 - i];
      if (a == null || b == null) continue;
      final cevir = i == 0 && r.isOdd;
      hafta.add(cevir ? (b, a) : (a, b));
    }
    haftalar.add(hafta);
    t.insert(1, t.removeLast());
  }

  if (ciftDevre) {
    haftalar.addAll([
      for (final h in haftalar) [for (final p in h) (p.$2, p.$1)],
    ]);
  }
  return haftalar;
}

class Mac {
  const Mac({
    required this.id,
    required this.hafta,
    required this.evId,
    required this.depId,
    required this.evAd,
    required this.depAd,
    required this.oynandi,
    this.evGol,
    this.depGol,
    this.olaylar = const [],
    this.evGelir,
    this.depGelir,
    this.evMaas,
    this.depMaas,
  });

  final double? evGelir;
  final double? depGelir;
  final double? evMaas;
  final double? depMaas;

  /// Takımın bu maçtaki gelir ve maaş özeti; kayıt yoksa null.
  String? finansOzeti(String takimId) {
    final gelir = takimId == evId ? evGelir : (takimId == depId ? depGelir : null);
    final maas = takimId == evId ? evMaas : (takimId == depId ? depMaas : null);
    if (gelir == null || maas == null) return null;
    return 'Gelir +${gelir.toStringAsFixed(1)} • Maaş -${maas.toStringAsFixed(1)} Birlik';
  }

  final String id;
  final int hafta;
  final String evId;
  final String depId;
  final String evAd;
  final String depAd;
  final bool oynandi;
  final int? evGol;
  final int? depGol;
  final List<MacOlayi> olaylar;

  factory Mac.fromMap(String id, Map<String, dynamic> m) => Mac(
        id: id,
        hafta: m['hafta'] as int,
        evId: m['evId'] as String,
        depId: m['depId'] as String,
        evAd: m['evAd'] as String,
        depAd: m['depAd'] as String,
        oynandi: m['oynandi'] as bool,
        evGol: m['evGol'] as int?,
        depGol: m['depGol'] as int?,
        evGelir: (m['evGelir'] as num?)?.toDouble(),
        depGelir: (m['depGelir'] as num?)?.toDouble(),
        evMaas: (m['evMaas'] as num?)?.toDouble(),
        depMaas: (m['depMaas'] as num?)?.toDouble(),
        olaylar: (m['olaylar'] as List?)
                ?.map((e) => MacOlayi.fromMap(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

class PuanSatiri {
  PuanSatiri(this.takimId, this.takimAdi);

  final String takimId;
  final String takimAdi;
  int oynanan = 0;
  int galibiyet = 0;
  int beraberlik = 0;
  int maglubiyet = 0;
  int atilan = 0;
  int yenilen = 0;

  int get averaj => atilan - yenilen;
  int get puan => galibiyet * 3 + beraberlik;
}

List<PuanSatiri> puanTablosuHesapla(
  Map<String, String> takimAdlari,
  Iterable<Mac> maclar,
) {
  final oynanmisMaclar = maclar.where((m) => m.oynandi).toList();

  final tablo = {
    for (final e in takimAdlari.entries) e.key: PuanSatiri(e.key, e.value),
  };

  for (final m in oynanmisMaclar) {
    final ev = tablo[m.evId];
    final dep = tablo[m.depId];
    if (ev == null || dep == null) continue;

    final evGol = m.evGol ?? 0;
    final depGol = m.depGol ?? 0;
    ev.oynanan++;
    dep.oynanan++;
    ev.atilan += evGol;
    ev.yenilen += depGol;
    dep.atilan += depGol;
    dep.yenilen += evGol;

    if (evGol > depGol) {
      ev.galibiyet++;
      dep.maglubiyet++;
    } else if (evGol < depGol) {
      dep.galibiyet++;
      ev.maglubiyet++;
    } else {
      ev.beraberlik++;
      dep.beraberlik++;
    }
  }

  final liste = tablo.values.toList();

  liste.sort((a, b) {
    final puanFarki = b.puan.compareTo(a.puan);
    if (puanFarki != 0) return puanFarki;

    final ikiliKarsilastirma =
        _ikiliAverajKarsilastir(a.takimId, b.takimId, oynanmisMaclar);
    if (ikiliKarsilastirma != 0) return ikiliKarsilastirma;

    final averajFarki = b.averaj.compareTo(a.averaj);
    if (averajFarki != 0) return averajFarki;

    final atilanFarki = b.atilan.compareTo(a.atilan);
    if (atilanFarki != 0) return atilanFarki;

    return a.takimAdi.compareTo(b.takimAdi);
  });

  return liste;
}

int _ikiliAverajKarsilastir(String takimA, String takimB, List<Mac> maclar) {
  final aralarindakiMaclar = maclar.where((m) =>
      (m.evId == takimA && m.depId == takimB) ||
      (m.evId == takimB && m.depId == takimA));

  if (aralarindakiMaclar.isEmpty) return 0;

  int aPuan = 0;
  int bPuan = 0;
  int aGol = 0;
  int bGol = 0;

  for (final m in aralarindakiMaclar) {
    final evGol = m.evGol ?? 0;
    final depGol = m.depGol ?? 0;

    if (m.evId == takimA) {
      aGol += evGol;
      bGol += depGol;
      if (evGol > depGol) {
        aPuan += 3;
      } else if (evGol < depGol) {
        bPuan += 3;
      } else {
        aPuan += 1;
        bPuan += 1;
      }
    } else {
      bGol += evGol;
      aGol += depGol;
      if (evGol > depGol) {
        bPuan += 3;
      } else if (evGol < depGol) {
        aPuan += 3;
      } else {
        aPuan += 1;
        bPuan += 1;
      }
    }
  }

  if (bPuan != aPuan) {
    return bPuan.compareTo(aPuan);
  }

  final aAveraj = aGol - bGol;
  final bAveraj = bGol - aGol;
  return bAveraj.compareTo(aAveraj);
}