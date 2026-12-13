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
  onError(UnsupportedError('Downloads are not supported on this platform.'));
  return null;
}
