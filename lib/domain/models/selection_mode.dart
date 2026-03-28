import 'package:flutter/painting.dart';

class SelectionRegion {
  final Rect rect;        // Coordonnées normalisées (0.0 à 1.0) relatives à l'écran
  final double screenWidth;
  final double screenHeight;

  const SelectionRegion({
    required this.rect,
    required this.screenWidth,
    required this.screenHeight,
  });

  // Coordonnées pixel absolues
  Rect get absoluteRect => Rect.fromLTWH(
    rect.left * screenWidth,
    rect.top * screenHeight,
    rect.width * screenWidth,
    rect.height * screenHeight,
  );

  SelectionRegion copyWith({Rect? rect}) =>
    SelectionRegion(rect: rect ?? this.rect,
      screenWidth: screenWidth, screenHeight: screenHeight);
}
