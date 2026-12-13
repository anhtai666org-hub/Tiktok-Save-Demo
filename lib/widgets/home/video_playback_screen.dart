import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/widgets/download_progress.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:video_player/video_player.dart';

import 'download_service_stub.dart'
    if (dart.library.io) 'download_service_io.dart'
    if (dart.library.html) 'download_service_web.dart' as downloader;

class VideoPlaybackScreen extends StatefulWidget {
  final String videoUrl;
  final String cover;
  final String author;
  final String title;
  final String id;

  const VideoPlaybackScreen({
    super.key,
    required this.videoUrl,
    required this.cover,
    required this.author,
    required this.title,
    this.id = 'saved',
  });

  @override
  State<VideoPlaybackScreen> createState() => _VideoPlaybackScreenState();
}

class _VideoPlaybackScreenState extends State<VideoPlaybackScreen> {
  late final VideoPlayerController _controller;
  late final Box _historyBox;
  bool _playerReady = false;
  bool _isDownloading = false;
  double _progress = 0;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _historyBox = Hive.box('historyBox');
    final uri = kIsWeb ? Uri.parse(widget.videoUrl) : Uri.parse(widget.videoUrl);
    _controller = VideoPlayerController.networkUrl(uri)
      ..initialize().then((_) {
        if (mounted) setState(() => _playerReady = true);
      }).catchError((_) {
        if (mounted) setState(() => _status = 'Không thể phát video này.');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    if (_isDownloading || widget.videoUrl.isEmpty) return;
    setState(() {
      _isDownloading = true;
      _progress = 0;
      _status = 'Đang chuẩn bị tải...';
    });
    await downloader.downloadVideo(
      widget.videoUrl,
      'TiktokSave-${widget.id}.mp4',
      onProgress: (value) {
        if (mounted) setState(() => _progress = value);
      },
      onComplete: (path) async {
        await _historyBox.add(History(
          cover: widget.cover,
          author: widget.author,
          title: widget.title,
          filePath: path,
        ));
        if (mounted) {
          setState(() {
            _isDownloading = false;
            _progress = 100;
            _status = 'Đã gửi yêu cầu tải. Kiểm tra thư mục tải xuống.';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isDownloading = false;
            _status = 'Tải video thất bại: $error';
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TRANG TẢI VIDEO',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final maxWidth = constraints.maxWidth > 760 ? 700.0 : 620.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colors.primary.withOpacity(.55), width: 1.3),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: AspectRatio(
                        aspectRatio: _playerReady ? _controller.value.aspectRatio : 9 / 16,
                        child: _playerReady
                            ? Stack(
                                alignment: Alignment.center,
                                children: [
                                  VideoPlayer(_controller),
                                  IconButton.filled(
                                    onPressed: () => setState(() {
                                      _controller.value.isPlaying
                                          ? _controller.pause()
                                          : _controller.play();
                                    }),
                                    iconSize: 34,
                                    style: IconButton.styleFrom(
                                      backgroundColor: colors.primary,
                                      foregroundColor: Colors.black,
                                    ),
                                    icon: Icon(_controller.value.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded),
                                  ),
                                  Positioned(
                                    left: 12, right: 12, bottom: 10,
                                    child: VideoProgressIndicator(
                                      _controller,
                                      allowScrubbing: true,
                                      colors: VideoProgressColors(
                                        playedColor: colors.primary,
                                        bufferedColor: Colors.white38,
                                        backgroundColor: Colors.white24,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Container(
                                color: const Color(0xFF090D0C),
                                child: Center(
                                  child: _status.isNotEmpty
                                      ? Text(_status, textAlign: TextAlign.center)
                                      : CircularProgressIndicator(color: colors.primary),
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.primary.withOpacity(.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.author,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 9),
                        Text(
                          widget.title.isEmpty ? 'Video TikTok' : widget.title,
                          style: TextStyle(color: colors.onSurface.withOpacity(.72), height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: _isDownloading ? null : _download,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(_isDownloading ? 'ĐANG TẢI ${_progress.toStringAsFixed(0)}%' : 'TẢI VIDEO VỀ MÁY',
                          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .6)),
                    ),
                  ),
                  if (_isDownloading) ...[
                    const SizedBox(height: 12),
                    DownloadProgress(progress: _progress),
                  ],
                  if (_status.isNotEmpty && !_playerReady) ...[
                    const SizedBox(height: 10),
                    Text(_status, textAlign: TextAlign.center),
                  ],
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
