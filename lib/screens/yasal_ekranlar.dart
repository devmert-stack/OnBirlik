import 'package:flutter/material.dart';

import '../theme/onbirlik_theme.dart';

// YAYINA ÇIKMADAN ÖNCE BU ÜÇ SATIRI DOLDUR.
const veriSorumlusu = '[AD SOYAD veya ŞİRKET ÜNVANI]';
const iletisimEposta = '[İLETİŞİM E-POSTASI]';
const sonGuncelleme = '14 Aralık 2026';

const kullanimKosullari = <(String, String)>[
  (
    '1. Hizmet',
    'OnBirlik, $veriSorumlusu tarafından sunulan bir futbol menajerlik oyunudur. Hesap açarak bu koşulları kabul edersin.'
  ),
  (
    '2. Hesap',
    'Doğru bir e-posta adresi kullanmalı ve şifreni gizli tutmalısın. Hesabınla yapılan işlemlerden sen sorumlusun. Uygulama 13 yaşından küçükler için tasarlanmamıştır.'
  ),
  (
    '3. Oyun içi para',
    '"Birlik" yalnızca oyun içinde kullanılır. Gerçek para karşılığı yoktur; satılamaz, devredilemez ve nakde çevrilemez.'
  ),
  (
    '4. Reklamlar',
    'İstersen ödüllü reklam izleyerek Birlik kazanabilirsin. Ödül miktarı ve günlük sınır uygulamada gösterilir ve değiştirilebilir. Reklam her zaman bulunmayabilir.'
  ),
  (
    '5. Yasak davranışlar',
    'Hile yapmak, uygulamayı veya sunucuları kötüye kullanmak, başkalarını rahatsız eden ya da hukuka aykırı takım ve lig adları kullanmak yasaktır. Bu durumda hesabın kapatılabilir.'
  ),
  (
    '6. İçerik',
    'Oyundaki futbolcular rastgele üretilen kurgusal karakterlerdir.'
  ),
  (
    '7. Sorumluluk',
    'Uygulama olduğu gibi sunulur. Kesintisiz veya hatasız çalışacağı, oyun verilerinin hiçbir zaman kaybolmayacağı garanti edilmez. Tüketici mevzuatından doğan hakların saklıdır.'
  ),
  (
    '8. Değişiklik ve sona erme',
    'Koşullar güncellenebilir; güncel metin uygulamada yayımlanır. Hesabını uygulama içinden dilediğin zaman silebilirsin.'
  ),
  (
    '9. Uygulanacak hukuk ve iletişim',
    'Türkiye Cumhuriyeti hukuku uygulanır. İletişim: $iletisimEposta'
  ),
];

const gizlilikPolitikasi = <(String, String)>[
  (
    '1. Veri sorumlusu',
    'Kişisel verilerin 6698 sayılı KVKK kapsamında veri sorumlusu $veriSorumlusu tarafından işlenir. İletişim: $iletisimEposta'
  ),
  (
    '2. İşlenen veriler',
    'E-posta adresi ve kullanıcı adı; lig, takım ve oyun kayıtları; reklam gösterimi sırasında cihaz bilgisi, reklam kimliği, IP adresi ve reklam etkileşimi. Şifren Firebase Authentication tarafından yönetilir, biz göremeyiz. Tanıtım ekranını görüp görmediğin yalnızca cihazında saklanır.'
  ),
  (
    '3. Amaç ve hukuki sebep',
    'Hesabını oluşturmak ve oyunu çalıştırmak (sözleşmenin ifası); güvenliği sağlamak ve kötüye kullanımı önlemek (meşru menfaat); ödüllü reklam göstermek (senin isteğinle).'
  ),
  (
    '4. Toplama yöntemi',
    'Veriler uygulamaya yazdıklarından ve uygulamayı kullanırken otomatik yollarla elektronik ortamda toplanır.'
  ),
  (
    '5. Aktarım',
    'Altyapı için Google Firebase, reklamlar için Google AdMob kullanılır. Bu hizmetlerin sunucuları yurt dışında olabilir. Takım adın aynı ligdeki ve lig listesini gören diğer kullanıcılara görünür. Yasal zorunluluk dışında verilerin satılmaz.'
  ),
  (
    '6. Reklamlar',
    'Reklamlar kişiselleştirilmemiş olarak istenir. Google yine de reklam sunumu ve sahtecilik önleme için cihaz bilgilerini işleyebilir.'
  ),
  (
    '7. Saklama ve silme',
    'Verilerin hesabın açık olduğu sürece saklanır. Ana sayfadaki hesap menüsünden "Hesabımı Sil" ile hesabını silebilirsin. Ortak liglerdeki geçmiş maç sonuçlarında takım adın kalabilir.'
  ),
  (
    '8. Hakların (KVKK m.11)',
    'Verilerinin işlenip işlenmediğini öğrenme, bilgi isteme, düzeltilmesini veya silinmesini talep etme, aktarıldığı kişileri öğrenme, itiraz etme ve zararın giderilmesini isteme haklarına sahipsin. Başvurunu $iletisimEposta adresine gönderebilirsin.'
  ),
];

class YasalMetinEkrani extends StatelessWidget {
  final String baslik;
  final List<(String, String)> bolumler;

  const YasalMetinEkrani({
    super.key,
    required this.baslik,
    required this.bolumler,
  });

  static void ac(BuildContext context, {required bool gizlilik}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => YasalMetinEkrani(
        baslik: gizlilik ? 'Gizlilik Politikası' : 'Kullanım Koşulları',
        bolumler: gizlilik ? gizlilikPolitikasi : kullanimKosullari,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      appBar: AppBar(
        backgroundColor: OnBirlikColors.bgDark,
        foregroundColor: OnBirlikColors.textPrimary,
        title: Text(baslik),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Son güncelleme: $sonGuncelleme',
            style: TextStyle(color: OnBirlikColors.textSecondary),
          ),
          for (final (bolum, metin) in bolumler) ...[
            const SizedBox(height: 18),
            Text(
              bolum,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: OnBirlikColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              metin,
              style: const TextStyle(
                height: 1.5,
                color: OnBirlikColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Giriş ve kayıt ekranlarının altındaki tıklanabilir yasal metin satırı.
class YasalAltYazi extends StatelessWidget {
  const YasalAltYazi({super.key});

  @override
  Widget build(BuildContext context) {
    const duz = TextStyle(fontSize: 12, color: OnBirlikColors.textSecondary);
    const link = TextStyle(
      fontSize: 12,
      color: OnBirlikColors.emeraldPrimary,
      decoration: TextDecoration.underline,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        const Text('Devam ederek ', style: duz),
        GestureDetector(
          onTap: () => YasalMetinEkrani.ac(context, gizlilik: false),
          child: const Text('Kullanım Koşulları', style: link),
        ),
        const Text('\'nı kabul eder, ', style: duz),
        GestureDetector(
          onTap: () => YasalMetinEkrani.ac(context, gizlilik: true),
          child: const Text('Gizlilik Politikası', style: link),
        ),
        const Text('\'nı okuduğunu onaylarsın.', style: duz),
      ],
    );
  }
}
