import 'package:uuid/uuid.dart';

enum CaptureType { image, text, video }

class CaptureItem {
  final String id;
  final CaptureType type;
  final String? imagePath;
  final String? extractedText;
  final String? videoPath;
  final DateTime createdAt;
  final String? appSource;  // Nom de l'app source si disponible

  CaptureItem({
    String? id,
    required this.type,
    this.imagePath,
    this.extractedText,
    this.videoPath,
    DateTime? createdAt,
    this.appSource,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  bool get hasText => extractedText != null && extractedText!.isNotEmpty;
  bool get hasImage => imagePath != null;
}
