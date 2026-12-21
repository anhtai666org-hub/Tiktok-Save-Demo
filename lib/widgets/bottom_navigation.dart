import 'dart:math' as math;
import 'package:flutter/material.dart';

class BottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> setPage;
  const BottomNavigation({super.key, required this.currentIndex, required this.setPage});

  static const _accent = Color(0xFFFF365D);
  static const _items = <(IconData, String)>[
    (Icons.home_rounded, 'Home'),
    (Icons.download_rounded, 'LoadTik'),
    (Icons.history_rounded, 'History'),
    (Icons.auto_awesome_rounded, 'AI'),
    (Icons.motion_photos_on_rounded, 'Live Photo'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: const Color(0xFF171A22),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: _accent.withOpacity(.42), width: 1),
            boxShadow: [BoxShadow(color: _accent.withOpacity(.08), blurRadius: 18), const BoxShadow(color: Colors.black45, blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth / _items.length;
            return Stack(children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: currentIndex.toDouble(), end: currentIndex.toDouble()),
                duration: const Duration(milliseconds: 560),
                curve: Curves.elasticOut,
                builder: (context, value, _) {
                  final phase = (value - value.floorToDouble()).abs() * math.pi;
                  final stretch = 10.0 * math.sin(phase).abs();
                  return Positioned(
                    left: (width * value + 3).clamp(2.0, constraints.maxWidth - width + 1),
                    top: 3, bottom: 3, width: width - 6 + stretch,
                    child: DecoratedBox(decoration: BoxDecoration(
                      color: _accent.withOpacity(.17),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: _accent.withOpacity(.28)),
                    )),
                  );
                },
              ),
              Row(children: List.generate(_items.length, (i) => _item(i))),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _item(int index) {
    final selected = currentIndex == index;
    final item = _items[index];
    return Expanded(child: Semantics(
      button: true, selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(34),
        onTap: () => setPage(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(item.$1, size: selected ? 21 : 19, color: selected ? _accent : Colors.white70),
            const SizedBox(height: 2),
            Text(item.$2, maxLines: 1, overflow: TextOverflow.fade, softWrap: false,
              style: TextStyle(fontSize: 9, fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? Colors.white : Colors.white70)),
          ]),
        ),
      ),
    ));
  }
}