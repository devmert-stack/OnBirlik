import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Ödüllü reklamlar. Varsayılan kimlikler Google'ın TEST kimlikleridir.
/// Yayına çıkarken kendi AdMob kimliklerini --dart-define ile ver.
class ReklamServisi {
  ReklamServisi._();

  static const _androidBirim = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );
  static const _iosBirim = String.fromEnvironment(
    'ADMOB_REWARDED_IOS',
    defaultValue: 'ca-app-pub-3940256099942544/1712485313',
  );

  /// AdMob yalnızca Android ve iOS'ta çalışır.
  static bool get desteklenir =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> baslat() async {
    if (!desteklenir) return;
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      debugPrint('Reklam altyapısı başlatılamadı: $e');
    }
  }

  /// Reklamı yükleyip gösterir. Kullanıcı ödülü hak ettiyse true döner.
  static Future<bool> odulluReklamGoster() async {
    if (!desteklenir) return false;
    final sonuc = Completer<bool>();
    var odulKazanildi = false;

    void bitir() {
      if (!sonuc.isCompleted) sonuc.complete(odulKazanildi);
    }

    await RewardedAd.load(
      adUnitId: defaultTargetPlatform == TargetPlatform.iOS
          ? _iosBirim
          : _androidBirim,
      // Gizlilik metniyle uyumlu: kişiselleştirilmemiş reklam.
      request: const AdRequest(nonPersonalizedAds: true),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              bitir();
            },
            onAdFailedToShowFullScreenContent: (ad, hata) {
              ad.dispose();
              bitir();
            },
          );
          ad.show(onUserEarnedReward: (_, __) => odulKazanildi = true);
        },
        onAdFailedToLoad: (hata) {
          debugPrint('Reklam yüklenemedi: $hata');
          bitir();
        },
      ),
    );
    return sonuc.future;
  }
}
