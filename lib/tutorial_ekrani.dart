import 'package:flutter/material.dart';

import 'ekonomi.dart';
import 'lig_servisi.dart';
import 'theme/onbirlik_theme.dart';

class TutorialEkrani extends StatefulWidget {
  /// "Geç" ya da son sayfadaki butona basılınca çağrılır.
  final VoidCallback onBitti;

  const TutorialEkrani({super.key, required this.onBitti});

  @override
  State<TutorialEkrani> createState() => _TutorialEkraniState();
}

class _Sayfa {
  const _Sayfa(this.ikon, this.renk, this.baslik, this.maddeler);

  final IconData ikon;
  final Color renk;
  final String baslik;
  final List<String> maddeler;
}

class _TutorialEkraniState extends State<TutorialEkrani> {
  final PageController _controller = PageController();
  late final List<_Sayfa> _sayfalar = _sayfalariOlustur();
  int _aktif = 0;
  bool _tamamlandi = false;

  static String _b(double d) => d.toStringAsFixed(0);

  static List<_Sayfa> _sayfalariOlustur() {
    return [
      const _Sayfa(
        Icons.groups_rounded,
        OnBirlikColors.emeraldPrimary,
        'Ligini kur veya katıl',
        [
          'En fazla ${LigServisi.maxUye} takımlı özel veya global lig kur.',
          'Arkadaşlarını 6 haneli davet koduyla çağır.',
          'Sezonu lig kurucusu başlatır ve haftaları oynatır.',
        ],
      ),
      _Sayfa(
        Icons.storefront_rounded,
        Colors.lightBlueAccent,
        'Kadronu kur',
        [
          '${_b(LigServisi.baslangicButcesi)} Birlik ile başlarsın.',
          'En fazla ${LigServisi.kadroSiniri} oyuncu alabilirsin.',
          'Sezon için en az 1 kaleci, 4 defans, 4 orta saha, 2 forvet gerekir.',
          'Satışta oyuncunun fiyatının %70\'i geri döner.',
        ],
      ),
      _Sayfa(
        Icons.payments_rounded,
        OnBirlikColors.goldAccent,
        'Kazan ve harca',
        [
          'Galibiyet +${_b(Ekonomi.galibiyetGeliri)}, beraberlik +${_b(Ekonomi.beraberlikGeliri)}, yenilgi +${_b(Ekonomi.maglubiyetGeliri)} Birlik.',
          'Her maçta kadronun maaşı bütçeden düşer.',
          'Reklam izleyerek +${_b(Ekonomi.reklamOdulu)} Birlik (günde ${Ekonomi.gunlukReklamSiniri} kez).',
        ],
      ),
      _Sayfa(
        Icons.battery_alert_rounded,
        Colors.orangeAccent,
        'Yorgunluk ve sakatlık',
        [
          'Maça çıkan oyuncu yorulur, yedekte kalan dinlenir.',
          'Yorgun oyuncu daha zayıf oynar ve daha kolay sakatlanır.',
          'Sakat oyuncu ilk 11\'den otomatik çıkar; yerine en iyi yedek girer.',
          'Acelen varsa: dinlendirme ${_b(Ekonomi.dinlenmeUcreti)}, tedavi ${_b(Ekonomi.tedaviUcreti)} Birlik.',
        ],
      ),
      const _Sayfa(
        Icons.trending_up_rounded,
        Colors.purpleAccent,
        'Oyuncularını geliştir',
        [
          'Kadro ekranından oyuncuna +1 güç alabilirsin.',
          'Güç arttıkça geliştirme ücreti ve maaş da artar.',
        ],
      ),
      const _Sayfa(
        Icons.emoji_events_rounded,
        Colors.amber,
        'Şampiyon ol',
        [
          'Çift devreli ligde herkes herkesle iki kez oynar.',
          'Maçları spiker anlatımıyla canlı izle.',
          'Puan eşitliğinde önce ikili averaja bakılır.',
        ],
      ),
    ];
  }

  void _bitir() {
    if (_tamamlandi || !mounted) return;
    _tamamlandi = true;
    widget.onBitti();
  }

  Future<void> _ileriGit() async {
    if (_aktif >= _sayfalar.length - 1) {
      _bitir();
      return;
    }
    await _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sonSayfa = _aktif == _sayfalar.length - 1;

    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _bitir,
                child: const Text(
                  'Geç',
                  style: TextStyle(color: OnBirlikColors.textSecondary),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _sayfalar.length,
                onPageChanged: (i) => setState(() => _aktif = i),
                itemBuilder: (context, i) {
                  final s = _sayfalar[i];
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              color: s.renk.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.renk.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Icon(s.ikon, size: 54, color: s.renk),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            s.baslik,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: OnBirlikColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          for (final madde in s.maddeler)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: OnBirlikColors.inputFill,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: OnBirlikColors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                madde,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.4,
                                  color: OnBirlikColors.textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _sayfalar.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _aktif == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _aktif == i
                          ? OnBirlikColors.emeraldPrimary
                          : OnBirlikColors.borderSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OnBirlikColors.emeraldPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _ileriGit,
                  child: Text(sonSayfa ? 'Hemen Başla' : 'Devam Et'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}