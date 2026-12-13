import 'package:downloader_app/models/History.dart';
import 'package:downloader_app/widgets/download_progress.dart';
import 'package:downloader_app/widgets/home/video_info_card.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import 'download_service_stub.dart'
    if (dart.library.io) 'download_service_io.dart'
    if (dart.library.html) 'download_service_web.dart' as downloader;

class Result extends StatefulWidget {
  final String cover;
  final String author;
  final String title;
  final String play;
  final String id;

  const Result({
    super.key,
    required this.cover,
    required this.author,
    required this.title,
    required this.play,
    required this.id,
  });

  @override
  State<Result> createState() => _ResultState();
}

class _ResultState extends State<Result> {
  late final Box historyBox;
  double? _progress;
  String _status = '';
  bool _isDownloading = false;
  bool _isDownloadFinish = false;

  @override
  void initState() {
    super.initState();
    historyBox = Hive.box('historyBox');
  }

  Future<void> _addHistory(String filePath) async {
    final newHistory = History(
      cover: widget.cover,
      author: widget.author,
      title: widget.title,
      filePath: filePath,
    );
    await historyBox.add(newHistory);
  }

  Future<void> _downloadVideo(BuildContext context) async {
    if (widget.play.isEmpty || _isDownloading) return;

    setState(() {
      _isDownloading = true;
      _progress = 0;
      _status = 'Đang chuẩn bị tải...';
    });

    await downloader.downloadVideo(
      widget.play,
      'TiktokSave-${widget.id}.mp4',
      onProgress: (progress) {
        if (!mounted) return;
        setState(() {
          _progress = progress;
          _status = 'Đang tải: ${progress.toStringAsFixed(0)}%';
        });
      },
      onComplete: (path) async {
        await _addHistory(path);
        if (!mounted) return;
        setState(() {
          _progress = null;
          _status = 'Đã gửi yêu cầu tải. Kiểm tra thư mục tải xuống của trình duyệt.';
          _isDownloading = false;
          _isDownloadFinish = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Center(child: Text('Đã bắt đầu tải video.'))),
        );
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _progress = null;
          _status = 'Download error: $error';
          _isDownloading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Center(child: Text('Tải video thất bại.'))),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        VideoInfoCard(
          cover: widget.cover,
          author: widget.author,
          title: widget.title,
          children: [
            if (_isDownloading) ...[
              const SizedBox(height: 12.0),
              DownloadProgress(progress: _progress ?? 0),
              const SizedBox(height: 2.0),
              Text(_status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10.0)),
              const SizedBox(height: 10.0),
            ],
            if (!_isDownloading && !_isDownloadFinish) ...[
              const SizedBox(height: 8.0),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _downloadVideo(context),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  child: const Text(
                    'TẢI VIDEO VỀ MÁY',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (_isDownloadFinish) ...[
          const SizedBox(height: 20.0),
          Text(_status,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.0)),
        ],
      ],
    );
  }
}
