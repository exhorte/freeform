import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/enums/tool_mode.dart';
import '../../domain/enums/selection_type.dart';
import '../overlay/providers/app_mode_provider.dart';

/// Barre flottante overlay — reproduit l'UI de la maquette
class OverlayBarWidget extends ConsumerStatefulWidget {
  const OverlayBarWidget({super.key});

  @override
  ConsumerState<OverlayBarWidget> createState() => _OverlayBarWidgetState();
}

class _OverlayBarWidgetState extends ConsumerState<OverlayBarWidget>
    with SingleTickerProviderStateMixin {
  // Position verticale (draggable)
  double _topOffset = 0;

  // Quel outil est en train d'afficher son sous-menu
  ToolMode? _openSubMenu;

  @override
  void initState() {
    super.initState();
  }



  void _openToolSubMenu(ToolMode mode) {
    setState(() {
      _openSubMenu = (_openSubMenu == mode) ? null : mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appMode = ref.watch(appModeProvider);
    final notifier = ref.read(appModeProvider.notifier);

    return Positioned(
      top: _topOffset,
      left: 0,
      right: 0,
      child: GestureDetector(
        // Drag vertical pour déplacer la barre
        onVerticalDragUpdate: (details) {
          setState(() {
            _topOffset = (_topOffset + details.delta.dy)
                .clamp(0.0, MediaQuery.of(context).size.height - 80);
          });
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // === BARRE PRINCIPALE ===
            Container(
              height: 52,
              margin: const EdgeInsets.symmetric(horizontal: 0),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                boxShadow: [BoxShadow(
                  color: Colors.black45, blurRadius: 8, offset: Offset(0, 2))],
              ),
              child: Row(
                children: [
                  // Handle de drag (visuel)
                  Container(
                    width: 4, height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white30,
                      borderRadius: BorderRadius.circular(2)),
                  ),
                  // Bouton Capture
                  _ToolButton(
                    icon: Icons.camera_alt_outlined,
                    isActive: appMode.toolMode == ToolMode.capture,
                    isSelected: appMode.toolMode == ToolMode.capture &&
                        _openSubMenu == ToolMode.capture,
                    onTap: () {
                      notifier.setToolMode(ToolMode.capture);
                      _openToolSubMenu(ToolMode.capture);
                    },
                  ),
                  // Bouton Record
                  _ToolButton(
                    icon: Icons.videocam_outlined,
                    isActive: appMode.toolMode == ToolMode.record,
                    isSelected: appMode.toolMode == ToolMode.record &&
                        _openSubMenu == ToolMode.record,
                    onTap: () {
                      notifier.setToolMode(ToolMode.record);
                      _openToolSubMenu(ToolMode.record);
                    },
                  ),
                  const SizedBox(width: 4),
                  // Divider vertical
                  Container(width: 1, height: 28, color: Colors.white12),
                  const SizedBox(width: 4),
                  // Bouton OCR / Scan (icône T avec encadré)
                  _ToolButton(
                    icon: Icons.document_scanner_outlined,
                    isActive: appMode.toolMode == ToolMode.scan,
                    isSelected: false,
                    label: AppStrings.scan,
                    onTap: () {
                      notifier.setToolMode(ToolMode.scan);
                      setState(() => _openSubMenu = null);
                    },
                  ),
                  // Bouton Extraction texte
                  _ToolButton(
                    icon: Icons.text_fields_outlined,
                    isActive: false,
                    isSelected: false,
                    onTap: () => notifier.setToolMode(ToolMode.scan),
                  ),
                  const Spacer(),
                  // Divider
                  Container(width: 1, height: 28, color: Colors.white12),
                  // Bouton fermer
                  _ToolButton(
                    icon: Icons.close,
                    isActive: false,
                    isSelected: false,
                    onTap: () => ref.read(appModeProvider.notifier).toggleOverlay(),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),

            // === SOUS-MENU (sélection type) ===
            if (_openSubMenu != null)
              _SelectionSubMenu(
                toolMode: _openSubMenu!,
                currentSelection: appMode.selectionType,
                onSelect: (type) {
                  notifier.setSelectionType(type);
                  setState(() => _openSubMenu = null);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Bouton icône de la barre
class _ToolButton extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final bool isSelected;
  final String? label;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.isActive,
    required this.isSelected,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: label != null ? 64 : 44,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.overlayActive : Colors.transparent,
          border: isActive
            ? const Border(bottom: BorderSide(color: AppColors.primary, width: 2))
            : null,
        ),
        child: label != null
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 4),
              Text(label!, style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
            ])
          : Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

/// Sous-menu de sélection du type (Rectangle, Plein écran, etc.)
class _SelectionSubMenu extends StatelessWidget {
  final ToolMode toolMode;
  final SelectionType currentSelection;
  final ValueChanged<SelectionType> onSelect;

  const _SelectionSubMenu({
    required this.toolMode,
    required this.currentSelection,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final options = SelectionTypeLabel.forToolMode(toolMode);
    return Container(
      margin: const EdgeInsets.only(left: 8),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMid,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
        boxShadow: [BoxShadow(
          color: Colors.black54, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: options.map((type) => _SubMenuItem(
          type: type,
          isSelected: currentSelection == type,
          onTap: () => onSelect(type),
        )).toList(),
      ),
    );
  }
}

class _SubMenuItem extends StatelessWidget {
  final SelectionType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _SubMenuItem({
    required this.type, required this.isSelected, required this.onTap});

  IconData get _icon {
    switch (type) {
      case SelectionType.rectangle: return Icons.crop_square_outlined;
      case SelectionType.fullScreen: return Icons.fullscreen;
      case SelectionType.freeform: return Icons.gesture;
      case SelectionType.window: return Icons.window_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, color: isSelected ? AppColors.primary : Colors.white70,
              size: 18),
            const SizedBox(width: 12),
            Text(type.label, style: TextStyle(
              color: isSelected ? AppColors.primary : Colors.white,
              fontSize: 14, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
