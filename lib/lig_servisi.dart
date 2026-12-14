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

  static const maxUye = 5;
  static const baslangicButcesi = 100.0;
  static const kadroSiniri = 15;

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

  static VeriHaritasi _yeniTakim(String ad) => {
        'ad': ad,
        'butce': baslangicButcesi,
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
    final ligRef = _ligler.doc();
    final havuz = OyuncuUretici(seed: Random().nextInt(1 << 30)).havuzUret();

    final batch = _db.batch();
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
    batch.set(ligRef.collection('takimlar').doc(uid), _yeniTakim(takimAdi));
    for (final o in havuz) {
      final oMap = o.toMap();
      oMap['gol'] = 0;
      oMap['sariKart'] = 0;
      oMap['kirmiziKart'] = 0;
      batch.set(ligRef.collection('oyuncular').doc(o.id), oMap);
    }
    await batch.commit();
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
    final uid = _uid;
    final ref = _ligler.doc(ligId);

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
      tx.set(ref.collection('takimlar').doc(uid), _yeniTakim(takimAdi));
    });
    return ref.id;
  }

  static Future<void> ligdenAyril(String ligId) async {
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

  /// Önce şifreyle yeniden doğrular, liglerden çıkar, sonra hesabı siler.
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
    await user.delete();
  }

  static Future<void> oyuncuAl({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    await _db.runTransaction((tx) async {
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

      final kadro = List<String>.from(takim['kadro'] as List);
      final butce = (takim['butce'] as num).toDouble();
      final fiyat = (oyuncu['fiyat'] as num).toDouble();

      if (kadro.length >= kadroSiniri) {
        throw LigHatasi('Kadro dolu (en fazla $kadroSiniri oyuncu).');
      }
      if (fiyat > butce) throw LigHatasi('Bütçen yetmiyor.');

      tx.update(oyuncuRef, {'takimId': uid});
      tx.update(takimRef, {
        'butce': _yuvarla(butce - fiyat),
        'kadro': FieldValue.arrayUnion([oyuncuId]),
      });
    });
  }

  static Future<void> oyuncuSat({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    // Sezon sürerken kadro, maça çıkabilecek durumda kalmalı.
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

      final butce = (takim['butce'] as num).toDouble();
      final fiyat = (oyuncu['fiyat'] as num).toDouble();

      tx.update(oyuncuRef, {'takimId': null});
      tx.update(takimRef, {
        'butce': _yuvarla(butce + Ekonomi.satisDegeri(fiyat)),
        'kadro': FieldValue.arrayRemove([oyuncuId]),
      });
    });
  }

  static Future<void> oyuncuGelistir({
    required String ligId,
    required String oyuncuId,
  }) async {
    final uid = _uid;
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);

    await _db.runTransaction((tx) async {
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
      final butce = (takim['butce'] as num).toDouble();
      if (butce < maliyet) {
        throw LigHatasi('Bütçen yetmiyor.');
      }

      int arttir(String alan) =>
          (((oyuncu[alan] as num?)?.toInt() ?? guc) + 1).clamp(1, 100);
      final yeniFiyat =
          _yuvarla(((oyuncu['fiyat'] as num?)?.toDouble() ?? 20.0) * 1.06);

      tx.update(takimRef, {'butce': _yuvarla(butce - maliyet)});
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
    final lig = _ligler.doc(ligId);
    final oyuncuRef = lig.collection('oyuncular').doc(oyuncuId);
    final takimRef = lig.collection('takimlar').doc(uid);
    final ucret = tedaviMi ? Ekonomi.tedaviUcreti : Ekonomi.dinlenmeUcreti;

    await _db.runTransaction((tx) async {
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

      final butce = (takim['butce'] as num).toDouble();
      if (butce < ucret) {
        throw LigHatasi('Bütçen yetmiyor.');
      }

      tx.update(takimRef, {'butce': _yuvarla(butce - ucret)});
      tx.update(oyuncuRef, {
        'kondisyon': 100,
        'sakatMacSayisi': 0,
      });
    });
  }

  static String _bugun() =>
      DateTime.now().toIso8601String().substring(0, 10);

  /// Takım belgesine göre bugün kalan reklam hakkı.
  static int kalanReklamHakki(Map<String, dynamic>? takim) {
    if (takim == null) return 0;
    if (takim['reklamGunu'] != _bugun()) return Ekonomi.gunlukReklamSiniri;
    final izlenen = (takim['reklamSayisi'] as num?)?.toInt() ?? 0;
    return max(0, Ekonomi.gunlukReklamSiniri - izlenen);
  }

  /// Ödüllü reklam sonuna kadar izlendikten sonra çağrılır.
  static Future<void> reklamOdulu(String ligId) async {
    final takimRef = _ligler.doc(ligId).collection('takimlar').doc(_uid);
    await _db.runTransaction((tx) async {
      final takim = (await tx.get(takimRef)).data();
      if (takim == null) throw LigHatasi('Takımın bulunamadı.');
      final kalan = kalanReklamHakki(takim);
      if (kalan <= 0) throw LigHatasi('Bugünkü reklam hakkın doldu.');
      tx.update(takimRef, {
        'butce': _yuvarla(
            (takim['butce'] as num).toDouble() + Ekonomi.reklamOdulu),
        'reklamGunu': _bugun(),
        'reklamSayisi': Ekonomi.gunlukReklamSiniri - kalan + 1,
      });
    });
  }

  static Future<void> sezonuBaslat(String ligId) async {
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
    final butceler = {
      for (final doc in takimlarSnap.docs)
        doc.id: (doc.data()['butce'] as num).toDouble(),
    };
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

      // Ligden ayrılmış takımların belgesi olmadığı için atlanır.
      for (final (takimId, net) in [
        (evId, evGelir - evMaas),
        (depId, depGelir - depMaas),
      ]) {
        final butce = butceler[takimId];
        if (butce == null) continue;
        // increment: aynı anda yapılan transferin üzerine yazmaz.
        batch.update(_ligler.doc(ligId).collection('takimlar').doc(takimId), {
          'butce': FieldValue.increment(_yuvarla(max(net, -butce))),
        });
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
    // Kadrodaki herkesin kondisyonu güncellenir (bay geçen takım dinlenir).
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

  static Stream<List<Mac>> maclar(String ligId) => _ligler
      .doc(ligId)
      .collection('maclar')
      .orderBy('hafta')
      .snapshots()
      .map((s) => s.docs.map((d) => Mac.fromMap(d.id, d.data())).toList());

  static Stream<LigSorgusu> benimLigler() =>
      _ligler.where('uyeIdleri', arrayContains: _uid).snapshots();

  static Stream<LigSorgusu> globalLigler() => _ligler
      .where('isGlobal', isEqualTo: true)
      .where('durum', isEqualTo: 'kurulum')
      .snapshots();

  static Stream<LigBelgesi> lig(String id) => _ligler.doc(id).snapshots();

  static Stream<LigSorgusu> oyuncular(String ligId) =>
      _ligler.doc(ligId).collection('oyuncular').snapshots();

  static Stream<LigBelgesi> benimTakim(String ligId) =>
      _ligler.doc(ligId).collection('takimlar').doc(_uid).snapshots();

  static Stream<LigSorgusu> benimOyuncularim(String ligId) => _ligler
      .doc(ligId)
      .collection('oyuncular')
      .where('takimId', isEqualTo: _uid)
      .snapshots();
}