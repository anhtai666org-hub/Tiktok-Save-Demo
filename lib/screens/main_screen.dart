import 'package:downloader_app/screens/settings_screen.dart';
import 'package:downloader_app/widgets/ai/ai_chat_widget.dart';
import 'package:downloader_app/widgets/bottom_navigation.dart';
import 'package:downloader_app/widgets/history/history_widget.dart';
import 'package:downloader_app/widgets/home/home_widget.dart';
import 'package:downloader_app/widgets/account/account_dialog.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedPage = 0;
  bool _showAccountInvite = true;

  @override
  void initState() {
    super.initState();
    _loadAccountInvitePreference();
  }

  Future<void> _loadAccountInvitePreference() async {
    final dismissed = Hive.box('appMetaBox').get('accountInviteDismissed') == true;
    if (mounted) setState(() => _showAccountInvite = !dismissed);
  }

  final _pages = const [
    HomeWidget(),
    HistoryWidget(),
    AiChatWidget(),
  ];

  void _setPage(int currentPage) {
    setState(() => _selectedPage = currentPage);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.download_rounded,
                color: Color(0xFF08090D),
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TIKTOK SAVE',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'BY:NINA',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: Color(0xFF8BFFB0),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cài đặt',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await showAccountDialog(context);
              if (mounted) setState(() {});
            },
            icon: Icon(
              SupabaseService.isSignedIn ? Icons.account_circle : Icons.login_rounded,
              size: 17,
            ),
            label: Text(SupabaseService.isSignedIn ? 'Tài khoản' : 'Đăng nhập'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF8BFFB0).withOpacity(0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.circle, color: Color(0xFF8BFFB0), size: 7),
                  SizedBox(width: 6),
                  Text(
                    'ONLINE',
                    style: TextStyle(
                      color: Color(0xFF8BFFB0),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showAccountInvite && !SupabaseService.isSignedIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 9, 4, 9),
                decoration: BoxDecoration(
                  color: const Color(0xFF171C24),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF8BFFB0).withOpacity(0.18)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_sync_outlined, size: 18, color: Color(0xFF8BFFB0)),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'Đăng nhập để đồng bộ lịch sử trên nhiều thiết bị.',
                        style: TextStyle(fontSize: 11, color: Colors.white70),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await showAccountDialog(context);
                        if (mounted) setState(() {});
                      },
                      child: const Text('Đăng nhập', style: TextStyle(fontSize: 11)),
                    ),
                    IconButton(
                      tooltip: 'Ẩn lời nhắc',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await Hive.box('appMetaBox').put('accountInviteDismissed', true);
                        if (mounted) setState(() => _showAccountInvite = false);
                      },
                      icon: const Icon(Icons.close, size: 17, color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _selectedPage,
              children: _pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigation(setPage: _setPage),
    );
  }
}
