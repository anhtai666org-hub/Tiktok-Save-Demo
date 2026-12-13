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

    // The browser handles the actual transfer. Cross-origin servers may ignore
    // the download attribute, in which case the video opens in a new tab.
    final anchor = html.AnchorElement(href: url)
      ..download = filename
      ..target = '_blank'
      ..rel = 'noopener';
    html.document.body?.append(anchor);
    anchor.click();
    anchor.remove();

    onProgress(100);
    onComplete(url);
    return url;
  } catch (error) {
    onError(error);
    return null;
  }
}
