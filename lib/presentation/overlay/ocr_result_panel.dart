import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../overlay/providers/app_mode_provider.dart';
import '../screens/providers/history_provider.dart';
import '../../domain/models/capture_item.dart';

/// Panneau flottant qui s'affiche après extraction OCR réussie.
/// Permet de copier, partager, ou fermer.
class OcrResultPanel extends ConsumerWidget {
  const OcrResultPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(ocrResultProvider);

    if (text == null) return const SizedBox.shrink();

    return Positioned(
      bottom: 80,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary, width: 1),
            boxShadow: const [
              BoxShadow(color: Colors.black87, blurRadius: 20, offset: Offset(0, 8)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                const Icon(Icons.text_fields_outlined,
                  color: AppColors.primary, size: 14),
                const SizedBox(width: 6),
                const Text('TEXTE EXTRAIT',
                  style: TextStyle(
                    color: AppColors.primary, fontSize: 10,
                    fontWeight: FontWeight.w600, letterSpacing: 1)),
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref.read(ocrResultProvider.notifier).state = null,
                  child: const Icon(Icons.close, color: Colors.white38, size: 16)),
              ]),
              const SizedBox(height: 10),
              // Zone de texte sélectionnable
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.87), fontSize: 14, height: 1.6),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Actions
              Row(children: [
                _PanelAction(
                  icon: Icons.copy_outlined, label: AppStrings.copy,
                  isPrimary: true,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Copié !', style: TextStyle(color: Colors.white.withValues(alpha: 0.87))),
                        duration: const Duration(seconds: 1),
                        backgroundColor: AppColors.surface,
                      ));
                  }),
                const SizedBox(width: 8),
                _PanelAction(
                  icon: Icons.save_alt_outlined, label: AppStrings.save,
                  isPrimary: false,
                  onTap: () {
                    final appMode = ref.read(appModeProvider);
                    if (!appMode.isPrivateMode) {
                      ref.read(historyProvider.notifier).addItem(
                        CaptureItem(type: CaptureType.text, extractedText: text));
                    }
                    ref.read(ocrResultProvider.notifier).state = null;
                  }),
                const SizedBox(width: 8),
                _PanelAction(
                  icon: Icons.share_outlined, label: AppStrings.share,
                  isPrimary: false,
                  onTap: () {
                    // TODO V2 : share_plus plugin
                  }),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _PanelAction({
    required this.icon, required this.label,
    required this.isPrimary, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isPrimary
            ? AppColors.primary.withValues(alpha: 0.15)
            : AppColors.surfaceMid,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isPrimary ? AppColors.primary : Colors.white12,
            width: isPrimary ? 1 : 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
            color: isPrimary ? AppColors.primary : Colors.white60,
            size: 13),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(
            color: isPrimary ? AppColors.primary : Colors.white60,
            fontSize: 12)),
        ]),
      ),
    );
  }
}
