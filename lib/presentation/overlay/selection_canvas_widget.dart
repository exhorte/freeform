import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/selection_mode.dart';
import 'providers/app_mode_provider.dart';

/// Canvas transparent qui capture les gestes de sélection.
/// Se superpose à tout l'écran quand l'utilisateur est en mode "isSelecting".
/// Affiche le rectangle de sélection avec poignées de redimensionnement.
class SelectionCanvasWidget extends ConsumerStatefulWidget {
  final VoidCallback onConfirm;   // Appelé quand l'utilisateur confirme la zone
  final VoidCallback onCancel;

  const SelectionCanvasWidget({
    super.key,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  ConsumerState<SelectionCanvasWidget> createState() =>
      _SelectionCanvasWidgetState();
}

class _SelectionCanvasWidgetState extends ConsumerState<SelectionCanvasWidget> {
  Offset? _startPoint;
  Offset? _endPoint;
  bool _isDragging = false;

  // Poignée de redimensionnement active
  _ResizeHandle? _activeHandle;
  Rect? _currentRect;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Fond semi-transparent avec "trou" dans la zone sélectionnée
        if (_currentRect != null)
          CustomPaint(
            size: size,
            painter: _SelectionPainter(rect: _currentRect!),
          )
        else
          // Avant sélection : fond très légèrement teinté
          GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: Container(
              width: size.width,
              height: size.height,
              color: Colors.black.withValues(alpha: 0.15),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.crop_free, color: Colors.white70, size: 48),
                    SizedBox(height: 12),
                    Text('Dessinez la zone à capturer',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),

        // Zone sélectionnée avec poignées
        if (_currentRect != null)
          ..._buildHandles(_currentRect!),

        // Barre d'actions (Confirmer / Annuler)
        if (_currentRect != null)
          _buildActionBar(_currentRect!),
      ],
    );
  }

  void _onPanStart(DragStartDetails d) {
    if (_activeHandle != null) return;
    setState(() {
      _startPoint = d.localPosition;
      _endPoint = d.localPosition;
      _isDragging = true;
      _currentRect = null;
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_isDragging) return;
    setState(() {
      _endPoint = d.localPosition;
      if (_startPoint != null && _endPoint != null) {
        _currentRect = Rect.fromPoints(_startPoint!, _endPoint!);
      }
    });
  }

  void _onPanEnd(DragEndDetails d) {
    setState(() => _isDragging = false);
    if (_currentRect != null &&
        _currentRect!.width > 20 && _currentRect!.height > 20) {
      // Sauvegarder la région dans le provider
      final size = MediaQuery.of(context).size;
      final region = SelectionRegion(
        rect: Rect.fromLTWH(
          _currentRect!.left / size.width,
          _currentRect!.top / size.height,
          _currentRect!.width / size.width,
          _currentRect!.height / size.height,
        ),
        screenWidth: size.width,
        screenHeight: size.height,
      );
      ref.read(selectionRegionProvider.notifier).state = region;
    } else {
      setState(() => _currentRect = null);
    }
  }

  List<Widget> _buildHandles(Rect rect) {
    // 8 poignées : 4 coins + 4 milieux
    final handles = [
      _ResizeHandleWidget(position: rect.topLeft, handle: _ResizeHandle.topLeft,
        onDrag: (delta) => _resizeRect(_ResizeHandle.topLeft, delta)),
      _ResizeHandleWidget(position: rect.topRight, handle: _ResizeHandle.topRight,
        onDrag: (delta) => _resizeRect(_ResizeHandle.topRight, delta)),
      _ResizeHandleWidget(position: rect.bottomLeft, handle: _ResizeHandle.bottomLeft,
        onDrag: (delta) => _resizeRect(_ResizeHandle.bottomLeft, delta)),
      _ResizeHandleWidget(position: rect.bottomRight, handle: _ResizeHandle.bottomRight,
        onDrag: (delta) => _resizeRect(_ResizeHandle.bottomRight, delta)),
    ];
    return handles;
  }

  void _resizeRect(_ResizeHandle handle, Offset delta) {
    if (_currentRect == null) return;
    setState(() {
      final r = _currentRect!;
      switch (handle) {
        case _ResizeHandle.topLeft:
          _currentRect = Rect.fromLTRB(r.left + delta.dx, r.top + delta.dy, r.right, r.bottom);
        case _ResizeHandle.topRight:
          _currentRect = Rect.fromLTRB(r.left, r.top + delta.dy, r.right + delta.dx, r.bottom);
        case _ResizeHandle.bottomLeft:
          _currentRect = Rect.fromLTRB(r.left + delta.dx, r.top, r.right, r.bottom + delta.dy);
        case _ResizeHandle.bottomRight:
          _currentRect = Rect.fromLTRB(r.left, r.top, r.right + delta.dx, r.bottom + delta.dy);
      }
    });
  }

  Widget _buildActionBar(Rect rect) {
    final barTop = rect.bottom + 12;
    return Positioned(
      top: barTop.clamp(0, MediaQuery.of(context).size.height - 60),
      left: rect.left,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ActionBtn(
              icon: Icons.check, color: const Color(0xFF4FC3F7),
              onTap: widget.onConfirm),
            Container(width: 1, height: 32, color: Colors.white12),
            _ActionBtn(
              icon: Icons.close, color: Colors.white60,
              onTap: () {
                setState(() => _currentRect = null);
                ref.read(selectionRegionProvider.notifier).state = null;
                widget.onCancel();
              }),
          ],
        ),
      ),
    );
  }
}

enum _ResizeHandle { topLeft, topRight, bottomLeft, bottomRight }

class _ResizeHandleWidget extends StatelessWidget {
  final Offset position;
  final _ResizeHandle handle;
  final ValueChanged<Offset> onDrag;

  const _ResizeHandleWidget({
    required this.position, required this.handle, required this.onDrag});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: position.dx - 10,
      top: position.dy - 10,
      child: GestureDetector(
        onPanUpdate: (d) => onDrag(d.delta),
        child: Container(
          width: 20, height: 20,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF4FC3F7), width: 2),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
          ),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

/// CustomPainter pour le masque semi-transparent avec "trou"
class _SelectionPainter extends CustomPainter {
  final Rect rect;
  _SelectionPainter({required this.rect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.5);
    // Fond semi-transparent
    canvas.drawRect(Offset.zero & size, paint);
    // Effacer la zone sélectionnée (trou transparent)
    canvas.drawRect(rect, Paint()..blendMode = BlendMode.clear);
    // Bordure de sélection
    canvas.drawRect(rect, Paint()
      ..color = const Color(0xFF4FC3F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0);
  }

  @override
  bool shouldRepaint(_SelectionPainter old) => old.rect != rect;
}
