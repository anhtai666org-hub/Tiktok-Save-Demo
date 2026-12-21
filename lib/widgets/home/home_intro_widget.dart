import 'package:flutter/material.dart';

class HomeIntroWidget extends StatelessWidget {
  const HomeIntroWidget({super.key});
  static const Color(0xFFB7B4BE) = Color(0xFFB7B4BE);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 34),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF17131B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0x66FF365D)),
              boxShadow: [BoxShadow(color: const Color(0xFFFF365D).withOpacity(.08), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              Text('MULTIPURPOSE TOOL', style: TextStyle(color: Color(0xFFFF8295), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
              SizedBox(height: 12),
              Text('Một nơi cho nhiều công cụ.', style: TextStyle(fontSize: 27, height: 1.12, fontWeight: FontWeight.w900)),
              SizedBox(height: 10),
              Text('Multipurpose Tool tập hợp công cụ tải nội dung, quản lý media, trợ lý AI và xử lý ảnh động trong cùng một giao diện. Mỗi công cụ nằm ở một mục riêng trên thanh điều hướng.', style: TextStyle(color: Color(0xFFB7B4BE), height: 1.6, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('CÁC CÔNG CỤ', 'Chọn mục phù hợp với việc bạn muốn làm'),
          const SizedBox(height: 12),
          const _Feature(icon: Icons.download_rounded, title: 'LoadTik', body: 'Dán liên kết TikTok để xem thông tin nội dung. Với bài đăng ảnh, mở danh sách ảnh để xem và tải từng ảnh hoặc toàn bộ bộ ảnh. Với video, kiểm tra bản xem trước và âm thanh trước khi tải.'),
          const _Feature(icon: Icons.history_rounded, title: 'History', body: 'Xem lại nội dung đã lưu và các cuộc trò chuyện AI. Lịch sử cần phân biệt video, ảnh tĩnh, Live Photo và Motion Photo theo định dạng thực tế.'),
          const _Feature(icon: Icons.auto_awesome_rounded, title: 'AI Assistant', body: 'Trò chuyện với Mia, gửi nội dung và tệp đính kèm được hỗ trợ. Các cuộc trò chuyện có thể được mở lại từ History.'),
          const _Feature(icon: Icons.motion_photos_on_rounded, title: 'Live Photo', body: 'Chuyển một đoạn video thành gói ảnh động cho iPhone, Android, vivo/iQOO hoặc tệp ảnh và video thông thường trên Windows. Mỗi nền tảng có cấu trúc đầu ra riêng.'),
          const SizedBox(height: 22),
          const _SectionTitle('HƯỚNG DẪN', 'Cách sử dụng và những điều cần lưu ý'),
          const SizedBox(height: 12),
          const _GuideStep(number: '01', title: 'Chọn đúng công cụ', body: 'Thanh điều hướng phía dưới gồm Home, LoadTik, History, AI và Live Photo. Home là trang giới thiệu, không còn là trang tải TikTok.'),
          const _GuideStep(number: '02', title: 'Kiểm tra nội dung trước khi tải', body: 'Một liên kết có thể chứa video hoặc cả bộ ảnh. Hãy xem trước và xác nhận loại nội dung, số lượng ảnh và âm thanh trước khi tải.'),
          const _GuideStep(number: '03', title: 'Giữ nguyên cấu trúc ảnh động', body: 'Một số định dạng cần cặp ảnh và video hoặc metadata nhúng. Không tách riêng, đổi tên hoặc chỉnh sửa các tệp được ghi chú là một bộ.'),
          const _GuideStep(number: '04', title: 'Đăng nhập và đồng bộ', body: 'Đăng nhập để sử dụng các tính năng đồng bộ cloud được hỗ trợ. Khả năng lưu tệp cục bộ còn phụ thuộc trình duyệt và thiết bị.'),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: const Color(0xFF171A22), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
            child: const Text('Lưu ý: khả năng tải xuống và hỗ trợ định dạng phụ thuộc trình duyệt, thiết bị, quyền truy cập tệp và dịch vụ nguồn. Không phải liên kết nào cũng có thể xử lý thành công.', style: TextStyle(color: const Color(0xFFB7B4BE), fontSize: 11, height: 1.55)),
          ),
        ]),
      )),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String eyebrow, title;
  const _SectionTitle(this.eyebrow, this.title);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(eyebrow, style: const TextStyle(color: Color(0xFFFF8295), fontSize: 9, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5),
    Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
  ]);
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title, body;
  const _Feature({required this.icon, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF171A22), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0x55FF365D))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFFF8295), size: 22), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
        const SizedBox(height: 5),
        Text(body, style: const TextStyle(color: Color(0xFFB7B4BE), fontSize: 11, height: 1.55)),
      ])),
    ]),
  );
}

class _GuideStep extends StatelessWidget {
  final String number, title, body;
  const _GuideStep({required this.number, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 34, height: 34, alignment: Alignment.center,
        decoration: BoxDecoration(color: const Color(0x22FF365D), shape: BoxShape.circle, border: Border.all(color: const Color(0x88FF365D))),
        child: Text(number, style: const TextStyle(color: Color(0xFFFF8295), fontSize: 10, fontWeight: FontWeight.w900))),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(color: Color(0xFFB7B4BE), fontSize: 11, height: 1.5)),
      ])),
    ]),
  );
}
