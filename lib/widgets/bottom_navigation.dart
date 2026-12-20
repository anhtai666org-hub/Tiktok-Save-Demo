import 'package:flutter/material.dart';

class BottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> setPage;

  const BottomNavigation({
    super.key,
    required this.currentIndex,
    required this.setPage,
  });

  static const _accent = Color(0xFFFF365D);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            color: const Color(0xFF171A22),
            borderRadius: BorderRadius.circular(44),
            border: Border.all(color: _accent.withOpacity(.48), width: 1.15),
            boxShadow: [
              BoxShadow(
                color: _accent.withOpacity(.10),
                blurRadius: 22,
                spreadRadius: 1,
              ),
              const BoxShadow(
                color: Colors.black45,
                blurRadius: 18,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / 3;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeInOutCubic,
                    left: itemWidth * currentIndex + 5,
                    top: 5,
                    bottom: 5,
                    width: itemWidth - 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: _accent.withOpacity(.17),
                        borderRadius: BorderRadius.circular(38),
                        border: Border.all(color: _accent.withOpacity(.30)),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _item(0, Icons.home_rounded, 'Home'),
                      _item(1, Icons.history_rounded, 'History'),
                      _item(2, Icons.auto_awesome_rounded, 'AI'),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) {
    final selected = currentIndex == index;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: () => setPage(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: selected ? 25 : 23,
                    color: selected ? _accent : Colors.white70),
                const SizedBox(height: 4),
                Text(label, style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? Colors.white : Colors.white70,
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
