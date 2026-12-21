import 'dart:math' as math;
import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/widgets/card.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';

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
  final TextEditingController _search = TextEditingController();
  int _tab = 0;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    historyBox = Hive.box('historyBox');
    chatHistoryBox = Hive.box('chatHistoryBox');
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _renameChat(dynamic key, Map session) async {
    final controller = TextEditingController(text: (session['title'] ?? '').toString());
    final title = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF191D27),
      title: const Text('Đổi tên cuộc trò chuyện'),
      content: TextField(controller: controller, autofocus: true, maxLength: 60),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Lưu')),
      ],
    ));
    controller.dispose();
    if (title == null || title.isEmpty) return;
    final updated = Map<String, dynamic>.from(session)..['title'] = title;
    await chatHistoryBox.put(key, updated);
    try { await SupabaseService.updateChatTitle(key.toString(), title); } catch (_) {}
  }

  Future<void> _deleteChat(dynamic key, Map session) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF191D27),
      title: const Text('Xóa cuộc trò chuyện?'),
      content: Text('“${(session['title'] ?? 'Cuộc trò chuyện này').toString()}” sẽ bị xóa khỏi lịch sử.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xóa')),
      ],
    ));
    if (confirmed != true) return;
    await chatHistoryBox.delete(key);
    try { await SupabaseService.deleteChat(key.toString()); } catch (_) {}
  }

  List<int> _visibleHistory(Box box) {
    final q = _search.text.trim().toLowerCase();
    final indices = <int>[];
    for (var i = box.length - 1; i >= 0; i--) {
      final item = box.getAt(i);
      if (item is! History) continue;
      final type = item.mediaType;
      if (_filter == 'video' && type != 'video') continue;
      if (_filter == 'image' && type != 'image' && type != 'image_collection') continue;
      if (_filter == 'audio' && type != 'audio') continue;
      if (_filter == 'live' && type != 'live_photo' && type != 'motion_photo') continue;
      if (_filter == 'favorites' && !item.isFavorite) continue;
      if (q.isNotEmpty && !('${item.title} ${item.author} ${item.mediaType}'.toLowerCase().contains(q))) continue;
      indices.add(i);
    }
    return indices;
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF171A22),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _accent.withOpacity(.38)),
            boxShadow: [BoxShadow(color: _accent.withOpacity(.07), blurRadius: 16)],
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth / 2;
            return SizedBox(height: 42, child: Stack(children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: _tab.toDouble()),
                duration: const Duration(milliseconds: 560),
                curve: Curves.elasticOut,
                builder: (context, value, _) {
                  final phase = (value - value.floorToDouble()).abs() * math.pi;
                  final stretch = 9.0 * math.sin(phase).abs();
                  return Positioned(left: width * value + 2, top: 1, bottom: 1,
                    width: width - 4 + stretch,
                    child: DecoratedBox(decoration: BoxDecoration(
                      color: _accent.withOpacity(.19),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _accent.withOpacity(.38)),
                    )),
                  );
                },
              ),
              Row(children: [
                _tabButton('Media', Icons.perm_media_outlined, 0),
                _tabButton('Chat AI', Icons.auto_awesome_rounded, 1),
              ]),
            ]));
          }),
        ),
      ),
      Expanded(child: _tab == 0 ? _mediaTab() : _chatTab()),
    ]);
  }

  Widget _mediaTab() => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 7), child: TextField(
      controller: _search,
      decoration: InputDecoration(
        hintText: 'Tìm video, ảnh, âm thanh...',
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        filled: true, fillColor: const Color(0xFF171A22),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0x66FF7188))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0x66FF7188))),
      ),
    )),
    SizedBox(height: 43, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), children: [
      _filterChip('Tất cả', 'all'), _filterChip('Video', 'video'), _filterChip('Ảnh', 'image'),
      _filterChip('Âm thanh', 'audio'), _filterChip('Ảnh động', 'live'), _filterChip('Yêu thích', 'favorites'),
    ])),
    Expanded(child: ValueListenableBuilder(
      valueListenable: historyBox.listenable(),
      builder: (context, Box box, _) {
        final indices = _visibleHistory(box);
        if (indices.isEmpty) return _empty(Icons.perm_media_outlined,
          _search.text.isNotEmpty || _filter != 'all' ? 'Không tìm thấy nội dung phù hợp' : 'Chưa có nội dung nào được tải');
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 5, 12, 20),
          itemCount: indices.length,
          itemBuilder: (context, index) {
            final itemIndex = indices[index];
            final item = box.getAt(itemIndex) as History;
            return MyCard(
              cover: item.cover, author: item.author, title: item.title,
              filePath: item.filePath, index: itemIndex,
              mediaType: item.mediaType, audioPath: item.audioPath,
              audioUrl: item.audioUrl, sourceUrl: item.sourceUrl,
              imageUrls: item.imageUrls, filePaths: item.filePaths,
            );
          },
        );
      },
    )),
  ]);

  Widget _chatTab() => ValueListenableBuilder(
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
          final last = messages.isEmpty ? 'Chưa có tin nhắn' : (messages.last['text'] ?? 'Đã gửi tệp đính kèm').toString();
          return Container(
            decoration: _cardDecoration(),
            child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 8, 11), child: Column(children: [
              Row(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(
                  color: _accent.withOpacity(.12), shape: BoxShape.circle,
                  border: Border.all(color: _accent.withOpacity(.3))),
                  child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF8295), size: 20)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((session['title'] ?? 'Cuộc trò chuyện mới').toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(last, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ])),
                IconButton(tooltip: 'Đổi tên', onPressed: () => _renameChat(entry.key, session),
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFFFF8295), size: 19)),
                IconButton(tooltip: 'Xóa', onPressed: () => _deleteChat(entry.key, session),
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20)),
              ]),
              const SizedBox(height: 9),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () => widget.onOpenChat(entry.key.toString()),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: const Text('MỞ CUỘC TRÒ CHUYỆN'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFFF8295),
                  side: BorderSide(color: _accent.withOpacity(.38)),
                  shape: const StadiumBorder(),
                ),
              )),
            ])),
          );
        },
      );
    },
  );

  Widget _tabButton(String label, IconData icon, int index) => Expanded(child: InkWell(
    borderRadius: BorderRadius.circular(25),
    onTap: () => setState(() => _tab = index),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 16, color: _tab == index ? const Color(0xFFFF8295) : Colors.white54),
      const SizedBox(width: 7),
      Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
        color: _tab == index ? Colors.white : Colors.white54)),
    ]),
  ));

  Widget _filterChip(String label, String value) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(label: Text(label), selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value)),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: const Color(0xFF191D27), borderRadius: BorderRadius.circular(25),
    border: Border.all(color: _accent.withOpacity(.3)),
    boxShadow: [BoxShadow(color: _accent.withOpacity(.045), blurRadius: 14, offset: const Offset(0, 4))],
  );

  Widget _empty(IconData icon, String text) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 40, color: _accent.withOpacity(.45)),
    const SizedBox(height: 12),
    Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12)),
  ]));
}
