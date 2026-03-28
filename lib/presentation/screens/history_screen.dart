import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import 'providers/history_provider.dart';
import '../../domain/models/capture_item.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => ref.read(historyProvider.notifier).clearAll(),
            ),
        ],
      ),
      body: history.isEmpty
        ? const Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.inbox_outlined, color: Colors.white24, size: 48),
              SizedBox(height: 12),
              Text('Aucune capture pour l\'instant',
                style: TextStyle(color: Colors.white38, fontSize: 14)),
            ]))
        : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (ctx, i) => _HistoryCard(item: history[i]),
          ),
    );
  }
}

class _HistoryCard extends ConsumerWidget {
  final CaptureItem item;
  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              item.type == CaptureType.text
                ? Icons.text_fields_outlined
                : item.type == CaptureType.image
                  ? Icons.image_outlined
                  : Icons.videocam_outlined,
              color: AppColors.primary, size: 16),
            const SizedBox(width: 8),
            Text(_typeLabel(item.type),
              style: const TextStyle(
                color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w500)),
            const Spacer(),
            Text(_formatDate(item.createdAt),
              style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
          if (item.hasText) ...[
            const SizedBox(height: 8),
            Text(item.extractedText!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.87), fontSize: 13, height: 1.5)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            if (item.hasText)
              _QuickAction(
                icon: Icons.copy_outlined, label: 'Copier',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: item.extractedText!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copié dans le presse-papier'),
                      duration: Duration(seconds: 1)));
                }),
            _QuickAction(
              icon: Icons.delete_outline, label: 'Supprimer',
              onTap: () => ref.read(historyProvider.notifier).removeItem(item.id)),
          ]),
        ],
      ),
    );
  }

  String _typeLabel(CaptureType t) {
    switch (t) {
      case CaptureType.text: return 'TEXTE EXTRAIT';
      case CaptureType.image: return 'CAPTURE IMAGE';
      case CaptureType.video: return 'ENREGISTREMENT';
    }
  }

  String _formatDate(DateTime d) {
    return '${d.day}/${d.month} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceMid,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white12, width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white60, size: 13),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        ]),
      ),
    );
  }
}
