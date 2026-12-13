import 'dart:html' as html;

void openOriginalVideo(String url) {
  if (url.isNotEmpty) html.window.open(url, '_blank');
}
