import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class CommunityBackground extends StatelessWidget {
  const CommunityBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF020604)),
        Positioned(
          top: -220,
          right: -170,
          child: _Glow(
            size: 600,
            color: const Color(0xFF00C968).withValues(alpha: 0.34),
          ),
        ),
        Positioned(
          bottom: -270,
          left: -180,
          child: _Glow(
            size: 620,
            color: const Color(0xFF00A952).withValues(alpha: 0.3),
          ),
        ),
        Positioned(
          top: 120,
          left: -260,
          child: _Glow(
            size: 520,
            color: const Color(0xFF007C3F).withValues(alpha: 0.18),
          ),
        ),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: 90, sigmaY: 90),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
