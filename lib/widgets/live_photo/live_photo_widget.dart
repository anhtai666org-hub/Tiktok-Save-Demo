import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'live_photo_stub.dart' if (dart.library.html) 'live_photo_web.dart' as browser;

class LivePhotoWidget extends StatefulWidget {
  const LivePhotoWidget({super.key});
  @override
  State<LivePhotoWidget> createState() => _LivePhotoWidgetState();
}

class _LivePhotoWidgetState extends State<LivePhotoWidget> {
  static const _blue = Color(0xFF3478F6);
  PlatformFile? _video;
  Uint8List? _bytes;
  double _coverSeconds = 0;
  bool _busy = false;
  String? _message;
  String? _error;

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video, allowMultiple: false, withData: true);
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) {
      setState(() => _error = 'Trình duyệt không đọc được dữ liệu tệp này.');
      return;
    }
    setState(() { _video = file; _bytes = file.bytes; _coverSeconds = 0; _message = null; _error = null; });
  }

  Future<void> _convertAndroid() async {
    final bytes = _bytes;
    final file = _video;
    if (bytes == null || file == null || _busy) return;
    setState(() { _busy = true; _error = null; _message = 'Đang tạo ảnh bìa và đóng gói Motion Photo...'; });
    try {
      final mime = file.name.toLowerCase().endsWith('.mp4') ? 'video/mp4' : 'video/quicktime';
      final output = await browser.makeAndroidMotionPhoto(bytes, mime, _coverSeconds);
      final base = file.name.replaceAll(RegExp(r'\.[^.]+$'), '').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      browser.saveBrowserFile(output, '${base}MP.jpg', 'image/jpeg');
      if (mounted) setState(() => _message = 'Đã tạo Motion Photo Android. Tệp đã được gửi về trình duyệt tải xuống.');
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _message = null; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(
        color: const Color(0xFF121D2E), borderRadius: BorderRadius.circular(22), border: Border.all(color: _blue.withOpacity(.45)),
        boxShadow: [BoxShadow(color: _blue.withOpacity(.08), blurRadius: 22, offset: const Offset(0,8))]),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.motion_photos_on_rounded, color: Color(0xFF83B5FF), size: 34),
          SizedBox(height: 12),
          Text('LIVE PHOTO STUDIO', style: TextStyle(color: Color(0xFF83B5FF), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
          SizedBox(height: 8),
          Text('Tạo ảnh động ngay trên thiết bị', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          SizedBox(height: 8),
          Text('Tệp video được xử lý trong trình duyệt. Không tải video lên máy chủ.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.55)),
        ]),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: _busy ? null : _pickVideo, icon: const Icon(Icons.video_library_outlined), label: const Text('Chọn video từ thiết bị'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder(), side: BorderSide(color: _blue.withOpacity(.6)))),
      if (_video != null) ...[
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF141B27), borderRadius: BorderRadius.circular(17), border: Border.all(color: Colors.white12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.movie_outlined, color: Color(0xFF83B5FF)), const SizedBox(width: 9), Expanded(child: Text(_video!.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)))]),
          const SizedBox(height: 6),
          Text('Dung lượng: ${(_video!.size / 1024 / 1024).toStringAsFixed(2)} MB', style: const TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 12),
          const Text('Vị trí ảnh bìa (giây)', style: TextStyle(fontSize: 12, color: Colors.white70)),
          Slider(value: _coverSeconds, min: 0, max: 30, divisions: 300, label: _coverSeconds.toStringAsFixed(1), onChanged: _busy ? null : (v) => setState(() => _coverSeconds = v)),
          FilledButton.icon(onPressed: _busy ? null : _convertAndroid, icon: const Icon(Icons.auto_awesome_rounded), label: const Text('Tạo Android Motion Photo'),
            style: FilledButton.styleFrom(backgroundColor: _blue, minimumSize: const Size.fromHeight(48))),
        ])),
      ],
      if (_busy) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator(minHeight: 3)),
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: const TextStyle(color: Color(0xFF83B5FF), fontSize: 12))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12))),
      const SizedBox(height: 20),
      const Text('ĐỊNH DẠNG ĐẦU RA', style: TextStyle(color: Color(0xFF83B5FF), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      _format(Icons.android_rounded, 'Android Motion Photo', 'Đang hỗ trợ MP4 đầu vào, tạo một tệp JPG nhúng video và metadata Motion Photo 1.0.', true),
      _format(Icons.phone_iphone_rounded, 'Apple Live Photo', 'Chưa bật xuất chuẩn Apple: cần ghép cặp JPEG/MOV và metadata riêng của Apple.', false),
      _format(Icons.phone_android_rounded, 'vivo / iQOO Motion Photo', 'Chưa bật metadata độc quyền của từng dòng máy.', false),
      _format(Icons.desktop_windows_rounded, 'Ảnh bìa + video', 'Có thể xuất riêng ảnh bìa và video ở bước tiếp theo.', false),
      const SizedBox(height: 10),
      const Text('Lưu ý: hiện bộ chuyển đổi yêu cầu video MP4 hợp lệ. Các tệp nguồn được xử lý cục bộ trong trình duyệt; trình duyệt có thể giới hạn dung lượng video do bộ nhớ thiết bị.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5)),
    ]))),
  );

  Widget _format(IconData icon, String title, String detail, bool enabled) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFF141B27), borderRadius: BorderRadius.circular(15), border: Border.all(color: enabled ? _blue.withOpacity(.4) : Colors.white10)),
    child: Row(children: [Icon(icon, color: enabled ? const Color(0xFF83B5FF) : Colors.white38, size: 22), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
      const SizedBox(height: 3), Text(detail, style: const TextStyle(color: Colors.white60, fontSize: 10, height: 1.4)),
    ])), if (enabled) const Icon(Icons.check_circle_rounded, color: Color(0xFF83B5FF), size: 17)]),
  );
}
