import 'dart:html' as html;

Future<bool> openSavedFile(String path) async {
  if (path.isEmpty) return false;
  html.window.open(path, '_blank');
  return true;
}

Future<bool> deleteSavedFile(String path) async => false;
