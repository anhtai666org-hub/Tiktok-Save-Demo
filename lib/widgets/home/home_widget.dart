import 'package:downloader_app/api/tiktok_api.dart';
import 'package:downloader_app/models/Tiktok.dart';
import 'package:downloader_app/widgets/home/guide_widget.dart';
import 'package:downloader_app/widgets/home/result.dart';
import 'package:downloader_app/widgets/text_field.dart';
import 'package:flutter/material.dart';

class HomeWidget extends StatefulWidget {
  const HomeWidget({super.key});

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  final tiktokLinkController = TextEditingController();
  late final TiktokApiClient tiktokApiClient;
  Future<Tiktok?>? tiktokInfo;
  bool isLoading = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    tiktokApiClient = TiktokApiClient(apiUrl: '');
  }

  @override
  void dispose() {
    tiktokLinkController.dispose();
    super.dispose();
  }

  bool _isValidTiktokLink(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'tiktok.com' ||
            uri.host.endsWith('.tiktok.com'));
  }

  Future<void> _handleLinkChange(String value) async {
    if (!_isValidTiktokLink(value)) {
      setState(() {
        tiktokInfo = null;
        isLoading = false;
        errorMessage = null;
      });
      return;
    }

    setState(() {
      tiktokApiClient.apiUrl = value.trim();
      isLoading = true;
      errorMessage = null;
      tiktokInfo = tiktokApiClient.fetchTiktokInfo();
    });

    try {
      await tiktokInfo;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage =
            'Could not fetch video information. Check the link or try again.';
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MyTextField(
            controller: tiktokLinkController,
            hintText: 'Paste tiktok video link here',
            obscureText: false,
            icon: const Icon(Icons.link_outlined),
            borderRadius: 5.0,
            onChange: _handleLinkChange,
          ),
          const SizedBox(height: 20.0),
          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else if (errorMessage != null)
            Center(child: Text(errorMessage!, textAlign: TextAlign.center))
          else if (tiktokInfo == null)
            const Expanded(child: GuideWidget())
          else
            FutureBuilder<Tiktok?>(
              future: tiktokInfo,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load this TikTok video.'),
                  );
                }
                if (!snapshot.hasData || snapshot.data?.data == null) {
                  return const Center(child: Text('No video data found.'));
                }
                final data = snapshot.data!.data!;
                return Result(
                  cover: data.originCover ?? data.cover ?? '',
                  author: data.author?.nickname ?? 'TikTok creator',
                  title: data.title ?? '',
                  play: data.play ?? '',
                  id: data.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                );
              },
            ),
        ],
      ),
    );
  }
}
