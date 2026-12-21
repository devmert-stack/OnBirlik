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
    final magazaRef =
        _db.collection('users').doc(uid).collection('magazaHavuzu');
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
            : null;
    if (aktifDizilis != null) {
      final baslangicKadroSnap = await ref.collection('baslangicKadrosu').get();
      if (baslangicKadroSnap.docs.isEmpty) {
        final onBirOyuncu = _diziliseGoreOnBirUret(aktifDizilis);
        final batch = _db.batch();
        for (final o in onBirOyuncu) {
          final oMap = o.toMap();
          oMap['takimId'] = uid;
          oMap['gol'] = 0;
          oMap['sariKart'] = 0;
          oMap['kirmiziKart'] = 0;
          batch.set(ref.collection('baslangicKadrosu').doc(o.id), oMap);
        }
        await batch.commit();
      }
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

  /// Dizilişi veritabanına kaydeder; kadro boşsa seçilen dizilişe göre 11 oyuncuyu atar.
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

    if (ligId.trim().isEmpty) {
      if (kadroBosIseOnBirVer) {
        final kisiselSnap = await userRef.collection('baslangicKadrosu').get();
        if (kisiselSnap.docs.isEmpty) {
          final onBir = _diziliseGoreOnBirUret(dizilis);
          final batch = _db.batch();
          for (final o in onBir) {
            final oMap = o.toMap();
            oMap['takimId'] = uid;
            oMap['gol'] = 0;
            oMap['sariKart'] = 0;
            oMap['kirmiziKart'] = 0;
            batch.set(userRef.collection('baslangicKadrosu').doc(o.id), oMap);
          }
          await batch.commit();
        }
      }
      return;
    }

    final ligRef = _ligler.doc(ligId);
    final takimRef = ligRef.collection('takimlar').doc(uid);
    final takimSnap = await takimRef.get();

    final batch = _db.batch();
    if (!takimSnap.exists) {
      batch.set(takimRef, _yeniTakim('Takımım', dizilis: dizilis));
    } else {
      batch.update(takimRef, {'dizilis': dizilis});
    }

    final mevcutKadroSnap = await ligRef
        .collection('oyuncular')
        .where('takimId', isEqualTo: uid)
        .get();

    if (kadroBosIseOnBirVer && mevcutKadroSnap.docs.isEmpty) {
      final dagilim = dizilisMevkiDagilimi(dizilis);
      final serbestSnap = await ligRef
          .collection('oyuncular')
          .where('takimId', isNull: true)
          .get();

      final secilenIdler = <String>[];
      final kullanilanDocIds = <String>{};

      bool mevkiUygun(String mevkiAdi, dynamic rawMevki) {
        final m = (rawMevki ?? '').toString().toLowerCase();
        if (mevkiAdi == 'kaleci') {
          return m == 'kaleci' || m.contains('kale') || m == 'kl';
        }
        if (mevkiAdi == 'defans') {
          return m == 'defans' || m.contains('defan') || m == 'def';
        }
        if (mevkiAdi == 'ortaSaha') {
          return m == 'ortasaha' || m.contains('orta') || m == 'os';
        }
        if (mevkiAdi == 'forvet') {
          return m == 'forvet' || m.contains('forvet') || m == 'for';
        }
        return false;
      }

      for (final entry in dagilim.entries) {
        var adet = entry.value;
        for (final doc in serbestSnap.docs) {
          if (adet <= 0) break;
          if (kullanilanDocIds.contains(doc.id)) continue;
          if (mevkiUygun(entry.key, doc.data()['mevki'])) {
            kullanilanDocIds.add(doc.id);
            secilenIdler.add(doc.id);
            batch.update(doc.reference, {'takimId': uid});
            adet--;
          }
        }
      }

      for (final doc in serbestSnap.docs) {
        if (secilenIdler.length >= 11) break;
        if (kullanilanDocIds.contains(doc.id)) continue;
        kullanilanDocIds.add(doc.id);
        secilenIdler.add(doc.id);
        batch.update(doc.reference, {'takimId': uid});
      }

      if (secilenIdler.length < 11) {
        final uretilenler = _diziliseGoreOnBirUret(dizilis);
        for (final o in uretilenler) {
          if (secilenIdler.length >= 11) break;
          if (kullanilanDocIds.contains(o.id)) continue;
          final oMap = o.toMap();
          oMap['takimId'] = uid;
          oMap['gol'] = 0;
          oMap['sariKart'] = 0;
          oMap['kirmiziKart'] = 0;
          kullanilanDocIds.add(o.id);
          secilenIdler.add(o.id);
          batch.set(ligRef.collection('oyuncular').doc(o.id), oMap);
        }
      }

      batch.set(
        takimRef,
        {
          'dizilis': dizilis,
          'kadro': secilenIdler,
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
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

    final ligRef = _ligler.doc();
    final havuz = OyuncuUretici(seed: Random().nextInt(1 << 30)).havuzUret();

    final batch = _db.batch();
    if (!userSnap.exists || userData['birlik'] == null) {
      batch.set(
        userRef,
        {'birlik': _profilBakiyesi(userData)},
        SetOptions(merge: true),
      );
    }
    batch.set(ligRef, {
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
    batch.set(
      ligRef.collection('takimlar').doc(uid),
      _yeniTakim(takimAdi, dizilis: kayitliDizilis),
    );
    for (final o in havuz) {
      final oMap = o.toMap();
      oMap['gol'] = 0;
      oMap['sariKart'] = 0;
      oMap['kirmiziKart'] = 0;
      batch.set(ligRef.collection('oyuncular').doc(o.id), oMap);
    }
    await batch.commit();

    await dizilisKaydetVeKadroHazirla(
      ligId: ligRef.id,
      dizilis: kayitliDizilis,
      kadroBosIseOnBirVer: true,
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

      if (!userSnap.exists || userData['birlik'] == null) {
        tx.set(
          userRef,
          {'birlik': _profilBakiyesi(userData)},
          SetOptions(merge: true),
        );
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

    await dizilisKaydetVeKadroHazirla(
      ligId: ref.id,
      dizilis: kayitliDizilis,
      kadroBosIseOnBirVer: true,
    );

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

    final oyuncularSnap = await ligRef
        .collection('oyuncular')
        .where('takimId', isEqualTo: uid)
        .get();

    final batch = _db.batch();
    for (final doc in oyuncularSnap.docs) {
      batch.update(doc.reference, {'takimId': null});
    }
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
      userRef.collection('baslangicKadrosu').get(),
      userRef.collection('magazaHavuzu').get(),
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

    // Ligsiz mod: kullanıcının tek bakiyesi ve mağaza havuzundan transfer
    if (ligId.trim().isEmpty) {
      final oyuncuRef = userRef.collection('magazaHavuzu').doc(oyuncuId);
      final kadroRef = userRef.collection('baslangicKadrosu');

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
      return;
    }

    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final takimSnap = await tx.get(takimRef);
      final oyuncu = oyuncuSnap.data();
      final takim = takimSnap.data();

      if (oyuncu == null) throw LigHatasi('Oyuncu bulunamadı.');
      if (takim == null) {
        throw LigHatasi('Takımın bulunamadı.');
      }
      if (oyuncu['takimId'] != null) {
        throw LigHatasi('Bu oyuncu az önce başka takıma geçti.');
      }

      final kadro = List<String>.from((takim['kadro'] as List?) ?? const []);
      final butce = _profilBakiyesi(userSnap.data());
      final fiyat = (oyuncu['fiyat'] as num).toDouble();

      if (kadro.length >= kadroSiniri) {
        throw LigHatasi('Kadro dolu (en fazla $kadroSiniri oyuncu).');
      }
      if (fiyat > butce) throw LigHatasi('Bütçen yetmiyor.');

      tx.update(oyuncuRef, {'takimId': uid});
      tx.set(
        userRef,
        {'birlik': _yuvarla(butce - fiyat)},
        SetOptions(merge: true),
      );
      tx.update(takimRef, {
        'kadro': FieldValue.arrayUnion([oyuncuId]),
      });
    });
  }

  static Future<void> oyuncuSat({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);

    // Ligsiz mod: kişisel kadrodan satış
    if (ligId.trim().isEmpty) {
      final kadroOyuncuRef =
          userRef.collection('baslangicKadrosu').doc(oyuncuId);
      final magazaOyuncuRef = userRef.collection('magazaHavuzu').doc(oyuncuId);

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
      return;
    }

    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    final ligSnap = await lig.get();
    if (ligSnap.data()?['durum'] == 'devam_ediyor') {
      final kadroSnap = await lig
          .collection('oyuncular')
          .where('takimId', isEqualTo: uid)
          .get();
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

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final takimSnap = await tx.get(takimRef);
      final oyuncu = oyuncuSnap.data();
      final takim = takimSnap.data();

      if (oyuncu == null || takim == null) {
        throw LigHatasi('Oyuncu ya da takım bulunamadı.');
      }
      if (oyuncu['takimId'] != uid) {
        throw LigHatasi('Bu oyuncu senin takımında değil.');
      }

      final butce = _profilBakiyesi(userSnap.data());
      final fiyat = (oyuncu['fiyat'] as num).toDouble();

      tx.update(oyuncuRef, {'takimId': null});
      tx.set(
        userRef,
        {'birlik': _yuvarla(butce + Ekonomi.satisDegeri(fiyat))},
        SetOptions(merge: true),
      );
      tx.update(takimRef, {
        'kadro': FieldValue.arrayRemove([oyuncuId]),
      });
    });
  }

  static Future<void> oyuncuGelistir({
    required String ligId,
    required String oyuncuId,
  }) async {
    if (ligId.trim().isEmpty) {
      throw LigHatasi('Aktif bir lig bulunamadı.');
    }
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final takimSnap = await tx.get(takimRef);
      final oyuncu = oyuncuSnap.data();
      final takim = takimSnap.data();

      if (oyuncu == null || takim == null) {
        throw LigHatasi('Oyuncu ya da takım bulunamadı.');
      }
      if (oyuncu['takimId'] != uid) {
        throw LigHatasi('Bu oyuncu senin takımında değil.');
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
    if (ligId.trim().isEmpty) {
      throw LigHatasi('Aktif bir lig bulunamadı.');
    }
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);
    final ucret = tedaviMi ? Ekonomi.tedaviUcreti : Ekonomi.dinlenmeUcreti;

    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final oyuncuSnap = await tx.get(oyuncuRef);
      final takimSnap = await tx.get(takimRef);
      final oyuncu = oyuncuSnap.data();
      final takim = takimSnap.data();

      if (oyuncu == null || takim == null) {
        throw LigHatasi('Oyuncu ya da takım bulunamadı.');
      }
      if (oyuncu['takimId'] != uid) {
        throw LigHatasi('Bu oyuncu senin takımında değil.');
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
    if (ligId.trim().isEmpty) {
      throw LigHatasi('Ödül için önce bir lige katılmalısın.');
    }
    final uid = _uid;
    final userRef = _db.collection('users').doc(uid);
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

    final oyuncularSnap = await _ligler.doc(ligId).collection('oyuncular').get();
    final oyuncuHaritasi = {
      for (final doc in oyuncularSnap.docs)
        doc.id: Oyuncu.fromMap(doc.id, doc.data())
    };

    final takimlarSnap = await _ligler.doc(ligId).collection('takimlar').get();
    for (final doc in takimlarSnap.docs) {
      final takimVeri = doc.data();
      final takimAdi = takimVeri['ad'] ?? uyeler[doc.id] ?? 'Takım';
      final kadroIdleri =
          List<String>.from((takimVeri['kadro'] as List?) ?? []);

      final kadroOyuncular = kadroIdleri
          .map((id) => oyuncuHaritasi[id])
          .whereType<Oyuncu>()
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

    final oyuncularSnap = await _ligler.doc(ligId).collection('oyuncular').get();
    final oyuncuHaritasi = {
      for (final doc in oyuncularSnap.docs)
        doc.id: Oyuncu.fromMap(doc.id, doc.data())
    };

    final takimlarSnap = await _ligler.doc(ligId).collection('takimlar').get();
    final takimGucleri = <String, TakimGucu>{};
    final takimKadrolari = <String, List<Oyuncu>>{};

    for (final doc in takimlarSnap.docs) {
      final kadroIdleri =
          List<String>.from((doc.data()['kadro'] as List?) ?? []);
      final kadro = kadroIdleri
          .map((id) => oyuncuHaritasi[id])
          .whereType<Oyuncu>()
          .toList();
      takimKadrolari[doc.id] = kadro;
      takimGucleri[doc.id] = takimGucuHesapla(kadro);
    }

    final sim = MacSimulatoru();
    final rnd = Random();
    final sakatlar = <String, int>{};
    final oynayanlar = <String>{};
    final oynayanTakimlar = <String>{};
    final batch = _db.batch();
    final oynananMaclar = <Mac>[];

    final golArtislari = <String, int>{};
    final sariArtislari = <String, int>{};
    final kirmiziArtislari = <String, int>{};

    final uyeIdleri = List<String>.from((ligData['uyeIdleri'] as List?) ?? const []);
    final kullaniciBakiyeleri = <String, double>{};
    for (final uyeId in uyeIdleri) {
      if (uyeId.startsWith('bot_')) continue;
      final uSnap = await _db.collection('users').doc(uyeId).get();
      kullaniciBakiyeleri[uyeId] = _profilBakiyesi(uSnap.data());
    }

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
      oynayanTakimlar.addAll([evId, depId]);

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

    final oyuncularRef = _ligler.doc(ligId).collection('oyuncular');
    for (final o in takimKadrolari.values.expand((k) => k)) {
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
      batch.update(oyuncularRef.doc(o.id), guncelleme);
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
    if (ligId.trim().isEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return const Stream.empty();
      kullaniciMagazaHavuzuHazirla(user.uid);
      return _db
          .collection('users')
          .doc(user.uid)
          .collection('magazaHavuzu')
          .snapshots();
    }
    return _ligler.doc(ligId).collection('oyuncular').snapshots();
  }

  static Stream<LigBelgesi> benimTakim(String ligId) {
    if (ligId.trim().isEmpty) return const Stream.empty();
    return _ligler.doc(ligId).collection('takimlar').doc(_uid).snapshots();
  }

  static Stream<LigSorgusu> benimOyuncularim(String ligId) {
    if (ligId.trim().isEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return const Stream.empty();
      return _db
          .collection('users')
          .doc(user.uid)
          .collection('baslangicKadrosu')
          .snapshots();
    }
    return _ligler
        .doc(ligId)
        .collection('oyuncular')
        .where('takimId', isEqualTo: _uid)
        .snapshots();
  }
}