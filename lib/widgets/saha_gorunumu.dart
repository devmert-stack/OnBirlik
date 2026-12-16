import 'package:flutter/material.dart';
import '../oyuncu_uretici.dart';

class SahaGorunumu extends StatelessWidget {
  final Map<String, Oyuncu?> kadro;
  final String dizilis;
  final Function(String mevkiKodu)? onOyuncuSec;

  const SahaGorunumu({
    super.key,
    required this.kadro,
    this.dizilis = '4-4-2',
    this.onOyuncuSec,
  });

  List<(double ustKonum, List<String> mevkiler)> _hatlar(String formasyon) {
    return switch (formasyon) {
      '4-3-3' => const [
          (0.12, ['LW', 'ST', 'RW']),
          (0.38, ['LCM', 'CM', 'RCM']),
          (0.65, ['LB', 'CB1', 'CB2', 'RB']),
          (0.86, ['GK']),
        ],
      '4-2-3-1' => const [
          (0.10, ['ST']),
          (0.28, ['LAM', 'CAM', 'RAM']),
          (0.48, ['LDM', 'RDM']),
          (0.67, ['LB', 'CB1', 'CB2', 'RB']),
          (0.86, ['GK']),
        ],
      '3-5-2' => const [
          (0.12, ['ST1', 'ST2']),
          (0.38, ['LM', 'LCM', 'CM', 'RCM', 'RM']),
          (0.65, ['LCB', 'CB', 'RCB']),
          (0.86, ['GK']),
        ],
      '5-3-2' => const [
          (0.12, ['ST1', 'ST2']),
          (0.38, ['LCM', 'CM', 'RCM']),
          (0.65, ['LWB', 'LCB', 'CB', 'RCB', 'RWB']),
          (0.86, ['GK']),
        ],
      _ => const [
          (0.12, ['ST1', 'ST2']),
          (0.38, ['LM', 'LCM', 'RCM', 'RM']),
          (0.65, ['LB', 'CB1', 'CB2', 'RB']),
          (0.86, ['GK']),
        ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final hatListesi = _hatlar(dizilis);

    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            _buildSahaCizgileri(),
            ...hatListesi.map(
              (hat) => _buildOyuncuHatti(
                ustKonum: hat.$1,
                mevkiler: hat.$2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOyuncuHatti({
    required double ustKonum,
    required List<String> mevkiler,
  }) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotGenislik = (constraints.maxWidth / mevkiler.length)
              .clamp(54.0, 96.0);

          return Stack(
            children: [
              Positioned(
                top: constraints.maxHeight * ustKonum,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: mevkiler.map((mevkiKodu) {
                    final oyuncu = kadro[mevkiKodu];
                    return SizedBox(
                      width: slotGenislik,
                      child: _buildOyuncuKarti(mevkiKodu, oyuncu),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOyuncuKarti(String mevkiKodu, Oyuncu? oyuncu) {
    final String degerMetni =
        oyuncu != null ? '${oyuncu.fiyat.toStringAsFixed(0)}B' : '';
    final String isimMetni =
        oyuncu != null ? '${oyuncu.ad} ${oyuncu.soyad}'.trim() : mevkiKodu;

    return GestureDetector(
      onTap: () => onOyuncuSec?.call(mevkiKodu),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: oyuncu != null ? Colors.amber[700] : Colors.black45,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: oyuncu != null
                  ? Text(
                      degerMetni,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    )
                  : const Icon(Icons.add, color: Colors.white70, size: 22),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isimMetni.isEmpty ? mevkiKodu : isimMetni,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSahaCizgileri() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return Stack(
          children: [
            Positioned(
              top: h / 2 - 1,
              left: 0,
              right: 0,
              child: Container(
                height: 2,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            Center(
              child: Container(
                width: w * 0.32,
                height: w * 0.32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: w * 0.22,
              right: w * 0.22,
              child: Container(
                height: h * 0.16,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    left: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: w * 0.22,
              right: w * 0.22,
              child: Container(
                height: h * 0.16,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    left: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}