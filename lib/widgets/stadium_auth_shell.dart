import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/onbirlik_theme.dart';

class StadiumAuthShell extends StatelessWidget {
  final Widget child;
  final Widget? bottomFooter;
  final String stadiumImageAsset;
  final double imageTopOffset;

  /// Formu ve yazıları orta-alt dengeye oturtan oran.
  final double bottomPushRatio;

  /// Logo ve OnBirlik / FANTASY LEAGUE yazısını üstten ne kadar aşağıya alacağımızı belirler.
  final double brandTopOffset;

  const StadiumAuthShell({
    super.key,
    required this.child,
    this.bottomFooter,
    this.stadiumImageAsset = 'assets/images/stadium_bg.jpg',
    this.imageTopOffset = 60.0,
    this.bottomPushRatio = 0.21,
    this.brandTopOffset = 18.0,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OnBirlikColors.bgDark,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenHeight = constraints.maxHeight;
          final pushDownSpace =
              (screenHeight * bottomPushRatio).clamp(96.0, 190.0);

          return Stack(
            children: [
              Positioned.fill(
                child: Container(color: OnBirlikColors.bgDark),
              ),
              Positioned(
                top: imageTopOffset,
                left: 0,
                right: 0,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.14, 0.56, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: SizedBox(
                    width: double.infinity,
                    child: Image.asset(
                      stadiumImageAsset,
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, screenHeight - 26),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: brandTopOffset),
                          child: const OnBirlikHeaderBrand(),
                        ),
                        SizedBox(height: pushDownSpace),
                        child,
                        if (bottomFooter != null) ...[
                          const SizedBox(height: 16),
                          bottomFooter!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class OnBirlikHeaderBrand extends StatelessWidget {
  const OnBirlikHeaderBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFF0C241B),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(10),
              topRight: Radius.circular(10),
              bottomLeft: Radius.circular(22),
              bottomRight: Radius.circular(22),
            ),
            border: Border.all(color: OnBirlikColors.goldAccent, width: 1.8),
          ),
          alignment: Alignment.center,
          child: const Text(
            '11',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: OnBirlikColors.goldAccent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 2),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
                children: [
                  TextSpan(
                    text: 'On',
                    style: TextStyle(color: Colors.white),
                  ),
                  TextSpan(
                    text: 'Birlik',
                    style: TextStyle(color: OnBirlikColors.emeraldPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'FANTASY LEAGUE',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: OnBirlikColors.goldAccent,
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}