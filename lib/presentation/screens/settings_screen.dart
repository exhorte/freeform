import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../overlay/providers/app_mode_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appMode = ref.watch(appModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeader('Confidentialité'),
          _SettingTile(
            icon: Icons.shield_outlined,
            title: 'Mode privé',
            subtitle: 'Aucune capture sauvegardée dans l\'historique',
            trailing: Switch(
              value: appMode.isPrivateMode,
              activeThumbColor: AppColors.primary,
              onChanged: (_) => ref.read(appModeProvider.notifier).togglePrivateMode(),
            ),
          ),
          const _SettingTile(
            icon: Icons.cloud_off_outlined,
            title: AppStrings.ocrLocal,
            subtitle: AppStrings.noCloud,
            trailing: Icon(Icons.check_circle_outline,
              color: AppColors.primary, size: 18),
          ),
          const SizedBox(height: 20),
          const _SectionHeader('À propos'),
          const _SettingTile(
            icon: Icons.info_outline,
            title: 'Version',
            subtitle: '1.0.0 MVP',
            trailing: null,
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(title, style: const TextStyle(
      color: Colors.white38, fontSize: 11,
      fontWeight: FontWeight.w600, letterSpacing: 1)),
  );
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  const _SettingTile({required this.icon, required this.title,
    required this.subtitle, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: Row(children: [
        Icon(icon, color: Colors.white54, size: 18),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(
              color: Colors.white.withValues(alpha: 0.87), fontSize: 14)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(
              color: Colors.white38, fontSize: 11)),
          ])),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
