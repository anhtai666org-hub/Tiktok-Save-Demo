import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class GeneralSettings extends StatefulWidget {
  const GeneralSettings({super.key});
  @override
  State<GeneralSettings> createState() => _GeneralSettingsState();
}

class _GeneralSettingsState extends State<GeneralSettings> {
  late final Box _box;
  bool _animations = true;
  bool _compact = false;
  @override
  void initState() { super.initState(); _box = Hive.box('appMetaBox'); _animations = _box.get('animations', defaultValue: true); _compact = _box.get('compactUi', defaultValue: false); }
  Future<void> _save(String key, bool value) async { await _box.put(key, value); setState(() { if (key == 'animations') _animations = value; if (key == 'compactUi') _compact = value; }); }
  @override
  Widget build(BuildContext context) => Card(margin: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.fromLTRB(16,16,16,8), child: Text('Giao diện', style: TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
    SwitchListTile(title: const Text('Hiệu ứng chuyển động'), subtitle: const Text('Bật hoặc tắt hiệu ứng trượt và đàn hồi.'), value: _animations, onChanged: (v) => _save('animations',v)),
    SwitchListTile(title: const Text('Giao diện gọn'), subtitle: const Text('Giảm khoảng cách và chiều cao một số thành phần.'), value: _compact, onChanged: (v) => _save('compactUi',v)),
    const Divider(height:1),
    const ListTile(leading: Icon(Icons.storage_outlined), title: Text('Lưu trữ cục bộ'), subtitle: Text('Lịch sử và trò chuyện được lưu trong trình duyệt này.')),
    const ListTile(leading: Icon(Icons.palette_outlined), title: Text('Màu chủ đạo'), subtitle: Text('Xanh dương')),
  ]));
}
