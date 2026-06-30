import 'package:flutter/material.dart';

class LogoLosAndes extends StatelessWidget {
  final double size;
  const LogoLosAndes({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/logo_los_andes.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
