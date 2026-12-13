import 'package:downloader_app/const/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:downloader_app/widgets/home/video_playback_screen.dart';
import 'package:hive/hive.dart';

import 'history/file_actions_stub.dart'
    if (dart.library.io) 'history/file_actions_io.dart'
    if (dart.library.html) 'history/file_actions_web.dart' as fileActions;

class MyCard extends StatefulWidget {
  final String cover;
  final String author;
  final String title;
  final String filePath;
  final int index;

  const MyCard({
    super.key,
    required this.cover,
    required this.author,
    required this.title,
    required this.filePath,
    required this.index,
  });

  @override
  State<MyCard> createState() => _MyCardState();
}

class _MyCardState extends State<MyCard> {
  late final Box historyBox;

  @override
  void initState() {
    super.initState();
    historyBox = Hive.box('historyBox');
  }

  Future<void> _openVideo() async {
    if (kIsWeb) {
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => VideoPlaybackScreen(
          videoUrl: widget.filePath,
          audioUrl: '',
          cover: widget.cover,
          author: widget.author,
          title: widget.title,
        ),
      ));
      return;
    }
    final opened = await fileActions.openSavedFile(widget.filePath);
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Center(child: Text('File is unavailable.'))),
      );
    }
  }

  Future<void> _removeVideo(int index) async {
    await historyBox.deleteAt(index);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Center(child: Text('Video removed from history.'))),
    );
  }

  Future<void> _deleteVideo(String path, int index) async {
    final deleted = await fileActions.deleteSavedFile(path);
    if (!mounted) return;
    if (deleted) {
      await historyBox.deleteAt(index);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Center(child: Text('Video deleted.'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Center(
            child: Text('This file cannot be deleted from the browser.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18.0),
      child: GestureDetector(
        onLongPress: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog(
            backgroundColor: AppColors.secondaryBgColor,
            shadowColor: AppColors.secondaryBgColor,
            surfaceTintColor: AppColors.secondaryBgColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogButton(dialogContext, 'Open', _openVideo),
                  _dialogButton(
                    dialogContext,
                    'Remove',
                    () => _removeVideo(widget.index),
                  ),
                  _dialogButton(
                    dialogContext,
                    'Delete',
                    () => _deleteVideo(widget.filePath, widget.index),
                  ),
                  const SizedBox(height: 15),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        ),
        onTap: _openVideo,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(.42), width: 1.1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.0),
                  child: SizedBox(
                    width: 80,
                    height: 80,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: CachedNetworkImage(
                        imageUrl: widget.cover,
                        placeholder: (context, url) =>
                            const CircularProgressIndicator(),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(widget.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                        widget.title.length > 65
                            ? widget.title.substring(0, 65)
                            : widget.title,
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dialogButton(
    BuildContext dialogContext,
    String label,
    Future<void> Function() action,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            action();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(dialogContext).colorScheme.primary,
            side: BorderSide(
              color: Theme.of(dialogContext).colorScheme.primary.withOpacity(.55),
            ),
            backgroundColor: Theme.of(dialogContext).colorScheme.primary.withOpacity(.06),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
