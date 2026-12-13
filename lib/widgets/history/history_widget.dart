import 'package:downloader_app/services/app_data_service.dart';
import 'package:downloader_app/widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HistoryWidget extends StatefulWidget {
  const HistoryWidget({super.key});
  @override
  State<HistoryWidget> createState() => _HistoryWidgetState();
}

class _HistoryWidgetState extends State<HistoryWidget> {
  late final Box historyBox;
  late final Box chatHistoryBox;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    historyBox = Hive.box('historyBox');
    chatHistoryBox = Hive.box('chatHistoryBox');
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8BFFB0);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFF171C24), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            _tabButton('Tải video', Icons.download_rounded, 0),
            _tabButton('Chat AI', Icons.auto_awesome, 1),
          ]),
        ),
      ),
      StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (AppDataService.signedIn) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: accent.withOpacity(.07),
              border: Border.all(color: accent.withOpacity(.18)), borderRadius: BorderRadius.circular(11)),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 15, color: accent),
              SizedBox(width: 8),
              Expanded(child: Text('Dùng khách: lịch sử sẽ tự xoá sau 24 giờ. Đăng nhập để lưu lâu dài.',
                style: TextStyle(fontSize: 10, color: Colors.white70))),
            ]),
          );
        },
      ),
      Expanded(child: _tab == 0 ? _downloads() : _chats()),
    ]);
  }

  Widget _downloads() => ValueListenableBuilder(
    valueListenable: historyBox.listenable(),
    builder: (context, Box box, _) => FutureBuilder<List<Map<String, dynamic>>>(
      future: AppDataService.loadDownloads(),
      builder: (context, snapshot) {
        final cloud = snapshot.data ?? [];
        if (box.isEmpty && cloud.isEmpty) return _empty(Icons.download_outlined, 'Chưa có video nào được tải');
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            for (var i = box.length - 1; i >= 0; i--)
              Builder(builder: (context) {
                final item = box.getAt(i);
                return MyCard(cover: item.cover, author: item.author, title: item.title,
                    filePath: item.filePath, index: i);
              }),
            if (cloud.isNotEmpty) ...[
              const Padding(padding: EdgeInsets.fromLTRB(2, 12, 2, 8),
                child: Text('ĐÃ LƯU TRÊN TÀI KHOẢN', style: TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 1))),
              for (final item in cloud)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(color: const Color(0xFF171C24), borderRadius: BorderRadius.circular(13)),
                  child: ListTile(
                    leading: const Icon(Icons.cloud_done_outlined, color: Color(0xFF8BFFB0)),
                    title: Text((item['title'] ?? 'TikTok video').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${item['author'] ?? ''} • ${item['media_format'] ?? 'video'}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );

  Widget _chats() => ValueListenableBuilder(
    valueListenable: chatHistoryBox.listenable(),
    builder: (context, Box box, _) => FutureBuilder<List<Map<String, dynamic>>>(
      future: AppDataService.loadChats(),
      builder: (context, snapshot) {
        final local = box.toMap().entries
            .where((e) => e.key != '_memory' && e.value is Map)
            .map((e) => Map<String, dynamic>.from(e.value as Map)..['localKey'] = e.key.toString())
            .toList();
        final linkedIds = local.map((e) => e['remoteId']?.toString()).whereType<String>().toSet();
        final cloud = (snapshot.data ?? []).where((e) => !linkedIds.contains(e['id']?.toString())).toList();
        if (local.isEmpty && cloud.isEmpty) return _empty(Icons.forum_outlined, 'Chưa có cuộc trò chuyện nào');
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            for (final session in local) _chatTile(session),
            if (cloud.isNotEmpty) ...[
              const Padding(padding: EdgeInsets.fromLTRB(2, 12, 2, 8),
                child: Text('ĐỒNG BỘ TỪ TÀI KHOẢN', style: TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 1))),
              for (final session in cloud) _chatTile(session),
            ],
          ],
        );
      },
    ),
  );

  Widget _chatTile(Map<String, dynamic> session) {
    final messages = (session['messages'] as List?) ?? [];
    final last = messages.isEmpty ? 'Chưa có tin nhắn' : (messages.last is Map ? messages.last['text'] : '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: const Color(0xFF171C24), borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0x1F8BFFB0),
          child: Icon(Icons.auto_awesome, color: Color(0xFF8BFFB0), size: 19)),
        title: Text((session['title'] ?? 'Cuộc trò chuyện mới').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
        onTap: () => _showConversation(context, session),
      ),
    );
  }

  Widget _tabButton(String label, IconData icon, int index) {
    final selected = _tab == index;
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(color: selected ? const Color(0xFF8BFFB0).withOpacity(.13) : Colors.transparent,
          borderRadius: BorderRadius.circular(11)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: selected ? const Color(0xFF8BFFB0) : Colors.white54),
          const SizedBox(width: 7),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
              color: selected ? const Color(0xFF8BFFB0) : Colors.white54)),
        ]),
      ),
    ));
  }

  Widget _empty(IconData icon, String text) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 38, color: Colors.white24), const SizedBox(height: 12),
    Text(text, style: const TextStyle(color: Colors.white54, fontSize: 12)),
  ]));

  void _showConversation(BuildContext context, Map session) {
    final messages = (session['messages'] as List?) ?? [];
    showDialog(context: context, builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF171C24),
      title: Text((session['title'] ?? 'Chat AI').toString(), style: const TextStyle(fontSize: 16)),
      content: SizedBox(width: 420, child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 430),
        child: ListView.builder(shrinkWrap: true, itemCount: messages.length, itemBuilder: (context, index) {
          final message = messages[index] as Map;
          final isUser = message['role'] == 'user';
          return Align(alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(11),
              constraints: const BoxConstraints(maxWidth: 330),
              decoration: BoxDecoration(color: isUser ? const Color(0xFF203A2D) : const Color(0xFF252C36),
                borderRadius: BorderRadius.circular(12)),
              child: SelectableText((message['text'] ?? '').toString(),
                style: const TextStyle(fontSize: 12, height: 1.4)),
            ));
        }),
      )),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
    ));
  }
}
