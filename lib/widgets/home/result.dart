import 'package:downloader_app/widgets/home/video_info_card.dart';
import 'package:downloader_app/widgets/home/video_playback_screen.dart';
import 'package:downloader_app/widgets/home/photo_post_screen.dart';
import 'package:flutter/material.dart';

class Result extends StatelessWidget {
  final String cover;
  final String author;
  final String title;
  final String play;
  final String audioUrl;
  final String id;
  final String originalUrl;
  final List<String> images;

  const Result({
    super.key,
    required this.cover,
    required this.author,
    required this.title,
    required this.play,
    required this.audioUrl,
    required this.id,
    required this.originalUrl,
    this.images = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VideoInfoCard(
          cover: cover,
          author: author,
          title: title,
          children: const [],
          isPhoto: images.isNotEmpty,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            onPressed: images.isNotEmpty
                ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PhotoPostScreen(
                          images: images,
                          cover: cover,
                          author: author,
                          title: title,
                          id: id,
                          originalUrl: originalUrl,
                          audioUrl: audioUrl,
                        ),
                      ),
                    )
                : play.isEmpty
                    ? null
                    : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => VideoPlaybackScreen(
                          videoUrl: play,
                          audioUrl: audioUrl,
                          cover: cover,
                          author: author,
                          title: title,
                          id: id,
                          originalUrl: originalUrl,
                        ),
                      ),
                    ),
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: Text(images.isNotEmpty ? 'XEM VÀ TẢI ẢNH' : 'CHUYỂN SANG TRANG TẢI',
                style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.primary.withOpacity(.8), width: 1.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}
