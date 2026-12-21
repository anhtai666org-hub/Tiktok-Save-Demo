import 'package:flutter/material.dart';

class LivePhotoWidget extends StatelessWidget {
  const LivePhotoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF365D);
    Widget target(IconData icon, String title, String detail) => Container(
      margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: const Color(0xFF171A22), borderRadius: BorderRadius.circular(17), border: Border.all(color: accent.withOpacity(.24))),
      child: Row(children: [
        Icon(icon, color: const Color(0xFFFF8295), size: 22), const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 3),
          Text(detail, style: const TextStyle(color: Colors.white60, fontSize: 10, height: 1.4)),
        ])),
      ]),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(17, 20, 17, 30),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(color: const Color(0xFF19131B), borderRadius: BorderRadius.circular(23), border: Border.all(color: accent.withOpacity(.42))),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.motion_photos_on_rounded, color: Color(0xFFFF8295), size: 32),
              SizedBox(height: 12),
              Text('VIDEO TO LIVE PHOTO', style: TextStyle(color: Color(0xFFFF8295), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
              SizedBox(height: 8),
              Text('Biến một đoạn video thành ảnh động tương thích với thiết bị.', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, height: 1.2)),
              SizedBox(height: 9),
              Text('Chọn đoạn video ngắn, xác định thời điểm ảnh bìa, chọn thiết bị đích và giữ hoặc tắt âm thanh theo nhu cầu.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.55)),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('ĐỊNH DẠNG ĐẦU RA', style: TextStyle(color: Color(0xFFFF8295), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          target(Icons.phone_iphone_rounded, 'iPhone / iPad', 'Ảnh JPG và video MOV được ghép cặp bằng mã định danh Apple.'),
          target(Icons.android_rounded, 'Android tiêu chuẩn', 'Một ảnh JPG có nhúng video MP4 và metadata Motion Photo.'),
          target(Icons.phone_android_rounded, 'vivo / iQOO', 'Ảnh JPG và video MP4 đi theo cặp, có metadata riêng của OriginOS.'),
          target(Icons.desktop_windows_rounded, 'Windows', 'Ảnh bìa JPG và video MP4 thông thường.'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF171A22), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
            child: const Text('Mã nguồn gốc đã được sao chép đầy đủ vào third_party/video-to-live-photo. Tuy nhiên, ứng dụng gốc dùng Python, PySide6 và FFmpeg cho Windows. Bộ chuyển đổi chạy trực tiếp trên trình duyệt cần được chuyển đổi riêng, nên chức năng xử lý web chưa được bật để tránh tạo tệp sai chuẩn.', style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.55)),
          ),
        ]),
      )),
    );
  }
}