import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/widgets/home/video_playback_screen.dart';
import 'package:hive/hive.dart';
import 'history/file_actions_stub.dart'
    if (dart.library.io) 'history/file_actions_io.dart'
    if (dart.library.html) 'history/file_actions_web.dart' as fileActions;

class MyCard extends StatefulWidget {
  final String cover, author, title, filePath;
  final String mediaType, audioPath, audioUrl, sourceUrl;
  final List<String> imageUrls, filePaths;
  final int index;
  const MyCard({
    super.key,
    required this.cover,
    required this.author,
    required this.title,
    required this.filePath,
    required this.index,
    this.mediaType = 'video',
    this.audioPath = '',
    this.audioUrl = '',
    this.sourceUrl = '',
    this.imageUrls = const [],
    this.filePaths = const [],
  });

  @override
  State<MyCard> createState() => _MyCardState();
}

class _MyCardState extends State<MyCard> {
  late final Box historyBox;
  @override
  void initState() { super.initState(); historyBox = Hive.box('historyBox'); }

  String get _typeLabel {
    switch (widget.mediaType) {
      case 'image': return 'ẢNH';
      case 'image_collection': return 'BỘ ẢNH · ${widget.imageUrls.length}';
      case 'audio': return 'ÂM THANH';
      case 'live_photo': return 'LIVE PHOTO';
      case 'motion_photo': return 'MOTION PHOTO';
      default: return 'VIDEO';
    }
  }

  Future<void> _open() async {
    if (widget.mediaType == 'image_collection' && widget.imageUrls.isNotEmpty) {
      await showDialog<void>(context: context, builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF11131A),
        insetPadding: const EdgeInsets.all(14),
        child: SizedBox(height: MediaQuery.of(ctx).size.height * .72, child: Column(children: [
          Padding(padding: const EdgeInsets.all(12), child: Row(children: [
            Expanded(child: Text('Bộ ảnh · ${widget.imageUrls.length} ảnh', style: const TextStyle(fontWeight: FontWeight.w800))),
            IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
          ])),
          Expanded(child: PageView.builder(
            itemCount: widget.imageUrls.length,
            itemBuilder: (_, i) => InteractiveViewer(child: Image.network(widget.imageUrls[i], fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined, size: 40)))),
          )),
        ])),
      ));
      return;
    }
    if (widget.mediaType == 'video') {
      if (!kIsWeb) {
        final opened = await fileActions.openSavedFile(widget.filePath);
        if (!mounted) return;
        if (!opened) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở video đã lưu.')),
        );
        return;
      }
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoPlaybackScreen(
        videoUrl: widget.filePath, audioUrl: widget.audioUrl, cover: widget.cover,
        author: widget.author, title: widget.title, originalUrl: widget.sourceUrl,
      )));
      return;
    }
    final path = widget.audioPath.isNotEmpty ? widget.audioPath : widget.filePath;
    final opened = await fileActions.openSavedFile(path);
    if (!mounted) return;
    if (!opened) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không thể mở tệp này trên trình duyệt hiện tại.')),
    );
  }

  Future<void> _delete() async {
    final paths = <String>{...widget.filePaths, widget.filePath, widget.audioPath}
      ..removeWhere((path) => path.isEmpty);
    if (paths.isEmpty) return;
    var allDeleted = true;
    for (final path in paths) {
      if (!await fileActions.deleteSavedFile(path)) allDeleted = false;
    }
    if (!mounted) return;
    if (allDeleted) {
      await historyBox.deleteAt(widget.index);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa tệp khỏi thiết bị và lịch sử.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trình duyệt không cho phép xóa tệp đã tải từ thư mục Downloads.')),
      );
    }
  }

  Future<void> _toggleFavorite() async {
    final old = historyBox.getAt(widget.index) as History;
    await historyBox.putAt(widget.index, History(
      cover: old.cover, author: old.author, title: old.title, filePath: old.filePath,
      mediaType: old.mediaType, audioPath: old.audioPath, audioUrl: old.audioUrl,
      imageUrls: old.imageUrls, filePaths: old.filePaths, sourceUrl: old.sourceUrl,
      isFavorite: !old.isFavorite,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = historyBox.getAt(widget.index) as History;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF171A22),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x66FF7188)),
        boxShadow: [BoxShadow(color: const Color(0xFFFF365D).withOpacity(.055), blurRadius: 12)],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: _open,
        child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(
            width: 66, height: 66,
            child: widget.cover.startsWith('http')
              ? CachedNetworkImage(imageUrl: widget.cover, fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF292D38), child: Icon(Icons.perm_media_outlined)))
              : const ColoredBox(color: Color(0xFF292D38), child: Icon(Icons.perm_media_outlined)),
          )),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_typeLabel, style: const TextStyle(color: Color(0xFFFF8295), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 4),
            Text(widget.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 3),
            Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10, height: 1.3)),
          ])),
          IconButton(tooltip: item.isFavorite ? 'Bỏ yêu thích' : 'Yêu thích',
            onPressed: _toggleFavorite,
            icon: Icon(item.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: item.isFavorite ? const Color(0xFFFF365D) : Colors.white54, size: 19)),
          IconButton(tooltip: 'Xóa tệp', onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 19)),
        ])),
      ),
    );
  }
}
