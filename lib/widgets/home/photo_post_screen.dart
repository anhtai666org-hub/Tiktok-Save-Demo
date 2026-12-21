import 'dart:async';

import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:downloader_app/widgets/download_progress.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import 'download_service_stub.dart'
    if (dart.library.io) 'download_service_io.dart'
    if (dart.library.html) 'download_service_web.dart' as downloader;

class PhotoPostScreen extends StatefulWidget {
  final List<String> images;
  final String cover;
  final String author;
  final String title;
  final String id;
  final String originalUrl;
  final String audioUrl;

  const PhotoPostScreen({
    super.key,
    required this.images,
    required this.cover,
    required this.author,
    required this.title,
    required this.id,
    required this.originalUrl,
    this.audioUrl = '',
  });

  @override
  State<PhotoPostScreen> createState() => _PhotoPostScreenState();
}

class _PhotoPostScreenState extends State<PhotoPostScreen> {
  late final Box _historyBox;
  int _current = 0;
  int? _downloadingIndex;
  double _progress = 0;
  String _status = '';
  bool _batchMode = false;
  final List<String> _batchPaths = [];

  @override
  void initState() {
    super.initState();
    _historyBox = Hive.box('historyBox');
  }

  Future<bool> _downloadImage(int index) async {
    if (_downloadingIndex != null) return false;
    final url = widget.images[index];
    if (url.isEmpty) return false;

    setState(() {
      _downloadingIndex = index;
      _progress = 0;
      _status = 'Đang tải ảnh ${index + 1}/${widget.images.length}...';
    });

    final completer = Completer<bool>();
    await downloader.downloadVideo(
      url,
      'LoadTik-${widget.id}-${index + 1}.jpg',
      onProgress: (value) {
        if (mounted) setState(() => _progress = value);
      },
      onComplete: (path) async {
        if (_batchMode) {
          _batchPaths.add(path);
        } else {
          await _saveImageRecord([path]);
        }
        if (!completer.isCompleted) completer.complete(true);
      },
      onError: (error) {
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    final success = await completer.future;
    if (mounted) {
      setState(() {
        _downloadingIndex = null;
        _progress = success ? 100 : 0;
        _status = success
            ? 'Đã tải ảnh ${index + 1}.'
            : 'Tải ảnh thất bại. Hãy thử lại.';
      });
    }
    return success;
  }

  Future<void> _downloadAll() async {
    if (_downloadingIndex != null) return;
    var completed = 0;
    _batchMode = true;
    _batchPaths.clear();
    for (var i = 0; i < widget.images.length; i++) {
      if (!mounted) return;
      final success = await _downloadImage(i);
      if (success) completed++;
      if (i < widget.images.length - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    }
    _batchMode = false;
    if (_batchPaths.isNotEmpty) await _saveImageRecord(_batchPaths);
    if (mounted) {
      setState(() {
        _status = 'Đã tải $completed/${widget.images.length} ảnh.';
      });
    }
  }

  Future<void> _saveImageRecord(List<String> downloadedPaths) async {
    final existingIndex = _historyBox.values.toList().indexWhere((value) =>
      value is History && value.sourceUrl == widget.originalUrl &&
      value.mediaType == 'image_collection');
    final old = existingIndex >= 0 ? _historyBox.getAt(existingIndex) as History : null;
    final paths = <String>{...?old?.filePaths, ...downloadedPaths}.toList();
    final record = History(
      cover: widget.cover,
      author: widget.author,
      title: widget.title,
      filePath: paths.first,
      mediaType: 'image_collection',
      audioUrl: widget.audioUrl,
      imageUrls: List<String>.from(widget.images),
      filePaths: paths,
      sourceUrl: widget.originalUrl,
      isFavorite: old?.isFavorite ?? false,
    );
    if (existingIndex >= 0) {
      await _historyBox.putAt(existingIndex, record);
    } else {
      await _historyBox.add(record);
    }
    await SupabaseService.touchGuestLocalExpiry();
    if (existingIndex < 0) {
      try {
        await SupabaseService.saveDownload(
          sourceUrl: widget.originalUrl,
          videoId: '${widget.id}-photo-set',
          coverUrl: widget.cover,
          author: widget.author,
          title: widget.title,
          mediaType: 'image_collection',
        );
      } catch (_) {}
    }
  }

  Future<void> _downloadAudio() async {
    if (_downloadingIndex != null || widget.audioUrl.isEmpty) return;
    setState(() { _downloadingIndex = -1; _progress = 0; _status = 'Đang tải âm thanh...'; });
    final completer = Completer<bool>();
    await downloader.downloadVideo(
      widget.audioUrl, 'LoadTik-${widget.id}-audio.mp3',
      onProgress: (value) { if (mounted) setState(() => _progress = value); },
      onComplete: (path) async {
        await _historyBox.add(History(
          cover: widget.cover, author: widget.author, title: widget.title,
          filePath: path, mediaType: 'audio', audioPath: path,
          audioUrl: widget.audioUrl, filePaths: [path], sourceUrl: widget.originalUrl,
        ));
        await SupabaseService.touchGuestLocalExpiry();
        try {
          await SupabaseService.saveDownload(
            sourceUrl: widget.originalUrl, videoId: '${widget.id}-audio',
            coverUrl: widget.cover, author: widget.author, title: widget.title,
            mediaType: 'audio',
          );
        } catch (_) {}
        if (!completer.isCompleted) completer.complete(true);
      },
      onError: (_) { if (!completer.isCompleted) completer.complete(false); },
    );
    final success = await completer.future;
    if (mounted) setState(() { _downloadingIndex = null; _progress = success ? 100 : 0; _status = success ? 'Đã tải âm thanh.' : 'Tải âm thanh thất bại.'; });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TẢI BÀI ĐĂNG ẢNH',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth > 760 ? 700.0 : 620.0;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: colors.primary.withOpacity(.4)),
                      ),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 4 / 5,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: PageView.builder(
                                itemCount: widget.images.length,
                                onPageChanged: (index) => setState(() => _current = index),
                                itemBuilder: (context, index) => InteractiveViewer(
                                  child: Image.network(
                                    widget.images[index],
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(Icons.broken_image_outlined, size: 48),
                                    ),
                                    loadingBuilder: (context, child, progress) =>
                                        progress == null
                                            ? child
                                            : const Center(child: CircularProgressIndicator()),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'ẢNH ${_current + 1} / ${widget.images.length}',
                            style: TextStyle(
                              color: colors.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.outline.withOpacity(.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.author,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const SizedBox(height: 7),
                          Text(widget.title.isEmpty ? 'TikTok photo post' : widget.title,
                              style: TextStyle(color: colors.onSurface.withOpacity(.7))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _downloadingIndex == null
                            ? () => _downloadImage(_current)
                            : null,
                        icon: const Icon(Icons.download_rounded),
                        label: Text(
                          _downloadingIndex == _current
                              ? 'ĐANG TẢI ${_progress.toStringAsFixed(0)}%'
                              : 'TẢI ẢNH NÀY',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    if (widget.audioUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(height: 52, child: OutlinedButton.icon(
                        onPressed: _downloadingIndex == null ? _downloadAudio : null,
                        icon: const Icon(Icons.music_note_rounded),
                        label: const Text('TẢI ÂM THANH (MP3)', style: TextStyle(fontWeight: FontWeight.w900)),
                      )),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _downloadingIndex == null ? _downloadAll : null,
                        icon: const Icon(Icons.collections_rounded),
                        label: const Text('TẢI TẤT CẢ ẢNH',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    if (_downloadingIndex != null) ...[
                      const SizedBox(height: 12),
                      DownloadProgress(progress: _progress),
                    ],
                    if (_status.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(_status, textAlign: TextAlign.center,
                          style: TextStyle(color: colors.onSurface.withOpacity(.75))),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
