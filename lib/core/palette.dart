import 'package:flutter/material.dart';

/// Piece colours from the asset pack. Chosen by position, so a word always
/// looks the same. Each pairs with the pattern at the same index.
const pieceColors = <Color>[
  Color(0xFFE8452C), // red, dots
  Color(0xFF2B6FD6), // blue, diagonal
  Color(0xFFF0A500), // amber, stripes
  Color(0xFF2E9E6B), // green, waves
  Color(0xFF7B3FA0), // purple, plus
  Color(0xFFB01479), // magenta, confetti
  Color(0xFF7CB342), // lime, checks
  Color(0xFF28346A), // navy, zigzag
];

/// The app font. It is a variable font, so weight is set with [fontWeightAxis].
const appFont = 'Fredoka';

List<FontVariation> fontWeightAxis(double weight) => [
  FontVariation('wght', weight),
];

Color pieceColor(int index) => pieceColors[index % pieceColors.length];

Color darken(Color c, [double amount = 0.18]) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
}

const inkColor = Color(0xFF3F4650);

/// Empty outlines. About 3.5:1 against the paper, so the target is easy to
/// see on a dim screen.
const outlineColor = Color(0xFF7D8A97);
const paperColor = Color(0xFFFBFAF6);
const tealColor = Color(0xFF2F7F8F);
const menuColor = Color(0xFF215B6B);
const sparkleColor = Color(0xFFF7C531);
