import 'package:flutter/material.dart';

class BottomNavigation extends StatefulWidget {
  final int currentIndex;
  final void Function(int) setPage;

  const BottomNavigation({
    super.key,
    required this.setPage,
    this.currentIndex = 0,
  });

  @override
  State<BottomNavigation> createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  void _onItemTapped(int index) {
    widget.setPage(index);
  }

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      height: 70,
      onDestinationSelected: _onItemTapped,
      selectedIndex: widget.currentIndex,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_filled),
          label: "Home",
        ),
        NavigationDestination(
          icon: Icon(Icons.history),
          label: "History",
        ),
        NavigationDestination(
          icon: Icon(Icons.auto_awesome),
          label: "AI",
        ),
      ],
    );
  }
}
