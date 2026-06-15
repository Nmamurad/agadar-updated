import 'package:flutter/material.dart';

class LogoWidget extends StatelessWidget {
  final double size;
  final String? heroTag;

  const LogoWidget({super.key, this.size = 120, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/logo.jpeg',
      width: size,
      height: size,

      
      fit: BoxFit.cover,
    );

    if (heroTag == null) return image;

    return Hero(tag: heroTag!, child: image);
  }
}
