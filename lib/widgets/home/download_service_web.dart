import 'dart:async';
import 'dart:html' as html;

typedef DownloadProgressCallback = void Function(double progress);
typedef DownloadCompleteCallback = void Function(String path);
typedef DownloadErrorCallback = void Function(Object error);

Future<String?> downloadVideo(
  String url,
  String filename, {
  required DownloadProgressCallback onProgress,
  required DownloadCompleteCallback onComplete,
  required DownloadErrorCallback onError,
}) async {
  try {
    if (url.isEmpty) throw ArgumentError('The video URL is empty.');

    // Fetch the media first, then download a same-origin Blob URL. This avoids
    // navigating the current page to the remote TikTok CDN URL.
    final request = html.HttpRequest();
    request.open('GET', url);
    request.responseType = 'blob';
    request.onProgress.listen((event) {
      final loaded = event.loaded ?? 0;
      final total = event.total ?? 0;
      if (event.lengthComputable && total > 0) {
        onProgress(loaded / total * 100);
      }
    });

    final loaded = request.onLoad.first;
    final failed = request.onError.first.then((_) {
      throw StateError('Không thể tải tệp từ máy chủ video (có thể máy chủ chặn CORS).');
    });
    request.send();
    await Future.any([loaded, failed]);

    if (request.status == null || request.status! < 200 || request.status! >= 300) {
      throw StateError('Máy chủ video trả về mã HTTP ${request.status}.');
    }

    final blob = request.response as html.Blob;
    final objectUrl = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: objectUrl)
      ..download = filename
      ..style.display = 'none';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();

    onProgress(100);
    onComplete(url);
    Future<void>.delayed(const Duration(seconds: 2), () {
      html.Url.revokeObjectUrl(objectUrl);
    });
    return url;
  } catch (error) {
    onError(error);
    return null;
  }
}
