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
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 5, 14, 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF101419),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF315B43), width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF8BFFB0).withOpacity(0.05),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: NavigationBar(
            height: 68,
            backgroundColor: Colors.transparent,
            elevation: 0,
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
          ),
        ),
      ),
    );
  }
}
