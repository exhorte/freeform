import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Service OCR basé sur ML Kit — 100% on-device, offline, privacy-first.
class OcrService {
  late final TextRecognizer _recognizer;
  bool _isProcessing = false;

  OcrService() {
    // Script latin par défaut. Ajouter TextRecognitionScript.chinese etc. si besoin.
    _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  }

  /// Extrait le texte d'un fichier image.
  /// Retourne le texte extrait ou null en cas d'erreur.
  /// Stratégie "keep-latest" : si un traitement est déjà en cours, on l'ignore.
  Future<String?> extractTextFromFile(String imagePath) async {
    if (_isProcessing) return null; // Drop frame si OCR encore en cours
    _isProcessing = true;
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await _recognizer.processImage(inputImage);
      return recognized.text.trim().isEmpty ? null : recognized.text.trim();
    } catch (e) {
      debugPrint('OCR error: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  /// Extrait le texte d'un File directement
  Future<String?> extractTextFromFileObj(File imageFile) async {
    return extractTextFromFile(imageFile.path);
  }

  /// Retourne les blocs de texte avec leurs coordonnées (pour l'affichage)
  Future<List<TextBlock>> extractBlocksFromFile(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await _recognizer.processImage(inputImage);
      return recognized.blocks;
    } catch (e) {
      debugPrint('OCR blocks error: $e');
      return [];
    }
  }

  void dispose() {
    _recognizer.close();
  }
}

final ocrServiceProvider = Provider<OcrService>((ref) {
  final service = OcrService();
  ref.onDispose(() => service.dispose());
  return service;
});
