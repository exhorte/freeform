import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/app_mode.dart';
import '../../../domain/enums/tool_mode.dart';
import '../../../domain/enums/selection_type.dart';
import '../../../domain/models/selection_mode.dart';
import '../../../services/overlay_service.dart';

/// Provider principal — état du mode actif
class AppModeNotifier extends StateNotifier<AppMode> {
  final OverlayService _overlayService;

  AppModeNotifier(this._overlayService) : super(const AppMode());

  /// Change l'outil principal (Capture / Record / Scan)
  void setToolMode(ToolMode mode) {
    // Réinitialise le type de sélection au premier disponible pour ce mode
    final availableSelections = SelectionTypeLabel.forToolMode(mode);
    state = state.copyWith(
      toolMode: mode,
      selectionType: availableSelections.first,
    );
  }

  /// Change le type de sélection (Rectangle / FullScreen / etc.)
  void setSelectionType(SelectionType type) {
    state = state.copyWith(selectionType: type);
  }

  /// Active/désactive l'overlay
  Future<void> toggleOverlay() async {
    if (state.isOverlayVisible) {
      await _overlayService.stopOverlay();
      state = state.copyWith(isOverlayVisible: false, isSelecting: false);
    } else {
      final hasPermission = await _overlayService.checkOverlayPermission();
      if (!hasPermission) {
        await _overlayService.requestOverlayPermission();
        return;
      }
      final started = await _overlayService.startOverlay(toolMode: state.toolMode);
      if (started) {
        state = state.copyWith(isOverlayVisible: true);
      }
    }
  }

  void startSelecting() => state = state.copyWith(isSelecting: true);
  void stopSelecting() => state = state.copyWith(isSelecting: false);
  void setProcessing(bool processing) => state = state.copyWith(isProcessing: processing);
  void togglePrivateMode() => state = state.copyWith(isPrivateMode: !state.isPrivateMode);
}

final appModeProvider = StateNotifierProvider<AppModeNotifier, AppMode>((ref) {
  return AppModeNotifier(ref.watch(overlayServiceProvider));
});

/// Provider pour la région de sélection courante (nullable = pas de sélection)
final selectionRegionProvider = StateProvider<SelectionRegion?>((ref) => null);

/// Provider pour le texte OCR extrait (résultat courant)
final ocrResultProvider = StateProvider<String?>((ref) => null);

/// Provider pour l'état de chargement/traitement global
final isProcessingProvider = Provider<bool>((ref) {
  return ref.watch(appModeProvider).isProcessing;
});
