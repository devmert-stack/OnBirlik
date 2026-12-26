import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'ekonomi.dart';
import 'mac_simulatoru.dart';
import 'oyuncu_uretici.dart' show Oyuncu, OyuncuUretici, oyuncuGucu;

typedef VeriHaritasi = Map<String, dynamic>;
typedef LigKoleksiyonu = CollectionReference<VeriHaritasi>;
typedef LigBelgesi = DocumentSnapshot<VeriHaritasi>;
typedef LigSorgusu = QuerySnapshot<VeriHaritasi>;

class LigHatasi implements Exception {
  LigHatasi(this.mesaj);
  final String mesaj;

  @override
  String toString() => mesaj;
}

class LigServisi {
  LigServisi._();

  static const maxUye = 20;
  static const baslangicButcesi = 100.0;
  static const kadroSiniri = 20;
  static const magazaBaslangicAdedi = 50;

  static const _kodHarfleri = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static final _db = FirebaseFirestore.instance;

  static LigKoleksiyonu get _ligler => _db.collection('leagues');

  static String get _uid => FirebaseAuth.instance.currentUser!.uid;

  static CollectionReference<VeriHaritasi> _kadroRef(String uid) =>
      _db.collection('users').doc(uid).collection('baslangicKadrosu');

  static CollectionReference<VeriHaritasi> _magazaRef(String uid) =>
      _db.collection('users').doc(uid).collection('magazaHavuzu');

  static String _kodUret() {
    final r = Random.secure();
    return List.generate(
      6,
      (_) => _kodHarfleri[r.nextInt(_kodHarfleri.length)],
    ).join();
  }

  /// Seçilen dizilişe göre gereken mevki dağılımını döndürür (toplam 11 oyuncu).
  static Map<String, int> dizilisMevkiDagilimi(String dizilis) {
    return switch (dizilis) {
      '4-3-3' => const {'kaleci': 1, 'defans': 4, 'ortaSaha': 3, 'forvet': 3},
      '4-2-3-1' => const {'kaleci': 1, 'defans': 4, 'ortaSaha': 5, 'forvet': 1},
      '3-5-2' => const {'kaleci': 1, 'defans': 3, 'ortaSaha': 5, 'forvet': 2},
      '5-3-2' => const {'kaleci': 1, 'defans': 5, 'ortaSaha': 3, 'forvet': 2},
      _ => const {'kaleci': 1, 'defans': 4, 'ortaSaha': 4, 'forvet': 2},
    };
  }

  /// Kullanıcı profilini ve kayıtlı dizilişini gerçek zamanlı dinler.
  static Stream<LigBelgesi> kullaniciProfiliStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();
    return _db.collection('users').doc(user.uid).snapshots();
  }

  /// Tek bakiye okuyucusu: kullanıcı dokümanındaki `birlik` değerini döndürür.
  static double _profilBakiyesi(VeriHaritasi? userData) {
    final v = userData?['birlik'] ?? userData?['butce'];
    return (v as num?)?.toDouble() ?? baslangicButcesi;
  }

  /// Kullanıcının mağaza havuzunda oyuncu yoksa 50-60 güç aralığında 50 oyuncu yükler.
  static Future<void> kullaniciMagazaHavuzuHazirla(String uid) async {
    final magazaRef = _magazaRef(uid);
    final mevcut = await magazaRef.limit(1).get();
    if (mevcut.docs.isNotEmpty) return;

    final uretici = OyuncuUretici(seed: Random().nextInt(1 << 30));
    final havuz = uretici.magazaHavuzuUret(
      adet: magazaBaslangicAdedi,
      minGuc: 50,
      maxGuc: 60,
    );

    final batch = _db.batch();
    for (final o in havuz) {
      final oMap = o.copyWith(takimiSil: true).toMap();
      oMap['gol'] = 0;
      oMap['sariKart'] = 0;
      oMap['kirmiziKart'] = 0;
      batch.set(magazaRef.doc(o.id), oMap);
    }
    await batch.commit();
  }

  /// Hesap açıldığında profili, başlangıç 11'ini ve mağazadaki 50 oyuncuyu hazırlar.
  static Future<void> kullaniciProfiliHazirla({
    required String uid,
    String? kullaniciAdi,
    String? email,
    String? seciliDizilis,
  }) async {
    final ref = _db.collection('users').doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? <String, dynamic>{};
      final guncel = <String, dynamic>{};
      if (kullaniciAdi != null && kullaniciAdi.trim().isNotEmpty) {
        guncel['kullaniciAdi'] = kullaniciAdi.trim();
      }
      if (email != null && email.trim().isNotEmpty) {
        guncel['email'] = email.trim();
      }
      if (seciliDizilis != null && seciliDizilis.trim().isNotEmpty) {
        guncel['seciliDizilis'] = seciliDizilis.trim();
      }
      if (!snap.exists || data['birlik'] == null) {
        guncel['birlik'] = _profilBakiyesi(data);
      }
      if (!snap.exists || data['tutorialGoruldu'] == null) {
        guncel['tutorialGoruldu'] = false;
      }
      if (!snap.exists) {
        guncel['olusturma'] = FieldValue.serverTimestamp();
      }
      if (guncel.isNotEmpty) {
        tx.set(ref, guncel, SetOptions(merge: true));
      }
    });

    await kullaniciMagazaHavuzuHazirla(uid);

    final aktifDizilis =
        (seciliDizilis != null && seciliDizilis.trim().isNotEmpty)
            ? seciliDizilis.trim()
            : '4-4-2';

    final kadroSnap = await _kadroRef(uid).limit(1).get();
    if (kadroSnap.docs.isEmpty) {
      final onBirOyuncu = _diziliseGoreOnBirUret(aktifDizilis);
      final batch = _db.batch();
      for (final o in onBirOyuncu) {
        final oMap = o.toMap();
        oMap['takimId'] = uid;
        oMap['gol'] = 0;
        oMap['sariKart'] = 0;
        oMap['kirmiziKart'] = 0;
        batch.set(_kadroRef(uid).doc(o.id), oMap);
      }
      await batch.commit();
    }
  }

  /// Seçili dizilişin mevki dağılımına birebir uyan 11 oyuncu üretir.
  static List<Oyuncu> _diziliseGoreOnBirUret(String dizilis) {
    final dagilim = dizilisMevkiDagilimi(dizilis);
    final uretici = OyuncuUretici(seed: Random().nextInt(1 << 30));
    final havuz = uretici.havuzUret();
    final secilenler = <Oyuncu>[];
    final kullanilanIds = <String>{};

    bool mevkiUygun(String hedef, Oyuncu o) {
      final m = o.mevki.name.toLowerCase();
      if (hedef == 'kaleci') return m.contains('kale');
      if (hedef == 'defans') return m.contains('defan');
      if (hedef == 'ortaSaha') return m.contains('orta');
      if (hedef == 'forvet') return m.contains('forvet');
      return false;
    }

    for (final entry in dagilim.entries) {
      var kalan = entry.value;
      for (final o in havuz) {
        if (kalan <= 0) break;
        if (kullanilanIds.contains(o.id)) continue;
        if (mevkiUygun(entry.key, o)) {
          kullanilanIds.add(o.id);
          secilenler.add(o);
          kalan--;
        }
      }
    }

    for (final o in havuz) {
      if (secilenler.length >= 11) break;
      if (kullanilanIds.contains(o.id)) continue;
      kullanilanIds.add(o.id);
      secilenler.add(o);
    }

    return secilenler;
  }

  /// Dizilişi global profilde kaydeder; kadro boşsa tek ana kadroyu 11 oyuncuyla doldurur.
  static Future<void> dizilisKaydetVeKadroHazirla({
    required String ligId,
    required String dizilis,
    bool kadroBosIseOnBirVer = true,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);

    await userRef.set(
      {'seciliDizilis': dizilis},
      SetOptions(merge: true),
    );

    if (kadroBosIseOnBirVer) {
      final kisiselSnap = await _kadroRef(uid).limit(1).get();
      if (kisiselSnap.docs.isEmpty) {
        final onBir = _diziliseGoreOnBirUret(dizilis);
        final batch = _db.batch();
        for (final o in onBir) {
          final oMap = o.toMap();
          oMap['takimId'] = uid;
          oMap['gol'] = 0;
          oMap['sariKart'] = 0;
          oMap['kirmiziKart'] = 0;
          batch.set(_kadroRef(uid).doc(o.id), oMap);
        }
        await batch.commit();
      }
    }

    if (ligId.trim().isNotEmpty) {
      final takimRef = _ligler.doc(ligId).collection('takimlar').doc(uid);
      final takimSnap = await takimRef.get();
      if (takimSnap.exists) {
        await takimRef.update({'dizilis': dizilis});
      }
    }
  }

  static VeriHaritasi _yeniTakim(
    String ad, {
    String dizilis = '4-4-2',
  }) =>
      {
        'ad': ad,
        'dizilis': dizilis,
        'kadro': <String>[],
      };

  static double _yuvarla(double d) => (d * 10).round() / 10;

  static Future<String> ligKur({
    required String ligAdi,
    required String takimAdi,
    bool isGlobal = false,
  }) async {
    var kod = _kodUret();
    while ((await _ligler.where('davetKodu', isEqualTo: kod).limit(1).get())
        .docs
        .isNotEmpty) {
      kod = _kodUret();
    }

    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final userSnap = await userRef.get();
    final userData = userSnap.data() ?? <String, dynamic>{};
    final kayitliDizilis = (userData['seciliDizilis'] ?? '4-4-2').toString();

    await kullaniciProfiliHazirla(
      uid: uid,
      kullaniciAdi: userData['kullaniciAdi']?.toString(),
      email: userData['email']?.toString(),
      seciliDizilis: kayitliDizilis,
    );

    final ligRef = _ligler.doc();
    await ligRef.set({
      'ad': ligAdi,
      'davetKodu': kod,
      'kurucuId': uid,
      'isGlobal': isGlobal,
      'durum': 'kurulum',
      'aktifHafta': 1,
      'toplamHafta': 0,
      'maxUye': maxUye,
      'uyeIdleri': [uid],
      'uyeler': {uid: takimAdi},
      'olusturma': FieldValue.serverTimestamp(),
    });

    await ligRef.collection('takimlar').doc(uid).set(
          _yeniTakim(takimAdi, dizilis: kayitliDizilis),
        );

    return ligRef.id;
  }

  static Future<String> ligeKatil({
    required String kod,
    required String takimAdi,
  }) async {
    final sonuc = await _ligler
        .where('davetKodu', isEqualTo: kod.trim().toUpperCase())
        .limit(1)
        .get();
    if (sonuc.docs.isEmpty) throw LigHatasi('Bu kodla bir lig bulunamadı.');
    return globalLigeKatil(ligId: sonuc.docs.first.id, takimAdi: takimAdi);
  }

  static Future<String> globalLigeKatil({
    required String ligId,
    required String takimAdi,
  }) async {
    if (ligId.trim().isEmpty) throw LigHatasi('Geçersiz lig kimliği.');
    final uid = _uid;
    final ref = _ligler.doc(ligId);
    final userRef = _db.collection('users').doc(uid);
    final userSnap = await userRef.get();
    final userData = userSnap.data() ?? <String, dynamic>{};
    final kayitliDizilis = (userData['seciliDizilis'] ?? '4-4-2').toString();

    await kullaniciProfiliHazirla(
      uid: uid,
      kullaniciAdi: userData['kullaniciAdi']?.toString(),
      email: userData['email']?.toString(),
      seciliDizilis: kayitliDizilis,
    );

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw LigHatasi('Lig bulunamadı.');
      final veri = snap.data()!;
      final uyeIdleri = List<String>.from(veri['uyeIdleri'] as List);

      if (uyeIdleri.contains(uid)) return;
      if (veri['durum'] != 'kurulum') {
        throw LigHatasi('Bu lig başlamış, artık katılamazsın.');
      }
      if (uyeIdleri.length >= (veri['maxUye'] as int)) {
        throw LigHatasi('Lig dolu.');
      }

      tx.update(ref, {
        'uyeIdleri': FieldValue.arrayUnion([uid]),
        'uyeler.$uid': takimAdi,
      });
      tx.set(
        ref.collection('takimlar').doc(uid),
        _yeniTakim(takimAdi, dizilis: kayitliDizilis),
      );
    });

    return ref.id;
  }

  static Future<void> ligdenAyril(String ligId) async {
    if (ligId.trim().isEmpty) return;
    final uid = _uid;
    final ligRef = _ligler.doc(ligId);
    final ligSnap = await ligRef.get();
    if (!ligSnap.exists || ligSnap.data() == null) return;

    final veri = ligSnap.data()!;
    final uyeIdleri = List<String>.from((veri['uyeIdleri'] as List?) ?? []);
    final uyeler = Map<String, dynamic>.from((veri['uyeler'] as Map?) ?? {});
    var kurucuId = (veri['kurucuId'] ?? '').toString();

    uyeIdleri.remove(uid);
    uyeler.remove(uid);

    final batch = _db.batch();
    batch.delete(ligRef.collection('takimlar').doc(uid));

    if (uyeIdleri.isEmpty) {
      final kalanAlt = await Future.wait([
        ligRef.collection('maclar').get(),
        ligRef.collection('takimlar').get(),
        ligRef.collection('oyuncular').get(),
      ]);
      for (final snap in kalanAlt) {
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
      }
      batch.delete(ligRef);
      await batch.commit();
      return;
    }

    if (kurucuId == uid) {
      kurucuId = uyeIdleri.first;
    }

    batch.update(ligRef, {
      'uyeIdleri': uyeIdleri,
      'uyeler': uyeler,
      'kurucuId': kurucuId,
    });

    await batch.commit();
  }

  static Future<void> hesabiSil(String sifre) async {
    final user = FirebaseAuth.instance.currentUser!;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: sifre),
    );
    final ligler =
        await _ligler.where('uyeIdleri', arrayContains: user.uid).get();
    for (final lig in ligler.docs) {
      await ligdenAyril(lig.id);
    }
    final userRef = _db.collection('users').doc(user.uid);
    final altKoleksiyonlar = await Future.wait([
      _kadroRef(user.uid).get(),
      _magazaRef(user.uid).get(),
    ]);
    final batch = _db.batch();
    for (final snap in altKoleksiyonlar) {
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(userRef);
    await batch.commit();
    await user.delete();
  }

  static Future<void> oyuncuAl({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final oyuncuRef = _magazaRef(uid).doc(oyuncuId);
    final kadroRef = _kadroRef(uid);

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final kadroSnap = await kadroRef.get();

      final oyuncu = oyuncuSnap.data();
      final userData = userSnap.data() ?? <String, dynamic>{};

      if (oyuncu == null) throw LigHatasi('Oyuncu bulunamadı.');
      if (oyuncu['takimId'] != null) {
        throw LigHatasi('Bu oyuncu zaten kadrona katıldı.');
      }
      if (kadroSnap.docs.length >= kadroSiniri) {
        throw LigHatasi('Kadro dolu (en fazla $kadroSiniri oyuncu).');
      }

      final butce = _profilBakiyesi(userData);
      final fiyat = (oyuncu['fiyat'] as num).toDouble();
      if (fiyat > butce) throw LigHatasi('Bütçen yetmiyor.');

      final kadroOyuncusu = Map<String, dynamic>.from(oyuncu);
      kadroOyuncusu['takimId'] = uid;

      tx.update(oyuncuRef, {'takimId': uid});
      tx.set(
        userRef,
        {'birlik': _yuvarla(butce - fiyat)},
        SetOptions(merge: true),
      );
      tx.set(kadroRef.doc(oyuncuId), kadroOyuncusu);
    });
  }

  static Future<void> oyuncuSat({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final kadroOyuncuRef = _kadroRef(uid).doc(oyuncuId);
    final magazaOyuncuRef = _magazaRef(uid).doc(oyuncuId);

    if (ligId.trim().isNotEmpty) {
      final ligSnap = await _ligler.doc(ligId).get();
      if (ligSnap.data()?['durum'] == 'devam_ediyor') {
        final kadroSnap = await _kadroRef(uid).get();
        final kalan = kadroSnap.docs
            .where((d) => d.id != oyuncuId)
            .map((d) => Oyuncu.fromMap(d.id, d.data()))
            .toList();
        if (eksikMevkiler(kalan).isNotEmpty) {
          throw LigHatasi(
            'Sezon sürerken bu oyuncuyu satamazsın: kadron 1 kaleci, '
            '4 defans, 4 orta saha ve 2 forvetin altına düşer.',
          );
        }
      }
    }

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(kadroOyuncuRef);
      final oyuncu = oyuncuSnap.data();
      final userData = userSnap.data() ?? <String, dynamic>{};

      if (oyuncu == null) {
        throw LigHatasi('Oyuncu kadroda bulunamadı.');
      }

      final butce = _profilBakiyesi(userData);
      final fiyat = (oyuncu['fiyat'] as num).toDouble();

      final serbestOyuncu = Map<String, dynamic>.from(oyuncu);
      serbestOyuncu['takimId'] = null;

      tx.delete(kadroOyuncuRef);
      tx.set(magazaOyuncuRef, serbestOyuncu, SetOptions(merge: true));
      tx.set(
        userRef,
        {'birlik': _yuvarla(butce + Ekonomi.satisDegeri(fiyat))},
        SetOptions(merge: true),
      );
    });
  }

  static Future<void> oyuncuGelistir({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final oyuncuRef = _kadroRef(uid).doc(oyuncuId);

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final oyuncu = oyuncuSnap.data();

      if (oyuncu == null) {
        throw LigHatasi('Oyuncu kadroda bulunamadı.');
      }

      final guc = oyuncuGucu(oyuncu);
      if (guc >= 100) {
        throw LigHatasi('Oyuncu maksimum 100 güce ulaştı.');
      }

      final maliyet = Ekonomi.gelistirmeMaliyeti(guc);
      final butce = _profilBakiyesi(userSnap.data());
      if (butce < maliyet) {
        throw LigHatasi('Bütçen yetmiyor.');
      }

      int arttir(String alan) =>
          (((oyuncu[alan] as num?)?.toInt() ?? guc) + 1).clamp(1, 100);
      final yeniFiyat =
          _yuvarla(((oyuncu['fiyat'] as num?)?.toDouble() ?? 20.0) * 1.06);

      tx.set(
        userRef,
        {'birlik': _yuvarla(butce - maliyet)},
        SetOptions(merge: true),
      );
      tx.update(oyuncuRef, {
        'guc': guc + 1,
        'hucum': arttir('hucum'),
        'ortaSaha': arttir('ortaSaha'),
        'savunma': arttir('savunma'),
        'kaleci': arttir('kaleci'),
        'fiyat': yeniFiyat,
      });
    });
  }

  static Future<void> oyuncuSaglikYenile({
    required String ligId,
    required String oyuncuId,
    required bool tedaviMi,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final oyuncuRef = _kadroRef(uid).doc(oyuncuId);
    final ucret = tedaviMi ? Ekonomi.tedaviUcreti : Ekonomi.dinlenmeUcreti;

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final oyuncu = oyuncuSnap.data();

      if (oyuncu == null) {
        throw LigHatasi('Oyuncu kadroda bulunamadı.');
      }

      final kondisyon = (oyuncu['kondisyon'] as num?)?.toInt() ?? 100;
      final sakatlik = (oyuncu['sakatMacSayisi'] as num?)?.toInt() ?? 0;
      if (kondisyon >= 100 && sakatlik == 0) {
        throw LigHatasi('Oyuncu zaten tam formda.');
      }

      final butce = _profilBakiyesi(userSnap.data());
      if (butce < ucret) {
        throw LigHatasi('Bütçen yetmiyor.');
      }

      tx.set(
        userRef,
        {'birlik': _yuvarla(butce - ucret)},
        SetOptions(merge: true),
      );
      tx.update(oyuncuRef, {
        'kondisyon': 100,
        'sakatMacSayisi': 0,
      });
    });
  }

  static String _bugun() =>
      DateTime.now().toIso8601String().substring(0, 10);

  static int kalanReklamHakki(Map<String, dynamic>? takim) {
    if (takim == null) return 0;
    if (takim['reklamGunu'] != _bugun()) return Ekonomi.gunlukReklamSiniri;
    final izlenen = (takim['reklamSayisi'] as num?)?.toInt() ?? 0;
    return max(0, Ekonomi.gunlukReklamSiniri - izlenen);
  }

  static Future<void> reklamOdulu(String ligId) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);

    if (ligId.trim().isEmpty) {
      await _db.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        final data = userSnap.data() ?? <String, dynamic>{};
        final bugun = _bugun();
        final izlenen =
            data['reklamGunu'] == bugun ? ((data['reklamSayisi'] as num?)?.toInt() ?? 0) : 0;
        if (izlenen >= Ekonomi.gunlukReklamSiniri) {
          throw LigHatasi('Bugünkü reklam hakkın doldu.');
        }
        final mevcutBakiye = _profilBakiyesi(data);
        tx.set(
          userRef,
          {
            'birlik': _yuvarla(mevcutBakiye + Ekonomi.reklamOdulu),
            'reklamGunu': bugun,
            'reklamSayisi': izlenen + 1,
          },
          SetOptions(merge: true),
        );
      });
      return;
    }

    final takimRef = _ligler.doc(ligId).collection('takimlar').doc(uid);
    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final takim = (await tx.get(takimRef)).data();
      if (takim == null) throw LigHatasi('Takımın bulunamadı.');
      final kalan = kalanReklamHakki(takim);
      if (kalan <= 0) throw LigHatasi('Bugünkü reklam hakkın doldu.');
      final mevcutBakiye = _profilBakiyesi(userSnap.data());
      tx.set(
        userRef,
        {'birlik': _yuvarla(mevcutBakiye + Ekonomi.reklamOdulu)},
        SetOptions(merge: true),
      );
      tx.update(takimRef, {
        'reklamGunu': _bugun(),
        'reklamSayisi': Ekonomi.gunlukReklamSiniri - kalan + 1,
      });
    });
  }

  static Future<void> sezonuBaslat(String ligId) async {
    if (ligId.trim().isEmpty) throw LigHatasi('Lig bulunamadı.');
    final ligDoc = await _ligler.doc(ligId).get();
    if (!ligDoc.exists) throw LigHatasi('Lig bulunamadı.');
    final ligData = ligDoc.data()!;

    if (ligData['kurucuId'] != _uid) {
      throw LigHatasi('Yalnızca lig kurucusu sezonu başlatabilir.');
    }
    if (ligData['durum'] != 'kurulum') {
      throw LigHatasi('Bu ligde sezon zaten başlatılmış.');
    }

    final uyeler = Map<String, dynamic>.from(ligData['uyeler'] as Map);
    final takimIdleri = List<String>.from(ligData['uyeIdleri'] as List);

    if (takimIdleri.length < 2) {
      throw LigHatasi('Sezonu başlatmak için en az 2 takım gereklidir.');
    }

    for (final uyeId in takimIdleri) {
      final takimAdi = uyeler[uyeId] ?? 'Takım';
      final kadroSnap = await _kadroRef(uyeId).get();
      final kadroOyuncular = kadroSnap.docs
          .map((doc) => Oyuncu.fromMap(doc.id, doc.data()))
          .toList();

      final eksikler = eksikMevkiler(kadroOyuncular);
      if (eksikler.isNotEmpty) {
        throw LigHatasi(
          '$takimAdi kadrosunu tamamlamadı:\n${eksikler.join(', ')}',
        );
      }
    }

    final fikstur = fiksturUret(takimIdleri, ciftDevre: true);

    final batch = _db.batch();
    final maclarRef = _ligler.doc(ligId).collection('maclar');

    var macSayaci = 1;
    for (var h = 0; h < fikstur.length; h++) {
      final haftaNo = h + 1;
      for (final mac in fikstur[h]) {
        final evId = mac.$1;
        final depId = mac.$2;
        final evAd = uyeler[evId] as String? ?? 'Ev';
        final depAd = uyeler[depId] as String? ?? 'Dep';

        final yeniMacRef = maclarRef.doc('mac_$macSayaci');
        batch.set(yeniMacRef, {
          'hafta': haftaNo,
          'evId': evId,
          'depId': depId,
          'evAd': evAd,
          'depAd': depAd,
          'oynandi': false,
          'evGol': null,
          'depGol': null,
          'olaylar': [],
        });
        macSayaci++;
      }
    }

    batch.update(_ligler.doc(ligId), {
      'durum': 'devam_ediyor',
      'aktifHafta': 1,
      'toplamHafta': fikstur.length,
    });

    await batch.commit();
  }

  static Future<List<Mac>> haftayiOyna(String ligId) async {
    if (ligId.trim().isEmpty) throw LigHatasi('Lig bulunamadı.');
    final ligDoc = await _ligler.doc(ligId).get();
    if (!ligDoc.exists) throw LigHatasi('Lig bulunamadı.');
    final ligData = ligDoc.data()!;

    if (ligData['kurucuId'] != _uid) {
      throw LigHatasi('Yalnızca lig kurucusu haftayı simüle edebilir.');
    }
    if (ligData['durum'] != 'devam_ediyor') {
      throw LigHatasi('Lig devam etmiyor.');
    }

    final aktifHafta = ligData['aktifHafta'] as int? ?? 1;
    final toplamHafta = ligData['toplamHafta'] as int? ?? 1;

    final maclarRef = _ligler.doc(ligId).collection('maclar');
    final haftaMaclariSnap = await maclarRef
        .where('hafta', isEqualTo: aktifHafta)
        .where('oynandi', isEqualTo: false)
        .get();

    if (haftaMaclariSnap.docs.isEmpty) {
      throw LigHatasi('$aktifHafta. hafta maçları zaten oynandı.');
    }

    final uyeIdleri = List<String>.from((ligData['uyeIdleri'] as List?) ?? const []);
    final takimGucleri = <String, TakimGucu>{};
    final takimKadrolari = <String, List<Oyuncu>>{};
    final kullaniciBakiyeleri = <String, double>{};

    for (final uyeId in uyeIdleri) {
      final kadroSnap = await _kadroRef(uyeId).get();
      final kadro = kadroSnap.docs
          .map((doc) => Oyuncu.fromMap(doc.id, doc.data()))
          .toList();
      takimKadrolari[uyeId] = kadro;
      takimGucleri[uyeId] = takimGucuHesapla(kadro);

      if (!uyeId.startsWith('bot_')) {
        final uSnap = await _db.collection('users').doc(uyeId).get();
        kullaniciBakiyeleri[uyeId] = _profilBakiyesi(uSnap.data());
      }
    }

    final sim = MacSimulatoru();
    final rnd = Random();
    final sakatlar = <String, int>{};
    final oynayanlar = <String>{};
    final batch = _db.batch();
    final oynananMaclar = <Mac>[];

    final golArtislari = <String, int>{};
    final sariArtislari = <String, int>{};
    final kirmiziArtislari = <String, int>{};

    for (final macDoc in haftaMaclariSnap.docs) {
      final m = macDoc.data();
      final evId = m['evId'] as String;
      final depId = m['depId'] as String;
      final evAd = m['evAd'] as String;
      final depAd = m['depAd'] as String;

      final evGuc = takimGucleri[evId] ?? const TakimGucu(50, 50);
      final depGuc = takimGucleri[depId] ?? const TakimGucu(50, 50);
      final evTumKadro = takimKadrolari[evId] ?? <Oyuncu>[];
      final depTumKadro = takimKadrolari[depId] ?? <Oyuncu>[];
      final evKadro = ilkOnbir(evTumKadro);
      final depKadro = ilkOnbir(depTumKadro);
      oynayanlar.addAll([...evKadro, ...depKadro].map((o) => o.id));

      final detayliSonuc = sim.detayliOyna(
        evId: evId,
        evAd: evAd,
        evGuc: evGuc,
        evKadro: evKadro,
        depId: depId,
        depAd: depAd,
        depGuc: depGuc,
        depKadro: depKadro,
      );

      sakatlar.addAll(detayliSonuc.sakatlar);

      final evGelir =
          Ekonomi.macGeliri(detayliSonuc.evGol, detayliSonuc.depGol);
      final depGelir =
          Ekonomi.macGeliri(detayliSonuc.depGol, detayliSonuc.evGol);
      double maasToplami(List<Oyuncu> kadro) =>
          _yuvarla(kadro.fold(0.0, (t, o) => t + Ekonomi.maas(o.genel)));
      final evMaas = maasToplami(evTumKadro);
      final depMaas = maasToplami(depTumKadro);

      for (final (takimId, net) in [
        (evId, evGelir - evMaas),
        (depId, depGelir - depMaas),
      ]) {
        final mevcut = kullaniciBakiyeleri[takimId];
        if (mevcut == null) continue;
        final yeni = _yuvarla(max(0.0, mevcut + net));
        kullaniciBakiyeleri[takimId] = yeni;
        batch.set(
          _db.collection('users').doc(takimId),
          {'birlik': yeni},
          SetOptions(merge: true),
        );
      }

      for (final olay in detayliSonuc.olaylar) {
        final oId = olay.oyuncuId;
        if (oId == null) continue;
        if (olay.tip == OlayTipi.gol) {
          golArtislari[oId] = (golArtislari[oId] ?? 0) + 1;
        } else if (olay.tip == OlayTipi.sariKart) {
          sariArtislari[oId] = (sariArtislari[oId] ?? 0) + 1;
        } else if (olay.tip == OlayTipi.kirmiziKart) {
          kirmiziArtislari[oId] = (kirmiziArtislari[oId] ?? 0) + 1;
        }
      }

      batch.update(macDoc.reference, {
        'oynandi': true,
        'evGol': detayliSonuc.evGol,
        'depGol': detayliSonuc.depGol,
        'olaylar': detayliSonuc.olaylar.map((o) => o.toMap()).toList(),
        'evGelir': evGelir,
        'depGelir': depGelir,
        'evMaas': evMaas,
        'depMaas': depMaas,
      });

      oynananMaclar.add(
        Mac(
          id: macDoc.id,
          hafta: aktifHafta,
          evId: evId,
          depId: depId,
          evAd: evAd,
          depAd: depAd,
          oynandi: true,
          evGol: detayliSonuc.evGol,
          depGol: detayliSonuc.depGol,
          olaylar: detayliSonuc.olaylar,
          evGelir: evGelir,
          depGelir: depGelir,
          evMaas: evMaas,
          depMaas: depMaas,
        ),
      );
    }

    for (final entry in takimKadrolari.entries) {
      final uyeId = entry.key;
      final kadroRef = _kadroRef(uyeId);
      for (final o in entry.value) {
        final oynadi = oynayanlar.contains(o.id);
        final durum = macSonrasiDurum(
          o,
          oynadi: oynadi,
          rnd: rnd,
          yeniSakatlik: sakatlar[o.id],
        );
        final guncelleme = <String, dynamic>{
          'kondisyon': durum.kondisyon,
          'sakatMacSayisi': durum.sakatMacSayisi,
        };
        if (golArtislari.containsKey(o.id)) {
          guncelleme['gol'] = FieldValue.increment(golArtislari[o.id]!);
        }
        if (sariArtislari.containsKey(o.id)) {
          guncelleme['sariKart'] = FieldValue.increment(sariArtislari[o.id]!);
        }
        if (kirmiziArtislari.containsKey(o.id)) {
          guncelleme['kirmiziKart'] = FieldValue.increment(kirmiziArtislari[o.id]!);
        }
        batch.update(kadroRef.doc(o.id), guncelleme);
      }
    }

    if (aktifHafta < toplamHafta) {
      batch.update(_ligler.doc(ligId), {'aktifHafta': aktifHafta + 1});
    } else {
      batch.update(_ligler.doc(ligId), {'durum': 'bitti'});
    }

    await batch.commit();
    return oynananMaclar;
  }

  static Future<void> ligiSil(String ligId) async {
    if (ligId.trim().isEmpty) throw LigHatasi('Lig bulunamadı.');
    final ligRef = _ligler.doc(ligId);
    final ligDoc = await ligRef.get();
    if (!ligDoc.exists) throw LigHatasi('Lig bulunamadı.');

    if (ligDoc.data()?['kurucuId'] != _uid) {
      throw LigHatasi('Yalnızca lig kurucusu ligi silebilir.');
    }

    final sonuclar = await Future.wait([
      ligRef.collection('maclar').get(),
      ligRef.collection('takimlar').get(),
      ligRef.collection('oyuncular').get(),
    ]);

    final batch = _db.batch();
    for (final snap in sonuclar) {
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(ligRef);
    await batch.commit();
  }

  static Stream<List<Mac>> maclar(String ligId) {
    if (ligId.trim().isEmpty) return Stream.value(const <Mac>[]);
    return _ligler
        .doc(ligId)
        .collection('maclar')
        .orderBy('hafta')
        .snapshots()
        .map((s) => s.docs.map((d) => Mac.fromMap(d.id, d.data())).toList());
  }

  static Stream<LigSorgusu> benimLigler() =>
      _ligler.where('uyeIdleri', arrayContains: _uid).snapshots();

  static Stream<LigSorgusu> globalLigler() => _ligler
      .where('isGlobal', isEqualTo: true)
      .where('durum', isEqualTo: 'kurulum')
      .snapshots();

  static Stream<LigBelgesi> lig(String id) {
    if (id.trim().isEmpty) return const Stream.empty();
    return _ligler.doc(id).snapshots();
  }

  static Stream<LigSorgusu> oyuncular(String ligId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();
    kullaniciMagazaHavuzuHazirla(user.uid);
    return _magazaRef(user.uid).snapshots();
  }

  static Stream<LigBelgesi> benimTakim(String ligId) {
    if (ligId.trim().isEmpty) return const Stream.empty();
    return _ligler.doc(ligId).collection('takimlar').doc(_uid).snapshots();
  }

  static Stream<LigSorgusu> benimOyuncularim(String ligId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();
    return _kadroRef(user.uid).snapshots();
  }
}