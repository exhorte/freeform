import '../enums/tool_mode.dart';
import '../enums/selection_type.dart';

class AppMode {
  final ToolMode toolMode;
  final SelectionType selectionType;
  final bool isOverlayVisible;
  final bool isSelecting;      // L'utilisateur est en train de dessiner la zone
  final bool isProcessing;     // Traitement en cours (OCR, capture...)
  final bool isPrivateMode;    // Mode privé sans historique

  const AppMode({
    this.toolMode = ToolMode.scan,
    this.selectionType = SelectionType.rectangle,
    this.isOverlayVisible = false,
    this.isSelecting = false,
    this.isProcessing = false,
    this.isPrivateMode = false,
  });

  AppMode copyWith({
    ToolMode? toolMode,
    SelectionType? selectionType,
    bool? isOverlayVisible,
    bool? isSelecting,
    bool? isProcessing,
    bool? isPrivateMode,
  }) => AppMode(
    toolMode: toolMode ?? this.toolMode,
    selectionType: selectionType ?? this.selectionType,
    isOverlayVisible: isOverlayVisible ?? this.isOverlayVisible,
    isSelecting: isSelecting ?? this.isSelecting,
    isProcessing: isProcessing ?? this.isProcessing,
    isPrivateMode: isPrivateMode ?? this.isPrivateMode,
  );
}
