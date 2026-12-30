import 'package:downloader_app/widgets/ai/ai_chat_widget.dart';
import 'package:downloader_app/widgets/bottom_navigation.dart';
import 'package:downloader_app/widgets/history/history_widget.dart';
import 'package:downloader_app/widgets/home/home_intro_widget.dart';
import 'package:downloader_app/widgets/live_photo/live_photo_widget.dart';
import 'package:downloader_app/widgets/draggable_settings_button.dart';
import 'package:downloader_app/screens/settings_screen.dart';
import 'package:downloader_app/widgets/tiktok/tiktube_widget.dart';
import 'package:flutter/material.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedPage = 0;
  final ValueNotifier<String?> _selectedChatId = ValueNotifier(null);
  final ValueNotifier<String?> _downloadRequest = ValueNotifier(null);
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomeIntroWidget(),
      TikTubeWidget(downloadRequest: _downloadRequest),
      HistoryWidget(onOpenChat: _openChat),
      AiChatWidget(selectedSessionId: _selectedChatId, onOpenDownload: _openDownloadFromAi),
      const LivePhotoWidget(),
    ];
  }

  void _openDownloadFromAi(String url) {
    setState(() => _selectedPage = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _downloadRequest.value = url;
    });
  }

  void _openChat(String id) {
    setState(() => _selectedPage = 3);
    _selectedChatId.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _selectedChatId.value = id;
    });
  }

  void _openSettings() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  @override
  void dispose() {
    _selectedChatId.dispose();
    _downloadRequest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF3478F6);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFF111722),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFF293B59))),
        titleSpacing: 16,
        title: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF2868E8), Color(0xFF63A4FF)]),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: accent.withOpacity(.25), blurRadius: 13)],
          ), child: const Icon(Icons.widgets_rounded, color: Colors.white, size: 22)),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('MULTIPURPOSE TOOL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.05)),
            SizedBox(height: 2),
            Text('TOOLS • MEDIA • AI', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.15, color: Color(0xFF83B5FF))),
          ])),
        ]),
        actions: [
          Padding(padding: const EdgeInsets.only(right: 13), child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(color: accent.withOpacity(.10), borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withOpacity(.28))),
            child: const Row(children: [
              Icon(Icons.circle, color: accent, size: 7), SizedBox(width: 5),
              Text('ONLINE', style: TextStyle(color: Color(0xFF83B5FF), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .8)),
            ]),
          )),
        ],
      ),
      body: Stack(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xFF0D1119), borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF293B59)),
              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 5))]),
            child: ClipRRect(borderRadius: BorderRadius.circular(21), child: IndexedStack(index: _selectedPage, children: _pages)),
          ),
        ),
        DraggableSettingsButton(onPressed: _openSettings),
      ]),
      bottomNavigationBar: BottomNavigation(currentIndex: _selectedPage, setPage: (page) => setState(() => _selectedPage = page)),
    );
  }
}
