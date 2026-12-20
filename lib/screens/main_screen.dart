import 'package:downloader_app/widgets/ai/ai_chat_widget.dart';
import 'package:downloader_app/widgets/bottom_navigation.dart';
import 'package:downloader_app/widgets/history/history_widget.dart';
import 'package:downloader_app/widgets/home/home_widget.dart';
import 'package:downloader_app/widgets/account/account_dialog.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedPage = 0;
  bool _showAccountInvite = true;
  final ValueNotifier<String?> _selectedChatId = ValueNotifier(null);
  final ValueNotifier<String?> _downloadRequest = ValueNotifier(null);
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _loadAccountInvitePreference();
    _pages = [
      HomeWidget(downloadRequest: _downloadRequest),
      HistoryWidget(onOpenChat: _openChat),
      AiChatWidget(selectedSessionId: _selectedChatId, onOpenDownload: _openDownloadFromAi),
    ];
  }

  Future<void> _loadAccountInvitePreference() async {
    final dismissed = Hive.box('appMetaBox').get('accountInviteDismissed') == true;
    if (mounted) setState(() => _showAccountInvite = !dismissed);
  }

  void _openDownloadFromAi(String url) {
    setState(() => _selectedPage = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _downloadRequest.value = url;
    });
  }

  void _openChat(String id) {
    setState(() => _selectedPage = 2);
    _selectedChatId.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _selectedChatId.value = id;
    });
  }

  void _showLockedSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tính năng chưa mở khoá'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _selectedChatId.dispose();
    _downloadRequest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF365D);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFF11131A),
        shadowColor: Colors.black54,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFF35303A))),
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF365D), Color(0xFFFF7188)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: accent.withOpacity(.24), blurRadius: 13)],
              ),
              child: const Icon(Icons.download_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('LOADTIK', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                SizedBox(height: 2),
                Text('FAST • CLEAN • SIMPLE', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.15, color: Color(0xFFFF8295))),
              ],
            ),
          ],
        ),
        actions: [
          if (SupabaseService.isSignedIn)
            FutureBuilder<Map<String, dynamic>>(
              future: SupabaseService.loadProfile(),
              builder: (context, snapshot) {
                final avatar = (snapshot.data?['avatar_url'] ?? '').toString();
                return Padding(padding: const EdgeInsets.only(right: 8), child: IconButton(
                  tooltip: 'Tài khoản',
                  onPressed: () async { await showAccountDialog(context); if (mounted) setState(() {}); },
                  icon: CircleAvatar(radius: 17, backgroundColor: const Color(0xFF3A1D28),
                    backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                    child: avatar.isEmpty ? const Icon(Icons.person_rounded, color: Color(0xFFFF8295), size: 20) : null),
                ));
              },
            )
          else
            Padding(padding: const EdgeInsets.only(right: 8), child: TextButton.icon(
              onPressed: () async { await showAccountDialog(context); if (mounted) setState(() {}); },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Đăng nhập'),
            )),
          Padding(
            padding: const EdgeInsets.only(right: 13),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: accent.withOpacity(.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent.withOpacity(.24)),
              ),
              child: const Row(children: [
                Icon(Icons.circle, color: accent, size: 7),
                SizedBox(width: 5),
                Text('ONLINE', style: TextStyle(color: Color(0xFFFF8295), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .8)),
              ]),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (_showAccountInvite && !SupabaseService.isSignedIn)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 7, 14, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF171A22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withOpacity(.25)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.cloud_sync_outlined, size: 18, color: Color(0xFFFF8295)),
                      const SizedBox(width: 9),
                      const Expanded(child: Text('Đăng nhập để đồng bộ lịch sử trên nhiều thiết bị.', style: TextStyle(fontSize: 11, color: Colors.white70))),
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
                    ]),
                  ),
                ),
              Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 4), child: DecoratedBox(
                decoration: BoxDecoration(color: const Color(0xFF0D0F15), borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFF34303A)),
                  boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 5))]),
                child: ClipRRect(borderRadius: BorderRadius.circular(21), child: IndexedStack(index: _selectedPage, children: _pages)),
              ))),
            ],
          ),
          Positioned(
            right: 17,
            bottom: 76,
            child: Material(
              color: const Color(0xFF191C25),
              shape: const CircleBorder(side: BorderSide(color: Color(0x66FF365D))),
              elevation: 8,
              child: IconButton(
                tooltip: 'Cài đặt',
                onPressed: _showLockedSettings,
                icon: const Icon(Icons.settings_outlined, color: Color(0xFFFF8295), size: 20),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigation(currentIndex: _selectedPage, setPage: (page) => setState(() => _selectedPage = page)),
    );
  }
}
