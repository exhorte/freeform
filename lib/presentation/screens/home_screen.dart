import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../overlay/providers/app_mode_provider.dart';
import '../../domain/enums/tool_mode.dart';
import '../../services/overlay_service.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hasOverlayPerm = false;
  // bool _hasProjectionPerm = false; // Not used yet in user snippet

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    // Branche le callback des actions overlay
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(overlayServiceProvider).onAction = _handleOverlayAction;
    });
  }

  void _handleOverlayAction(OverlayAction action) {
    debugPrint('Action reçue: ${action.action} mode=${action.mode}');
    switch (action.action) {
      case OverlayService.actionCapture:
        _doCapture(action.mode);
        break;
      case OverlayService.actionRecord:
        _doRecord(action.mode);
        break;
      case OverlayService.actionScan:
        _doScan(action.mode);
        break;
      case OverlayService.actionStop:
        ref.read(appModeProvider.notifier).toggleOverlay();
        break;
    }
  }

  void _doCapture(String mode) {
    if (mode == 'fullscreen') {
      // Fullscreen : déclenche immédiatement via MediaProjection
      _requestProjectionAndCapture();
    } else {
      // Rectangle / freeform : affiche le canvas de sélection dans l'app
      // TODO : afficher SelectionCanvasWidget par-dessus
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Mode capture: $mode — canvas de sélection à venir')));
    }
  }

  void _doRecord(String mode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Enregistrement $mode — V2')));
  }

  void _doScan(String mode) {
    // Lance la sélection OCR
    ref.read(appModeProvider.notifier).setToolMode(ToolMode.scan);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mode OCR $mode activé')));
  }

  Future<void> _requestProjectionAndCapture() async {
    final ok = await ref.read(overlayServiceProvider).requestMediaProjection();
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('MediaProjection accordée — capture prête')));
    }
  }

  Future<void> _checkPermissions() async {
    final svc = ref.read(overlayServiceProvider);
    final overlayOk = await svc.checkOverlayPermission();
    if (mounted) {
      setState(() {
        _hasOverlayPerm = overlayOk;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appMode = ref.watch(appModeProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceDeep,
      appBar: AppBar(
        title: Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6)),
            child: const Icon(Icons.crop_free, color: Colors.black, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(AppStrings.appName, style: TextStyle(
            fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bloc statut overlay
            _StatusCard(
              isActive: appMode.isOverlayVisible,
              hasPermission: _hasOverlayPerm,
              onToggle: () => ref.read(appModeProvider.notifier).toggleOverlay(),
              onRequestPerm: () async {
                await ref.read(overlayServiceProvider).requestOverlayPermission();
                if (!mounted) return;
                _checkPermissions();
              },
            ),
            const SizedBox(height: 24),
            // Instructions
            const Text('Comment utiliser', style: TextStyle(
              color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500,
              letterSpacing: 0.5)),
            const SizedBox(height: 12),
            const _InstructionStep(
              num: '1', icon: Icons.toggle_on_outlined,
              text: 'Accordez la permission de surcouche système'),
            const _InstructionStep(
              num: '2', icon: Icons.layers_outlined,
              text: 'Activez l\'overlay — la barre apparaîtra en haut'),
            const _InstructionStep(
              num: '3', icon: Icons.crop_square_outlined,
              text: 'Choisissez un outil et dessinez votre zone'),
            const _InstructionStep(
              num: '4', icon: Icons.text_fields_outlined,
              text: 'Le texte est extrait instantanément, offline'),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final bool isActive;
  final bool hasPermission;
  final VoidCallback onToggle;
  final VoidCallback onRequestPerm;

  const _StatusCard({
    required this.isActive, required this.hasPermission,
    required this.onToggle, required this.onRequestPerm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppColors.primary : Colors.white12,
          width: isActive ? 1.5 : 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? AppColors.primary : Colors.white30),
            ),
            const SizedBox(width: 8),
            Text(isActive ? AppStrings.overlayActive : AppStrings.overlayInactive,
              style: TextStyle(
                color: isActive ? AppColors.primary : Colors.white60,
                fontSize: 13, fontWeight: FontWeight.w500)),
            const Spacer(),
            Switch(
              value: isActive,
              activeThumbColor: AppColors.primary,
              onChanged: (_) {
                if (!hasPermission) {
                  onRequestPerm();
                } else {
                  onToggle();
                }
              },
            ),
          ]),
          if (!hasPermission) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onRequestPerm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary, width: 0.5),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.lock_open_outlined, color: AppColors.primary, size: 14),
                  SizedBox(width: 6),
                  Text('Accorder la permission overlay',
                    style: TextStyle(color: AppColors.primary, fontSize: 12)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  final String num;
  final IconData icon;
  final String text;
  const _InstructionStep({required this.num, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: AppColors.surfaceMid,
            borderRadius: BorderRadius.circular(6)),
          alignment: Alignment.center,
          child: Text(num, style: const TextStyle(
            color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 12),
        Icon(icon, color: Colors.white38, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text,
          style: const TextStyle(color: Colors.white70, fontSize: 13))),
      ]),
    );
  }
}
