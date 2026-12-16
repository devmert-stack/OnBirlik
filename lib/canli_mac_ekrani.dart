import 'dart:async';
import 'package:flutter/material.dart';
import 'mac_simulatoru.dart';

class CanliMacEkrani extends StatefulWidget {
  final String evSahibiAdi;
  final String deplasmanAdi;
  final List<MacOlayi> tumOlaylar;
  final bool anindaGoster; // Geçmiş maç özeti açıldıysa direkt sonucu gösterir
  final String? finansOzeti; // Maç bitince gösterilen gelir/maaş satırı

  const CanliMacEkrani({
    super.key,
    required this.evSahibiAdi,
    required this.deplasmanAdi,
    required this.tumOlaylar,
    this.anindaGoster = false,
    this.finansOzeti,
  });

  @override
  State<CanliMacEkrani> createState() => _CanliMacEkraniState();
}

class _CanliMacEkraniState extends State<CanliMacEkrani> {
  Timer? _timer;
  int _suAnkiDakika = 0;
  int _evSkor = 0;
  int _depSkor = 0;
  int _hizMs = 300; // 300ms = 1 oyun dakikası (~27 saniyede 90 dk)
  bool _macBitti = false;

  final List<MacOlayi> _gorunenOlaylar = [];

  @override
  void initState() {
    super.initState();
    if (widget.tumOlaylar.isEmpty) return;

    if (widget.anindaGoster) {
      _macSonunaAtla();
    } else {
      _akisiBaslat();
    }
  }

  void _akisiBaslat() {
    _timer?.cancel();
    if (widget.tumOlaylar.isEmpty) return;

    _timer = Timer.periodic(Duration(milliseconds: _hizMs), (timer) {
      if (_suAnkiDakika >= 90) {
        timer.cancel();
        setState(() => _macBitti = true);
        return;
      }

      setState(() {
        _suAnkiDakika++;
        final buDakikaOlaylari = widget.tumOlaylar
            .where((o) => o.dakika == _suAnkiDakika)
            .toList();

        for (final olay in buDakikaOlaylari) {
          _gorunenOlaylar.insert(0, olay);
          _evSkor = olay.evSahibiSkor;
          _depSkor = olay.deplasmanSkor;
        }
      });
    });
  }

  void _hizDegistir() {
    setState(() {
      _hizMs = _hizMs == 300 ? 100 : 300;
    });
    if (!_macBitti) _akisiBaslat();
  }

  void _macSonunaAtla() {
    _timer?.cancel();
    setState(() {
      _suAnkiDakika = 90;
      _macBitti = true;
      _gorunenOlaylar.clear();
      _gorunenOlaylar.addAll(widget.tumOlaylar.reversed);
      if (widget.tumOlaylar.isNotEmpty) {
        _evSkor = widget.tumOlaylar.last.evSahibiSkor;
        _depSkor = widget.tumOlaylar.last.deplasmanSkor;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Icon _olayIkonu(OlayTipi tip) {
    switch (tip) {
      case OlayTipi.gol:
        return const Icon(Icons.sports_soccer, color: Colors.green, size: 26);
      case OlayTipi.sariKart:
        return const Icon(Icons.style, color: Colors.amber, size: 24);
      case OlayTipi.kirmiziKart:
        return const Icon(Icons.style, color: Colors.red, size: 24);
      case OlayTipi.kurtaris:
        return const Icon(Icons.pan_tool, color: Colors.blue, size: 24);
      case OlayTipi.kacanFirsat:
        return const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24);
      case OlayTipi.sakatlik:
        return const Icon(Icons.healing, color: Colors.redAccent, size: 24);
      default:
        return const Icon(Icons.mic, color: Colors.grey, size: 24);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tumOlaylar.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Canlı Maç Merkezi'),
          backgroundColor: const Color(0xFF2E6930),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sports_soccer_outlined, size: 48, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'Şu an canlı maç yok',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.anindaGoster ? 'Maç Özeti & Spiker' : 'Canlı Maç Merkezi'),
        backgroundColor: const Color(0xFF2E6930),
        foregroundColor: Colors.white,
        actions: [
          if (!_macBitti) ...[
            TextButton(
              onPressed: _hizDegistir,
              child: Text(
                _hizMs == 300 ? '1x' : '3x',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.fast_forward),
              tooltip: 'Maç Sonuna Atla',
              onPressed: _macSonunaAtla,
            ),
          ]
        ],
      ),
      body: Column(
        children: [
          // SKOR TABELASI
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1B5E20), Color(0xFF2E6930)],
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: _macBitti ? Colors.black54 : Colors.redAccent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _macBitti ? 'MAÇ SONUCU' : "$_suAnkiDakika'",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Text(
                        widget.evSahibiAdi,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$_evSkor - $_depSkor',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.deplasmanAdi,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // SPİKER AKIŞI
          Expanded(
            child: _gorunenOlaylar.isEmpty
                ? const Center(
                    child: Text(
                      'Hakem düdüğünü çaldı, mücadele başladı...',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _gorunenOlaylar.length,
                    itemBuilder: (context, index) {
                      final olay = _gorunenOlaylar[index];
                      final golMu = olay.tip == OlayTipi.gol;
                      final kirmiziMi = olay.tip == OlayTipi.kirmiziKart;

                      return Card(
                        elevation: golMu ? 3 : 1,
                        color: golMu
                            ? Colors.green.shade50
                            : kirmiziMi
                                ? Colors.red.shade50
                                : Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _olayIkonu(olay.tip),
                              Text(
                                "${olay.dakika}'",
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          title: Text(
                            olay.spikerMetni,
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: (golMu || kirmiziMi)
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          if (_macBitti && widget.finansOzeti != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                widget.finansOzeti!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),

          if (_macBitti)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E6930),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Fikstür ve Puan Tablosuna Dön',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}