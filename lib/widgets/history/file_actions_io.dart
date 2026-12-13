import 'dart:io';

import 'package:open_file_plus/open_file_plus.dart';

Future<bool> openSavedFile(String path) async {
  final file = File(path);
  if (!await file.exists()) return false;
  await OpenFile.open(path);
  return true;
}

Future<bool> deleteSavedFile(String path) async {
  final file = File(path);
  if (!await file.exists()) return false;
  await file.delete();
  return true;
}
