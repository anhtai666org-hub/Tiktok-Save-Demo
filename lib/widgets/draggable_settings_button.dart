import 'package:flutter/material.dart';

class DraggableSettingsButton extends StatefulWidget {
  final VoidCallback onPressed;
  const DraggableSettingsButton({super.key, required this.onPressed});

  @override
  State<DraggableSettingsButton> createState() => _DraggableSettingsButtonState();
}

class _DraggableSettingsButtonState extends State<DraggableSettingsButton> {
  Offset? _position;
  Offset? _dragOrigin;
  bool _dragging = false;
  static const double _size = 46;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final maxX = (constraints.maxWidth - _size - 8).clamp(8.0, double.infinity).toDouble();
      final maxY = (constraints.maxHeight - _size - 8).clamp(8.0, double.infinity).toDouble();
      final position = _position ?? Offset(maxX, (maxY - 82).clamp(8.0, maxY).toDouble());
      final safe = Offset(position.dx.clamp(8.0, maxX).toDouble(), position.dy.clamp(8.0, maxY).toDouble());
      return Stack(children: [
        Positioned(left: safe.dx, top: safe.dy, child: GestureDetector(
          onLongPressStart: (_) => setState(() { _dragging = true; _dragOrigin = safe; }),
          onLongPressMoveUpdate: (details) {
            final origin = _dragOrigin ?? safe;
            setState(() {
              _position = Offset(
                (origin.dx + details.offsetFromOrigin.dx).clamp(8.0, maxX).toDouble(),
                (origin.dy + details.offsetFromOrigin.dy).clamp(8.0, maxY).toDouble(),
              );
            });
          },
          onLongPressEnd: (_) => setState(() { _dragging = false; _dragOrigin = null; }),
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: _size, height: _size,
            decoration: BoxDecoration(
              color: const Color(0xFF191C25), shape: BoxShape.circle,
              border: Border.all(color: const Color(0x88FF365D)),
              boxShadow: [BoxShadow(color: const Color(0xFFFF365D).withOpacity(_dragging ? .25 : .12), blurRadius: _dragging ? 20 : 12)],
            ),
            child: const Icon(Icons.settings_outlined, color: Color(0xFFFF8295), size: 20),
          ),
        )),
      ]);
    });
  }
}