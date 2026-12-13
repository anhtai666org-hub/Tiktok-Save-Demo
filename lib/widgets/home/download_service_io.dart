import 'package:flutter_file_downloader/flutter_file_downloader.dart';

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
    final file = await FileDownloader.downloadFile(
      url: url,
      name: filename,
      downloadDestination: DownloadDestinations.publicDownloads,
      subPath: 'TiktokSave',
      notificationType: NotificationType.all,
      onProgress: (name, progress) => onProgress(progress),
      onDownloadCompleted: onComplete,
      onDownloadError: onError,
    );
    return file?.path;
  } catch (error) {
    onError(error);
    return null;
  }
}
