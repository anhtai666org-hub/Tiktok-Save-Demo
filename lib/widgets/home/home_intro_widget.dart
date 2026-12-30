import 'package:flutter/material.dart';

class HomeIntroWidget extends StatelessWidget {
  const HomeIntroWidget({super.key});
  static const _blue = Color(0xFF3478F6);
  static const _muted = Color(0xFFB9C6D8);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(17, 20, 17, 34),
    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(padding: const EdgeInsets.all(21), decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF142B4C), Color(0xFF101722)]),
        borderRadius: BorderRadius.circular(23), border: Border.all(color: _blue.withOpacity(.42)),
        boxShadow: [BoxShadow(color: _blue.withOpacity(.10), blurRadius: 24, offset: const Offset(0,8))]),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MULTIPURPOSE TOOL', style: TextStyle(color: Color(0xFF83B5FF), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
          SizedBox(height: 13),
          Text('Một không gian, nhiều công cụ.', style: TextStyle(fontSize: 27, height: 1.12, fontWeight: FontWeight.w900)),
          SizedBox(height: 10),
          Text('Tải nội dung, quản lý tệp đa phương tiện, trò chuyện với trợ lý AI và tạo ảnh động. Các công cụ được bố trí riêng để dễ tìm và sử dụng.', style: TextStyle(color: _muted, height: 1.6, fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 22),
      const _Heading('KHÁM PHÁ CÔNG CỤ', 'Mỗi mục đảm nhiệm một chức năng riêng'),
      const SizedBox(height: 11),
      const _Feature(icon: Icons.home_rounded, title: 'Home', body: 'Trang tổng quan giới thiệu các tính năng, cách sử dụng và những định dạng được hỗ trợ.'),
      const _Feature(icon: Icons.download_rounded, title: 'TikTube', body: 'Gồm LoadTik để xử lý liên kết TikTok. LoadTube sẽ được bổ sung sau. Dán liên kết, xem trước nội dung rồi chọn thao tác tải phù hợp.'),
      const _Feature(icon: Icons.history_rounded, title: 'History', body: 'Lưu lịch sử tải xuống và các cuộc trò chuyện Mia ngay trong trình duyệt. Dữ liệu được phân loại theo loại nội dung.'),
      const _Feature(icon: Icons.auto_awesome_rounded, title: 'Mia AI', body: 'Trò chuyện bằng văn bản hoặc đính kèm ảnh/video để Mia mô tả, tóm tắt và phân tích nội dung.'),
      const _Feature(icon: Icons.motion_photos_on_rounded, title: 'Live Photo', body: 'Tạo ảnh động tương thích với định dạng của thiết bị. Khả năng xuất phụ thuộc định dạng video nguồn và chuẩn đầu ra.'),
      const SizedBox(height: 22),
      const _Heading('HƯỚNG DẪN SỬ DỤNG', 'Các bước cơ bản'),
      const SizedBox(height: 11),
      const _Step(number: '01', title: 'Mở công cụ cần dùng', body: 'Chọn Home, TikTube, History, AI hoặc Live Photo trên thanh điều hướng phía dưới.'),
      const _Step(number: '02', title: 'Tải nội dung từ TikTok', body: 'Mở TikTube, chọn LoadTik, dán liên kết TikTok và chờ tải thông tin. Với bài đăng ảnh, có thể xem danh sách ảnh và tải từng ảnh hoặc toàn bộ.'),
      const _Step(number: '03', title: 'Phân tích ảnh hoặc video', body: 'Mở AI, nhấn nút đính kèm, chọn ảnh/video từ thiết bị rồi gửi. Có thể nhập câu hỏi cụ thể hoặc để Mia tự phân tích nội dung tệp.'),
      const _Step(number: '04', title: 'Tạo ảnh động', body: 'Mở Live Photo, chọn video, đặt thời điểm ảnh bìa và chọn định dạng đầu ra đang được hỗ trợ. Tệp được xử lý ngay trên trình duyệt.'),
      const _Step(number: '05', title: 'Xem lại dữ liệu', body: 'Mở History để tìm nội dung đã tải hoặc cuộc trò chuyện trước đó. Dữ liệu lưu trên trình duyệt hiện tại, không tự đồng bộ sang thiết bị khác.'),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF121D2B), borderRadius: BorderRadius.circular(16), border: Border.all(color: _blue.withOpacity(.25))),
        child: const Text('Quyền riêng tư: lịch sử và cuộc trò chuyện được lưu cục bộ trên thiết bị. Khi xóa dữ liệu website hoặc bộ nhớ trình duyệt, dữ liệu lưu tại đây có thể bị xóa. Một số tác vụ AI cần kết nối Internet để xử lý yêu cầu.', style: TextStyle(color: _muted, fontSize: 11, height: 1.55))),
    ]))),
  );
}

class _Heading extends StatelessWidget {
  final String title, subtitle;
  const _Heading(this.title, this.subtitle);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(color: Color(0xFF83B5FF), fontSize: 10, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
    const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
  ]);
}

class _Feature extends StatelessWidget {
  final IconData icon; final String title, body;
  const _Feature({required this.icon, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFF141B27), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF3478F6).withOpacity(.22))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF83B5FF), size: 22), const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 4), Text(body, style: const TextStyle(color: Color(0xFFB9C6D8), fontSize: 11, height: 1.5)),
      ])),
    ]));
}

class _Step extends StatelessWidget {
  final String number, title, body;
  const _Step({required this.number, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFF141B27), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF3478F6).withOpacity(.18), borderRadius: BorderRadius.circular(11)),
        child: Text(number, style: const TextStyle(color: Color(0xFF83B5FF), fontWeight: FontWeight.w900, fontSize: 11))),
      const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        const SizedBox(height: 4), Text(body, style: const TextStyle(color: Color(0xFFB9C6D8), fontSize: 11, height: 1.5)),
      ])),
    ]));
}
