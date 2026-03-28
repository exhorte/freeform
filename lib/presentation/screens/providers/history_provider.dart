import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/models/capture_item.dart';

/// Provider simple pour l'historique en mémoire (MVP).
/// En V2 : remplacer par Drift (SQLite).
class HistoryNotifier extends StateNotifier<List<CaptureItem>> {
  HistoryNotifier() : super([]);

  void addItem(CaptureItem item) {
    state = [item, ...state]; // Plus récent en premier
  }

  void removeItem(String id) {
    state = state.where((item) => item.id != id).toList();
  }

  void clearAll() {
    state = [];
  }
}

final historyProvider = StateNotifierProvider<HistoryNotifier, List<CaptureItem>>((ref) {
  return HistoryNotifier();
});
