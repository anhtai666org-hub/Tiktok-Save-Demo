import 'package:downloader_app/widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF171C24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _tabButton('Tải video', Icons.download_rounded, 0),
                _tabButton('Chat AI', Icons.auto_awesome, 1),
              ],
            ),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? ValueListenableBuilder(
                  valueListenable: historyBox.listenable(),
                  builder: (context, Box box, _) {
                    return FutureBuilder<List<Map<String, dynamic>>>(
                      future: SupabaseService.loadDownloads(),
                      builder: (context, cloudSnapshot) {
                        final cloudItems = cloudSnapshot.data ?? [];
                        if (box.isEmpty && cloudItems.isEmpty) {
                          return _empty(Icons.download_outlined, 'Chưa có video nào được tải');
                        }
                        return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: box.length + cloudItems.length,
                      itemBuilder: (context, index) {
                        if (index >= box.length) {
                          final cloud = cloudItems[index - box.length];
                          return Card(
                            color: const Color(0xFF171C24),
                            child: ListTile(
                              leading: const Icon(Icons.cloud_done_outlined, color: accent),
                              title: Text((cloud['author'] ?? 'TikTok creator').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text((cloud['title'] ?? 'Video đã lưu trên cloud').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: const Icon(Icons.open_in_new_rounded, color: Colors.white54),
                              onTap: () async {
                                final url = Uri.tryParse((cloud['source_url'] ?? '').toString());
                                if (url != null) await launchUrl(url, mode: LaunchMode.externalApplication);
                              },
                            ),
                          );
                        }
                        final itemIndex = box.length - 1 - index;
                        final item = box.getAt(itemIndex);
                        return MyCard(
                          cover: item.cover,
                          author: item.author,
                          title: item.title,
                          filePath: item.filePath,
                          index: itemIndex,
                        );
                      },
                    );
                      },
                    );
                  },
                )
              : ValueListenableBuilder(
                  valueListenable: chatHistoryBox.listenable(),
                  builder: (context, Box box, _) {
                    final sessions = box.toMap().entries
                        .where((entry) => entry.key != '_memory' && entry.value is Map)
                        .toList()
                      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0)
                          .compareTo((a.value as Map)['updatedAt'] ?? 0));
                    if (sessions.isEmpty) return _empty(Icons.forum_outlined, 'Chưa có cuộc trò chuyện nào');
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = sessions[index];
                        final session = entry.value as Map;
                        final messages = (session['messages'] as List?) ?? [];
                        final last = messages.isEmpty ? 'Chưa có tin nhắn' : (messages.last['text'] ?? '').toString();
                        return Material(
                          color: const Color(0xFF101419),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0xFF315B43)),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0x1F8BFFB0),
                              child: Icon(Icons.auto_awesome, color: accent, size: 19),
                            ),
                            title: Text(
                              (session['title'] ?? 'Cuộc trò chuyện mới').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Tùy chọn lịch sử',
                              color: const Color(0xFF101419),
                              icon: const Icon(Icons.more_vert, color: Colors.white70),
                              onSelected: (action) {
                                if (action == 'rename') _renameChat(entry.key.toString(), session);
                                if (action == 'delete') _deleteChat(entry.key.toString());
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'rename', child: Row(children: [
                                  Icon(Icons.edit_outlined, size: 18), SizedBox(width: 9), Text('Đổi tên'),
                                ])),
                                PopupMenuItem(value: 'delete', child: Row(children: [
                                  Icon(Icons.delete_outline, size: 18, color: Colors.redAccent), SizedBox(width: 9), Text('Xóa lịch sử'),
                                ])),
                              ],
                            ),
                            onTap: () => _showConversation(context, session),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _tabButton(String label, IconData icon, int index) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF8BFFB0).withOpacity(0.13) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? const Color(0xFF8BFFB0) : Colors.white54),
              const SizedBox(width: 7),
              Text(label, style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF8BFFB0) : Colors.white54,
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(IconData icon, String text) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 38, color: Colors.white24),
        const SizedBox(height: 12),
        Text(text, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    ),
  );

  Future<void> _renameChat(String key, Map session) async {
    final controller = TextEditingController(text: (session['title'] ?? '').toString());
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF08090D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFF8BFFB0), width: 1),
        ),
        title: const Text('Đổi tên cuộc trò chuyện'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            hintText: 'Nhập tên mới',
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF3A604A)),
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF8BFFB0)),
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;
    final updated = Map<String, dynamic>.from(session)
      ..['title'] = title.trim()
      ..['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
    await chatHistoryBox.put(key, updated);
    try {
      await SupabaseService.renameChat(id: key, title: title.trim());
    } catch (_) {}
  }

  Future<void> _deleteChat(String key) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF08090D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFF8BFFB0), width: 1),
        ),
        title: const Text('Xóa cuộc trò chuyện?'),
        content: const Text('Lịch sử này sẽ bị xóa khỏi thiết bị và tài khoản đã đồng bộ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await chatHistoryBox.delete(key);
    try {
      await SupabaseService.deleteChat(key);
    } catch (_) {}
  }

  void _showConversation(BuildContext context, Map session) {
    final messages = (session['messages'] as List?) ?? [];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF08090D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF8BFFB0), width: 1),
        ),
        title: Text((session['title'] ?? 'Chat AI').toString(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 430),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index] as Map;
                final user = message['role'] == 'user';
                return Align(
                  alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(11),
                    constraints: const BoxConstraints(maxWidth: 330),
                    decoration: BoxDecoration(
                      color: user ? const Color(0xFF10251B) : const Color(0xFF101419),
                      border: Border.all(color: const Color(0xFF315B43)),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SelectableText((message['text'] ?? '').toString(),
                        style: const TextStyle(fontSize: 12, height: 1.4)),
                  ),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
        ],
      ),
    );
  }
}
