import 'package:downloader_app/api/tiktok_api.dart';
import 'package:downloader_app/models/Tiktok.dart';
import 'package:downloader_app/widgets/home/result.dart';
import 'package:downloader_app/widgets/text_field.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeWidget extends StatefulWidget {
  final ValueNotifier<String?> downloadRequest;
  const HomeWidget({super.key, required this.downloadRequest});

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  final tiktokLinkController = TextEditingController();
  late final TiktokApiClient tiktokApiClient;
  Future<Tiktok?>? tiktokInfo;
  bool isLoading = false;
  String? errorMessage;
  bool hasRequested = false;
  bool hasAnalyzed = false;

  @override
  void initState() {
    super.initState();
    tiktokApiClient = TiktokApiClient(apiUrl: '');
    widget.downloadRequest.addListener(_handleDownloadRequest);
  }

  void _handleDownloadRequest() {
    final url = widget.downloadRequest.value;
    if (url == null || url.isEmpty || !mounted) return;
    tiktokLinkController.text = url;
    _fetchVideo();
    widget.downloadRequest.value = null;
  }

  @override
  void dispose() {
    widget.downloadRequest.removeListener(_handleDownloadRequest);
    tiktokLinkController.dispose();
    super.dispose();
  }

  bool _isValidTiktokLink(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        (uri.host == 'tiktok.com' || uri.host.endsWith('.tiktok.com'));
  }

  Future<void> _fetchVideo() async {
    final link = tiktokLinkController.text.trim();

    if (!_isValidTiktokLink(link)) {
      setState(() {
        errorMessage = 'Link TikTok không hợp lệ. Hãy kiểm tra lại đường dẫn.';
        tiktokInfo = null;
        hasRequested = false;
        hasAnalyzed = false;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    tiktokApiClient.apiUrl = link;
    final request = tiktokApiClient.fetchTiktokInfo();

    setState(() {
      isLoading = true;
      errorMessage = null;
      hasRequested = true;
      hasAnalyzed = false;
      tiktokInfo = request;
    });

    try {
      final response = await request;
      if (!mounted) return;
      if (response?.data == null) {
        setState(() {
          errorMessage = 'Không tìm thấy dữ liệu video. Hãy thử một liên kết khác.';
        });
      } else {
        setState(() => hasAnalyzed = true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Không thể lấy dữ liệu video. Kiểm tra liên kết rồi thử lại.';
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _onLinkChanged(String value) {
    setState(() {
      errorMessage = null;
      hasRequested = false;
      hasAnalyzed = false;
      tiktokInfo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final linkIsValid = _isValidTiktokLink(tiktokLinkController.text);
    final canAnalyze = linkIsValid && !isLoading && !hasAnalyzed;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth > 760 ? 680.0 : 560.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: contentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: colors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: colors.primary.withOpacity(0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, size: 15, color: colors.primary),
                        const SizedBox(width: 6),
                        Text(
                          'FAST • SIMPLE • CLEAN',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Save your\nfavorite videos.',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.02,
                      letterSpacing: -1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tải video TikTok nhanh chóng. Dán liên kết để bắt đầu phân tích.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withOpacity(0.62),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colors.outline.withOpacity(0.22)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'VIDEO LINK',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        MyTextField(
                          controller: tiktokLinkController,
                          hintText: 'Dán liên kết TikTok tại đây...',
                          obscureText: false,
                          readOnly: isLoading,
                          icon: const Icon(Icons.link_rounded),
                          borderRadius: 13,
                          onChange: _onLinkChanged,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: canAnalyze ? _fetchVideo : null,
                            icon: isLoading
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black,
                                    ),
                                  )
                                : const Icon(Icons.search_rounded),
                            label: Text(
                              isLoading ? 'ĐANG PHÂN TÍCH...' : hasAnalyzed ? 'ĐÃ PHÂN TÍCH XONG' : 'PHÂN TÍCH VIDEO',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: canAnalyze || isLoading || hasAnalyzed ? colors.primary : const Color(0xFF343A3A),
                              foregroundColor: canAnalyze || isLoading || hasAnalyzed ? Colors.black : Colors.white54,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ),
                        if (errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: isLoading
                        ? _LoadingPanel(key: const ValueKey('loading'))
                        : (tiktokInfo != null && errorMessage == null)
                            ? FutureBuilder<Tiktok?>(
                                key: const ValueKey('result'),
                                future: tiktokInfo,
                                builder: (context, snapshot) {
                                  if (snapshot.hasError || snapshot.data?.data == null) {
                                    return const SizedBox.shrink();
                                  }
                                  final data = snapshot.data!.data!;
                                  return Result(
                                    cover: data.originCover ?? data.cover ?? (data.images.isNotEmpty ? data.images.first : ''),
                                    images: data.images.map((image) => kIsWeb
                                        ? Uri.base.resolve('/api/video').replace(queryParameters: {'url': image}).toString()
                                        : image).toList(),
                                    author: data.author?.nickname ?? 'TikTok creator',
                                    title: data.title ?? '',
                                    play: kIsWeb && (data.play ?? '').isNotEmpty
                                        ? Uri.base.resolve('/api/video').replace(queryParameters: {'url': data.play!}).toString()
                                        : data.play ?? '',
                                    audioUrl: kIsWeb && ((data.musicInfo?.play ?? data.music) ?? '').isNotEmpty
                                        ? Uri.base.resolve('/api/video').replace(queryParameters: {'url': data.musicInfo?.play ?? data.music!}).toString()
                                        : (data.musicInfo?.play ?? data.music ?? ''),
                                    id: data.id ??
                                        DateTime.now().millisecondsSinceEpoch.toString(),
                                    originalUrl: tiktokLinkController.text.trim(),
                                  );
                                },
                              )
                            : _HowItWorks(key: const ValueKey('guide')),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 14, color: colors.onSurface.withOpacity(0.45)),
                      const SizedBox(width: 6),
                      Text(
                        'Chỉ cần liên kết video công khai',
                        style: TextStyle(
                          color: colors.onSurface.withOpacity(0.45),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surface.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: colors.primary.withOpacity(0.18)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'CREATED BY NINA',
                          style: TextStyle(
                            color: colors.onSurface.withOpacity(0.5),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _CreatorLink(
                          label: '@ninavtokervietnam',
                          subtitle: 'TIKTOK VIỆT NAM',
                          url: 'https://www.tiktok.com/@ninavtokervietnam',
                        ),
                        const SizedBox(height: 8),
                        _CreatorLink(
                          label: '@nina_vtoker_nihon',
                          subtitle: 'TIKTOK NHẬT',
                          url: 'https://www.tiktok.com/@nina_vtoker_nihon',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primary.withOpacity(0.22)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Đang tải dữ liệu video...',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            'Đang kết nối và lấy thông tin từ TikTok',
            style: TextStyle(
              color: colors.onSurface.withOpacity(0.55),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const items = [
      (Icons.content_copy_rounded, 'Sao chép liên kết', 'Mở TikTok và sao chép link video bạn muốn lưu.'),
      (Icons.manage_search_rounded, 'Phân tích video', 'Dán link vào ô phía trên rồi nhấn Phân tích video.'),
      (Icons.download_rounded, 'Tải về thiết bị', 'Khi dữ liệu sẵn sàng, nhấn nút tải video về máy.'),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface.withOpacity(0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CÁCH SỬ DỤNG',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(items[i].$1, color: colors.primary, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$2,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        items[i].$3,
                        style: TextStyle(
                          color: colors.onSurface.withOpacity(0.55),
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (i != items.length - 1) const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _CreatorLink extends StatelessWidget {
  const _CreatorLink({
    required this.label,
    required this.subtitle,
    required this.url,
  });

  final String label;
  final String subtitle;
  final String url;

  Future<void> _open() async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: _open,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: colors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.primary.withOpacity(0.16)),
        ),
        child: Row(
          children: [
            Icon(Icons.music_note_rounded, color: colors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: colors.onSurface.withOpacity(0.5), fontSize: 9, letterSpacing: 1)),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded, color: colors.primary, size: 16),
          ],
        ),
      ),
    );
  }
}
