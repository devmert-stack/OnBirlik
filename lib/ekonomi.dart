/// Oyunun ekonomi kuralları. Ekranlar ve servis aynı hesapları kullanır.
class Ekonomi {
  Ekonomi._();

  static const int maxGuc = 100;

  static double maas(int guc) {
    if (guc <= 72) return 0.8;
    if (guc <= 82) return 1.8;
    if (guc <= 91) return 3.5;
    return 6.5;
  }

  static double gelistirmeMaliyeti(int guc) {
    if (guc >= maxGuc) return 0.0;
    if (guc < 75) return 6.0;
    if (guc < 85) return 14.0;
    if (guc < 93) return 26.0;
    return 42.0;
  }

  /// Satışta piyasa fiyatının %70'i geri alınır.
  static double satisDegeri(double fiyat) {
    if (fiyat <= 0) return 0.0;
    return (fiyat * 7).round() / 10;
  }

  static const galibiyetGeliri = 22.0;
  static const beraberlikGeliri = 17.0;
  static const maglubiyetGeliri = 13.0;

  static double macGeliri(int attigi, int yedigi) {
    if (attigi > yedigi) return galibiyetGeliri;
    if (attigi == yedigi) return beraberlikGeliri;
    return maglubiyetGeliri;
  }

  static const reklamOdulu = 3.0;
  static const gunlukReklamSiniri = 5;

  static const tedaviUcreti = 6.0;
  static const dinlenmeUcreti = 3.0;
}