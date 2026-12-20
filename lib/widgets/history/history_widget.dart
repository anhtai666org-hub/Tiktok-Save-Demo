import 'package:downloader_app/widgets/card.dart';
import 'package:downloader_app/widgets/history/media_center_widget.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:url_launcher/url_launcher.dart';

class HistoryWidget extends StatefulWidget {
  final ValueChanged<String> onOpenChat;
  const HistoryWidget({super.key, required this.onOpenChat});
  @override
  State<HistoryWidget> createState() => _HistoryWidgetState();
}

class _HistoryWidgetState extends State<HistoryWidget> {
  static const _accent = Color(0xFFFF365D);
  late final Box historyBox;
  late final Box chatHistoryBox;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    historyBox = Hive.box('historyBox');
    chatHistoryBox = Hive.box('chatHistoryBox');
  }

  Future<void> _renameChat(dynamic key, Map session) async {
    final controller = TextEditingController(text: (session['title'] ?? '').toString());
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF191D27),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: _accent.withOpacity(.45))),
        title: const Text('Đổi tên cuộc trò chuyện'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Tên mới', hintText: 'Nhập tên cuộc trò chuyện'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Lưu')),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.trim().isEmpty) return;
    final updated = Map<String, dynamic>.from(session)..['title'] = title.trim();
    await chatHistoryBox.put(key, updated);
    try { await SupabaseService.updateChatTitle(key.toString(), title.trim()); } catch (_) {}
  }

  Future<void> _deleteChat(dynamic key, Map session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF191D27),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: _accent.withOpacity(.35))),
        title: const Text('Xoá cuộc trò chuyện?'),
        content: Text('“${(session['title'] ?? 'Cuộc trò chuyện này').toString()}” sẽ bị xoá khỏi lịch sử.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Huỷ')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await chatHistoryBox.delete(key);
    try { await SupabaseService.deleteChat(key.toString()); } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF171A22),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _accent.withOpacity(.38)),
            boxShadow: [BoxShadow(color: _accent.withOpacity(.07), blurRadius: 16)],
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth / 3;
            return SizedBox(height: 44, child: Stack(children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: _tab.toDouble()),
                duration: const Duration(milliseconds: 560),
                curve: Curves.elasticOut,
                builder: (context, value, _) {
                  final phase = ((value - value.floorToDouble()).abs() * 3.14159);
                  final extra = 9.0 * math.sin(phase).abs();
                  return Positioned(
                    left: width * value + 2,
                    top: 1, bottom: 1, width: width - 4 + extra,
                    child: DecoratedBox(decoration: BoxDecoration(
                      color: _accent.withOpacity(.19),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _accent.withOpacity(.38)),
                    )),
                  );
                },
              ),
              Row(children: [
                _tabButton('Tải xuống', Icons.download_rounded, 0),
                _tabButton('Media', Icons.perm_media_outlined, 1),
                _tabButton('Chat AI', Icons.auto_awesome_rounded, 2),
              ]),
            ]));
          }),
        ),
      ),
      Expanded(
        child: _tab == 0
            ? ValueListenableBuilder(
                valueListenable: historyBox.listenable(),
                builder: (context, Box box, _) => FutureBuilder<List<Map<String, dynamic>>>(
                  future: SupabaseService.loadDownloads(),
                  builder: (context, cloudSnapshot) {
                    final cloudItems = cloudSnapshot.data ?? [];
                    if (box.isEmpty && cloudItems.isEmpty) return _empty(Icons.download_outlined, 'Chưa có nội dung nào được tải');
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                      itemCount: box.length + cloudItems.length,
                      itemBuilder: (context, index) {
                        if (index >= box.length) {
                          final cloud = cloudItems[index - box.length];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 9),
                            decoration: _cardDecoration(),
                            child: ListTile(
                              leading: const Icon(Icons.cloud_done_outlined, color: Color(0xFFFF8295)),
                              title: Text((cloud['author'] ?? 'TikTok creator').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text((cloud['title'] ?? 'Nội dung đã lưu trên cloud').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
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
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: MyCard(cover: item.cover, author: item.author, title: item.title, filePath: item.filePath, index: itemIndex),
                        );
                      },
                    );
                  },
                ),
              )
            : _tab == 1 ? const MediaCenterWidget() : ValueListenableBuilder(
                valueListenable: chatHistoryBox.listenable(),
                builder: (context, Box box, _) {
                  final entries = box.toMap().entries.where((e) => e.key != '_memory' && e.value is Map).toList()
                    ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0).compareTo((a.value as Map)['updatedAt'] ?? 0));
                  if (entries.isEmpty) return _empty(Icons.forum_outlined, 'Chưa có cuộc trò chuyện nào');
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 9),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final session = Map<String, dynamic>.from(entry.value as Map);
                      final messages = (session['messages'] as List?) ?? [];
                      final lastMessage = messages.isEmpty ? 'Chưa có tin nhắn' : (messages.last['text'] ?? 'Đã gửi tệp đính kèm').toString();
                      return Container(
                        decoration: _cardDecoration(),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 8, 11),
                          child: Column(children: [
                            Row(children: [
                              Container(
                                width: 43, height: 43,
                                decoration: BoxDecoration(
                                  color: _accent.withOpacity(.12),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _accent.withOpacity(.30)),
                                ),
                                child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF8295), size: 20),
                              ),
                              const SizedBox(width: 11),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text((session['title'] ?? 'Cuộc trò chuyện mới').toString(),
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(lastMessage.isEmpty ? 'Đã gửi tệp đính kèm' : lastMessage,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ])),
                              IconButton(
                                tooltip: 'Đổi tên',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _renameChat(entry.key, session),
                                icon: const Icon(Icons.edit_outlined, color: Color(0xFFFF8295), size: 19),
                              ),
                              IconButton(
                                tooltip: 'Xoá',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _deleteChat(entry.key, session),
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => widget.onOpenChat(entry.key.toString()),
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                                label: const Text('MỞ CUỘC TRÒ CHUYỆN'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFFF8295),
                                  side: BorderSide(color: _accent.withOpacity(.38)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    ]);
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: const Color(0xFF191D27),
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: _accent.withOpacity(.30)),
    boxShadow: [BoxShadow(color: _accent.withOpacity(.045), blurRadius: 14, offset: const Offset(0, 4))],
  );

  Widget _tabButton(String label, IconData icon, int index) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(25),
        onTap: () => setState(() => _tab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: selected ? const Color(0xFFFF8295) : Colors.white54),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
              color: selected ? Colors.white : Colors.white54)),
          ]),
        ),
      ),
    );
  }

  Widget _empty(IconData icon, String text) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 40, color: _accent.withOpacity(.45)),
      const SizedBox(height: 12),
      Text(text, style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ]),
  );
}
