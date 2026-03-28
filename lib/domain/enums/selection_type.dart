import 'tool_mode.dart';

enum SelectionType {
  rectangle,   // Sélection rectangulaire par drag
  fullScreen,  // Capture plein écran immédiate
  freeform,    // Dessin libre (V2)
  window,      // Fenêtre app (si supporté système)
}

extension SelectionTypeLabel on SelectionType {
  String get label {
    switch (this) {
      case SelectionType.rectangle: return 'Rectangle';
      case SelectionType.fullScreen: return 'Plein écran';
      case SelectionType.freeform: return 'Libre';
      case SelectionType.window: return 'Fenêtre';
    }
  }

  String get iconPath {
    switch (this) {
      case SelectionType.rectangle: return 'assets/icons/ic_rectangle.png';
      case SelectionType.fullScreen: return 'assets/icons/ic_fullscreen.png';
      case SelectionType.freeform: return 'assets/icons/ic_freeform.png';
      case SelectionType.window: return 'assets/icons/ic_window.png';
    }
  }

  // Quels modes de sélection sont disponibles pour chaque ToolMode
  static List<SelectionType> forToolMode(ToolMode mode) {
    switch (mode) {
      case ToolMode.capture:
        return [SelectionType.rectangle, SelectionType.fullScreen,
                SelectionType.freeform, SelectionType.window];
      case ToolMode.record:
        return [SelectionType.rectangle, SelectionType.fullScreen];
      case ToolMode.scan:
        return [SelectionType.rectangle];
    }
  }
}
