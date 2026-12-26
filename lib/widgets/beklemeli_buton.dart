import 'package:flutter/material.dart';

import '../theme/onbirlik_theme.dart';

class BeklemeliButon extends StatefulWidget {
  final IconData ikon;
  final String etiket;
  final Future<void> Function() onPressed;

  const BeklemeliButon({
    super.key,
    required this.ikon,
    required this.etiket,
    required this.onPressed,
  });

  @override
  State<BeklemeliButon> createState() => _BeklemeliButonState();
}

class _BeklemeliButonState extends State<BeklemeliButon> {
  bool _calisiyor = false;

  Future<void> _calistir() async {
    setState(() => _calisiyor = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _calisiyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: OnBirlikColors.emeraldPrimary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      icon: _calisiyor
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(widget.ikon),
      label: Text(
        widget.etiket,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onPressed: _calisiyor ? null : _calistir,
    );
  }
}