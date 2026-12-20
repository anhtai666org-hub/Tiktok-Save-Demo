import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:downloader_app/services/supabase_service.dart';

class MediaCenterWidget extends StatefulWidget {
  const MediaCenterWidget({super.key});
  @override
  State<MediaCenterWidget> createState() => _MediaCenterWidgetState();
}

class _MediaCenterWidgetState extends State<MediaCenterWidget> {
  static const _accent = Color(0xFFFF365D);
  final _search = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _albums = [];
  String _filter = 'all';
  String? _albumId;
  bool _loading = true;
  bool _importing = false;

  @override
  void initState() { super.initState(); _load(); _search.addListener(() => setState(() {})); }
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final values = await Future.wait([SupabaseService.loadMediaItems(), SupabaseService.loadMediaAlbums()]);
      if (!mounted) return;
      setState(() {
        _items = values[0];
        _albums = values[1];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _items.where((item) {
      final fav = item['is_favorite'] == true;
      if (_filter == 'favorites' && !fav) return false;
      if (_filter == 'video' && item['media_type'] != 'video') return false;
      if (_filter == 'image' && item['media_type'] != 'image') return false;
      if (_albumId != null && item['album_id']?.toString() != _albumId) return false;
      if (q.isNotEmpty && !('${item['title']} ${item['author']}'.toLowerCase().contains(q))) return false;
      return true;
    }).toList();
  }

  Future<void> _importHistory() async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final downloads = await SupabaseService.loadDownloads();
      for (final item in downloads) {
        await SupabaseService.saveMediaItem(
          sourceUrl: (item['source_url'] ?? '').toString(),
          coverUrl: item['cover_url']?.toString(),
          title: (item['title'] ?? '').toString(),
          author: (item['author'] ?? '').toString(),
          mediaType: (item['media_type'] ?? 'video').toString() == 'audio' ? 'audio' : 'video',
        );
      }
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể nhập lịch sử: $e')));
    } finally { if (mounted) setState(() => _importing = false); }
  }

  Future<void> _createAlbum() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF191D27),
      title: const Text('Tạo album mới'),
      content: TextField(controller: controller, autofocus: true, maxLength: 40, decoration: const InputDecoration(hintText: 'Tên album')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Tạo')),
      ],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    try { await SupabaseService.createMediaAlbum(name); await _load(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể tạo album: $e'))); }
  }

  Future<void> _chooseAlbum(Map<String, dynamic> item) async {
    final selected = await showModalBottomSheet<String?>(
      context: context, backgroundColor: const Color(0xFF191D27),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const ListTile(title: Text('Chọn album', style: TextStyle(fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.all_inclusive), title: const Text('Bỏ khỏi album'), onTap: () => Navigator.pop(ctx, '')),
        ..._albums.map((album) => ListTile(
          leading: const Icon(Icons.folder_outlined, color: Color(0xFFFF8295)),
          title: Text(album['name'].toString()),
          onTap: () => Navigator.pop(ctx, album['id'].toString()),
        )),
      ])),
    );
    if (selected == null) return;
    await SupabaseService.moveMediaToAlbum(item['id'].toString(), selected.isEmpty ? null : selected);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Row(children: [
          const Expanded(child: Text('Media Center', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
          IconButton(tooltip: 'Nhập từ lịch sử tải', onPressed: _importing ? null : _importHistory,
            icon: _importing ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_for_offline_outlined, color: Color(0xFFFF8295))),
          IconButton(tooltip: 'Tạo album', onPressed: _createAlbum, icon: const Icon(Icons.create_new_folder_outlined, color: Color(0xFFFF8295))),
          IconButton(tooltip: 'Làm mới', onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: TextField(controller: _search, decoration: const InputDecoration(
          hintText: 'Tìm ảnh, video, tác giả...', prefixIcon: Icon(Icons.search_rounded),
          contentPadding: EdgeInsets.symmetric(vertical: 11),
        )),
      ),
      SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), children: [
        _chip('Tất cả', 'all'), _chip('Video', 'video'), _chip('Ảnh', 'image'), _chip('Yêu thích', 'favorites'),
      ])),
      if (_albums.isNotEmpty)
        SizedBox(height: 43, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(label: const Text('Mọi album'), selected: _albumId == null, onSelected: (_) => setState(() => _albumId = null))),
          ..._albums.map((a) => Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(
            label: Text(a['name'].toString()), selected: _albumId == a['id'].toString(),
            onSelected: (_) => setState(() => _albumId = a['id'].toString()),
          ))),
        ])),
      Expanded(child: _loading
        ? const Center(child: CircularProgressIndicator(color: _accent))
        : items.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.perm_media_outlined, size: 42, color: _accent.withOpacity(.6)),
              const SizedBox(height: 10),
              const Text('Chưa có nội dung trong Media Center', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              const Text('Dùng nút tải xuống phía trên để nhập các mục đã lưu.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white38)),
            ])))
          : RefreshIndicator(onRefresh: _load, color: _accent, child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: .78),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final cover = (item['cover_url'] ?? '').toString();
                final favorite = item['is_favorite'] == true;
                return Container(
                  decoration: BoxDecoration(color: const Color(0xFF191D27), borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _accent.withOpacity(.24))),
                  clipBehavior: Clip.antiAlias,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: Stack(fit: StackFit.expand, children: [
                      if (cover.isNotEmpty) Image.network(cover, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF292D38), child: Icon(Icons.perm_media_outlined)))
                      else const ColoredBox(color: Color(0xFF292D38), child: Icon(Icons.perm_media_outlined, size: 34)),
                      Positioned(left: 7, top: 7, child: DecoratedBox(
                        decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(20)),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text((item['media_type'] ?? 'video').toString().toUpperCase(), style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold))),
                      )),
                      Positioned(right: 3, top: 3, child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () async { await SupabaseService.setMediaFavorite(item['id'].toString(), !favorite); await _load(); },
                        icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: favorite ? _accent : Colors.white, size: 20),
                      )),
                    ])),
                    Padding(padding: const EdgeInsets.fromLTRB(9, 8, 5, 7), child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text((item['title'] ?? 'Nội dung đã lưu').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        Text((item['author'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.white54)),
                      ])),
                      IconButton(visualDensity: VisualDensity.compact, tooltip: 'Chọn album', onPressed: () => _chooseAlbum(item), icon: const Icon(Icons.folder_open_outlined, size: 18, color: Color(0xFFFF8295))),
                      IconButton(visualDensity: VisualDensity.compact, tooltip: 'Mở nội dung', onPressed: () async {
                        final uri = Uri.tryParse((item['source_url'] ?? '').toString());
                        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }, icon: const Icon(Icons.open_in_new_rounded, size: 17)),
                    ])),
                  ]),
                );
              },
            ))),
    ]);
  }

  Widget _chip(String label, String value) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(label: Text(label), selected: _filter == value, onSelected: (_) => setState(() => _filter = value)),
  );
}
