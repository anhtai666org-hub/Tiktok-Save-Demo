import 'dart:async';

import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/widgets/download_progress.dart';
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
  final String originalUrl;

  const VideoPlaybackScreen({
    super.key,
    required this.videoUrl,
    required this.cover,
    required this.author,
    required this.title,
    this.id = 'saved',
    this.originalUrl = '',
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
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..addListener(_onPlayerChanged)
      ..initialize().then((_) {
        if (mounted) setState(() => _playerReady = true);
      }).catchError((_) {
        if (mounted) setState(() => _status = 'Không thể phát video này.');
      });
  }

  void _onPlayerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onPlayerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    if (!_playerReady) return;
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      _controller.play();
    }
  }

  Future<void> _download() async {
    if (_isDownloading || widget.videoUrl.isEmpty) return;
    setState(() {
      _isDownloading = true;
      _progress = 0;
      _status = 'Đang tải video...';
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
            _status = 'Tải video hoàn tất.';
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
    final isPlaying = _playerReady && _controller.value.isPlaying;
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
                            ? GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _togglePlayback,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox.expand(
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: SizedBox(
                                          width: _controller.value.size.width,
                                          height: _controller.value.size.height,
                                          child: VideoPlayer(_controller),
                                        ),
                                      ),
                                    ),
                                    if (!isPlaying)
                                      IgnorePointer(
                                        child: Container(
                                          width: 76,
                                          height: 76,
                                          decoration: BoxDecoration(
                                            color: colors.primary.withOpacity(.94),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.play_arrow_rounded,
                                              color: Colors.black, size: 48),
                                        ),
                                      ),
                                    Positioned(
                                      left: 12, right: 12, bottom: 10,
                                      child: GestureDetector(
                                        onTap: () {},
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
                                    ),
                                  ],
                                ),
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
                  if (widget.originalUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // Open the source TikTok page without replacing this app screen.
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => _OriginalVideoPage(url: widget.originalUrl),
                          ));
                        },
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('XEM VIDEO GỐC',
                            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.primary,
                          side: BorderSide(color: colors.primary.withOpacity(.7)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                  if (_isDownloading) ...[
                    const SizedBox(height: 12),
                    DownloadProgress(progress: _progress),
                  ],
                  if (_status.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(_status, textAlign: TextAlign.center,
                        style: TextStyle(color: colors.onSurface.withOpacity(.7))),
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

class _OriginalVideoPage extends StatelessWidget {
  final String url;
  const _OriginalVideoPage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VIDEO GỐC'),
        actions: [
          IconButton(
            tooltip: 'Mở liên kết TikTok',
            icon: const Icon(Icons.open_in_browser_rounded),
            onPressed: () {
              // The source page is shown inside this navigation route.
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(url, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
