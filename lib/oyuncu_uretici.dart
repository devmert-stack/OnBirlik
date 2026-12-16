import 'dart:math';

/// Oyuncunun sahadaki mevkisi.
enum Mevki { kaleci, defans, ortaSaha, forvet }

extension MevkiEtiket on Mevki {
  String get kisa => switch (this) {
        Mevki.kaleci => 'KL',
        Mevki.defans => 'DF',
        Mevki.ortaSaha => 'OS',
        Mevki.forvet => 'FV',
      };
}

/// Firestore'daki oyuncu verisinden güncel gücü okur.
///
/// Güç, oyuncunun kendi mevkisindeki değeridir. Eski kayıtlardaki `guc` alanı
/// hatalı olabildiği için yalnızca mevki değeri yoksa ona bakılır.
int oyuncuGucu(Map<String, dynamic> m) {
  final alan = switch (m['mevki']) {
    'kaleci' => 'kaleci',
    'defans' => 'savunma',
    'forvet' => 'hucum',
    _ => 'ortaSaha',
  };
  return ((m[alan] ?? m['guc']) as num?)?.toInt() ?? 70;
}

/// Havuzdaki tek bir futbolcu. Tüm değerler 1-99 arasıdır.
class Oyuncu {
  final String id;
  final String ad;
  final String soyad;
  final Mevki mevki;
  final int yas;
  final int hucum;
  final int ortaSaha;
  final int savunma;
  final int kaleci;

  /// Birlik cinsinden fiyat.
  final double fiyat;

  /// Oyuncuyu satın alan takımın id'si. Boşta ise null.
  final String? takimId;

  /// 0-100. Maça çıktıkça düşer.
  final int kondisyon;

  /// Sakatlık yüzünden kaçıracağı maç sayısı. 0 ise sağlam.
  final int sakatMacSayisi;

  const Oyuncu({
    required this.id,
    required this.ad,
    required this.soyad,
    required this.mevki,
    required this.yas,
    required this.hucum,
    required this.ortaSaha,
    required this.savunma,
    required this.kaleci,
    required this.fiyat,
    this.takimId,
    this.kondisyon = 100,
    this.sakatMacSayisi = 0,
  });

  bool get sakat => sakatMacSayisi > 0;

  /// Yorgunluk hesaba katılmış değer (kondisyon 0 iken %70).
  double etkin(int deger) => deger * (0.7 + 0.3 * kondisyon / 100);

  String get tamAd => '$ad $soyad';

  /// Oyuncunun kendi mevkisindeki ana değeri.
  int get genel => switch (mevki) {
        Mevki.kaleci => kaleci,
        Mevki.defans => savunma,
        Mevki.ortaSaha => ortaSaha,
        Mevki.forvet => hucum,
      };

  Oyuncu copyWith({String? takimId, bool takimiSil = false}) => Oyuncu(
        id: id,
        ad: ad,
        soyad: soyad,
        mevki: mevki,
        yas: yas,
        hucum: hucum,
        ortaSaha: ortaSaha,
        savunma: savunma,
        kaleci: kaleci,
        fiyat: fiyat,
        takimId: takimiSil ? null : (takimId ?? this.takimId),
        kondisyon: kondisyon,
        sakatMacSayisi: sakatMacSayisi,
      );

  /// Firestore'a yazmak için.
  Map<String, dynamic> toMap() => {
        'ad': ad,
        'soyad': soyad,
        'mevki': mevki.name,
        'yas': yas,
        'hucum': hucum,
        'ortaSaha': ortaSaha,
        'savunma': savunma,
        'kaleci': kaleci,
        'fiyat': fiyat,
        'takimId': takimId,
        'guc': genel,
        'kondisyon': kondisyon,
        'sakatMacSayisi': sakatMacSayisi,
      };

  /// Firestore'dan okumak için. [id] belge kimliğidir.
  factory Oyuncu.fromMap(String id, Map<String, dynamic> m) => Oyuncu(
        id: id,
        ad: m['ad'] as String,
        soyad: m['soyad'] as String,
        mevki: Mevki.values.byName(m['mevki'] as String),
        yas: m['yas'] as int,
        hucum: m['hucum'] as int,
        ortaSaha: m['ortaSaha'] as int,
        savunma: m['savunma'] as int,
        kaleci: m['kaleci'] as int,
        fiyat: (m['fiyat'] as num).toDouble(),
        takimId: m['takimId'] as String?,
        kondisyon: (m['kondisyon'] as num?)?.toInt() ?? 100,
        sakatMacSayisi: (m['sakatMacSayisi'] as num?)?.toInt() ?? 0,
      );
}

/// Rastgele ama gerçekçi görünen futbolcu havuzu üretir.
class OyuncuUretici {
  OyuncuUretici({int? seed}) : _rnd = Random(seed);

  final Random _rnd;

  static const _adlar = [
    'Mehmet', 'Ahmet', 'Emre', 'Burak', 'Can', 'Kerem', 'Arda', 'Baran',
    'Efe', 'Mert', 'Onur', 'Yusuf', 'Selim', 'Tolga', 'Umut', 'Berk',
    'Cem', 'Deniz', 'Eren', 'Kaan', 'Lucas', 'Mateo', 'Rafael', 'Diego',
    'Marco', 'Luka', 'Viktor', 'Andrei', 'Jonas', 'Elias', 'Noah', 'Hugo',
    'Felix', 'Tomas', 'Ivan', 'Mikael', 'Samuel', 'Daniel', 'Pavel', 'Nikola',
  ];

  static const _soyadlar = [
    'Aksoy', 'Karaca', 'Erdem', 'Polat', 'Güneş', 'Tekin', 'Özkan', 'Aydın',
    'Koç', 'Bulut', 'Çelik', 'Sarı', 'Doğan', 'Kılıç', 'Avcı', 'Uçar',
    'Taş', 'Yalçın', 'Korkmaz', 'Arslan', 'Ferreira', 'Moreau', 'Novak',
    'Lindgren', 'Costa', 'Petrov', 'Hoffmann', 'Marin', 'Silva', 'Duarte',
    'Ribeiro', 'Kovač', 'Varga', 'Lopes', 'Becker', 'Larsen', 'Dumont',
    'Fontaine', 'Brandt', 'Bellini',
  ];

  static const varsayilanDagilim = {
    Mevki.kaleci: 16,
    Mevki.defans: 40,
    Mevki.ortaSaha: 40,
    Mevki.forvet: 24,
  };

  /// Dizilişe göre 11 kişilik mevki dağılımını döndürür.
  static Map<Mevki, int> dizilisDagilimi(String dizilis) {
    return switch (dizilis.trim()) {
      '4-3-3' => const {
          Mevki.kaleci: 1,
          Mevki.defans: 4,
          Mevki.ortaSaha: 3,
          Mevki.forvet: 3,
        },
      '4-2-3-1' => const {
          Mevki.kaleci: 1,
          Mevki.defans: 4,
          Mevki.ortaSaha: 5,
          Mevki.forvet: 1,
        },
      '3-5-2' => const {
          Mevki.kaleci: 1,
          Mevki.defans: 3,
          Mevki.ortaSaha: 5,
          Mevki.forvet: 2,
        },
      '5-3-2' => const {
          Mevki.kaleci: 1,
          Mevki.defans: 5,
          Mevki.ortaSaha: 3,
          Mevki.forvet: 2,
        },
      _ => const {
          Mevki.kaleci: 1,
          Mevki.defans: 4,
          Mevki.ortaSaha: 4,
          Mevki.forvet: 2,
        },
    };
  }

  /// Seçilen dizilişe uygun 11 oyuncu üretir.
  List<Oyuncu> dizilisKadrosuUret(String dizilis, {String? takimId}) {
    final dagilim = dizilisDagilimi(dizilis);
    final oyuncular = havuzUret(dagilim: dagilim);
    return oyuncular
        .map((o) => o.copyWith(takimId: takimId))
        .toList(growable: false);
  }

  /// Mağaza için 50-60 güç aralığında (varsayılan 50 oyuncu) havuz üretir.
  List<Oyuncu> magazaHavuzuUret({
    int adet = 50,
    int minGuc = 50,
    int maxGuc = 60,
  }) {
    final alt = minGuc.clamp(40, 95);
    final ust = maxGuc.clamp(alt, 99);

    final kl = (adet * 0.14).round().clamp(1, adet);
    final df = (adet * 0.30).round().clamp(1, adet);
    final os = (adet * 0.34).round().clamp(1, adet);
    final fv = (adet - kl - df - os).clamp(1, adet);

    final dagilim = {
      Mevki.kaleci: kl,
      Mevki.defans: df,
      Mevki.ortaSaha: os,
      Mevki.forvet: fv,
    };

    final kullanilanIsimler = <String>{};
    final havuz = <Oyuncu>[];
    var sayac = 0;

    dagilim.forEach((mevki, sayi) {
      for (var i = 0; i < sayi; i++) {
        if (havuz.length >= adet) return;
        sayac++;
        final ana = alt + _rnd.nextInt(ust - alt + 1);
        havuz.add(
          _tekOyuncu(
            'm_$sayac',
            mevki,
            kullanilanIsimler,
            sabitAnaGuc: ana,
          ),
        );
      }
    });

    return havuz;
  }

  List<Oyuncu> havuzUret({Map<Mevki, int> dagilim = varsayilanDagilim}) {
    final kullanilanIsimler = <String>{};
    final havuz = <Oyuncu>[];
    var sayac = 0;

    dagilim.forEach((mevki, adet) {
      for (var i = 0; i < adet; i++) {
        sayac++;
        havuz.add(_tekOyuncu('p$sayac', mevki, kullanilanIsimler));
      }
    });
    return havuz;
  }

  Oyuncu _tekOyuncu(
    String id,
    Mevki mevki,
    Set<String> kullanilan, {
    int? sabitAnaGuc,
  }) {
    late String ad, soyad;
    do {
      ad = _adlar[_rnd.nextInt(_adlar.length)];
      soyad = _soyadlar[_rnd.nextInt(_soyadlar.length)];
    } while (!kullanilan.add('$ad $soyad'));

    final yas = 18 + _rnd.nextInt(19); // 18-36

    int ana;
    if (sabitAnaGuc != null) {
      ana = sabitAnaGuc.clamp(40, 95);
    } else {
      final q = (_rnd.nextDouble() + _rnd.nextDouble() + _rnd.nextDouble()) / 3;
      ana = 45 + (q * 47).round();
      if (yas <= 20) ana -= 4;
      ana = ana.clamp(40, 95);
    }

    int dusuk(int min, int max) =>
        (ana - (min + _rnd.nextInt(max - min + 1))).clamp(1, 99);
    int zayif() => 5 + _rnd.nextInt(21); // 5-25

    int hucum, ortaSaha, savunma, kaleci;
    switch (mevki) {
      case Mevki.kaleci:
        kaleci = ana;
        hucum = zayif();
        ortaSaha = zayif();
        savunma = zayif();
      case Mevki.defans:
        savunma = ana;
        ortaSaha = dusuk(15, 30);
        hucum = dusuk(25, 40);
        kaleci = 5 + _rnd.nextInt(11);
      case Mevki.ortaSaha:
        ortaSaha = ana;
        hucum = dusuk(10, 25);
        savunma = dusuk(10, 25);
        kaleci = 5 + _rnd.nextInt(11);
      case Mevki.forvet:
        hucum = ana;
        ortaSaha = dusuk(15, 30);
        savunma = dusuk(30, 45);
        kaleci = 5 + _rnd.nextInt(11);
    }

    return Oyuncu(
      id: id,
      ad: ad,
      soyad: soyad,
      mevki: mevki,
      yas: yas,
      hucum: hucum,
      ortaSaha: ortaSaha,
      savunma: savunma,
      kaleci: kaleci,
      fiyat: fiyatHesapla(ana, yas),
    );
  }

  static double fiyatHesapla(int ana, int yas) {
    var fiyat = 0.6 * pow(1.075, ana - 40).toDouble();
    if (yas <= 21) fiyat *= 1.2;
    if (yas >= 32) fiyat *= 0.7;
    return (fiyat * 10).round() / 10;
  }
}