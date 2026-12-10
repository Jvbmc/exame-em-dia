import 'package:flutter/material.dart';

/// Tema do app. A cor terciária é reservada para resultados fora da faixa.
ThemeData tema(Brightness brilho) {
  final claro = brilho == Brightness.light;
  Color cor(int noClaro, int noEscuro) => Color(claro ? noClaro : noEscuro);

  final cores =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF0B5C6B),
        brightness: brilho,
      ).copyWith(
        primary: cor(0xFF0B5C6B, 0xFF7FD0DF),
        surface: cor(0xFFF1F5F6, 0xFF0D1A1E),
        surfaceContainerLowest: cor(0xFFFFFFFF, 0xFF15262B),
        onSurface: cor(0xFF10242B, 0xFFE3EDEF),
        onSurfaceVariant: cor(0xFF4A6069, 0xFFA3B8BE),
        outlineVariant: cor(0xFFD5E0E3, 0xFF2A4047),
        tertiary: cor(0xFFA3400F, 0xFFFFB68F),
      );

  return ThemeData(
    colorScheme: cores,
    fontFamily: 'Figtree',
    appBarTheme: AppBarThemeData(
      backgroundColor: cores.surface,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Figtree',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: cores.onSurface,
      ),
    ),
  );
}
