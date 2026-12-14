# OnBirlik

Flutter ve Firebase ile yazılmış çok oyunculu futbol menajerlik oyunu.

- Özel veya global lig kurma, davet koduyla katılma (en fazla 5 takım)
- 100 Birlik bütçeyle transfer (kadro en fazla 15 oyuncu)
- Maç geliri (galibiyet 22, beraberlik 17, yenilgi 13) ve maç başı maaş
- Ödüllü reklam (+3 Birlik, günde 5)
- Yorgunluk, sakatlık ve otomatik ilk 11
- Oyuncu geliştirme, satış (fiyatın %70'i), dinlendirme ve tedavi
- Çift devreli fikstür, spiker anlatımlı maç, puan tablosu, gol ve kart istatistikleri

## Çalıştırma

```bash
flutter pub get
flutter test
flutter run
```

## Firestore güvenlik kuralları

```bash
firebase deploy --only firestore:rules
```

Bu komut Firebase Console'daki mevcut kuralların üzerine yazar.
Bütçe ve transfer hesabı hâlâ istemcide yapıldığı için kurallar hileyi
tamamen engellemez; bunun için hesapların Cloud Functions'a taşınması gerekir.

## Release imzalama

`android/key.properties` dosyası yoksa debug anahtarı kullanılır.

```properties
storeFile=/tam/yol/onbirlik.jks
storePassword=...
keyAlias=onbirlik
keyPassword=...
```

Bu dosyayı ve anahtarı repoya ekleme.

## Yayından önce

1. `lib/screens/yasal_ekranlar.dart`: veri sorumlusu adı ve iletişim e-postası.
2. AdMob uygulama kimlikleri: `AndroidManifest.xml` ve `ios/Runner/Info.plist`.
3. Reklam birimi kimlikleri:
   `flutter build apk --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-.../...`
4. Gizlilik politikasını herkese açık bir web adresinde de yayımla (mağaza ister).
