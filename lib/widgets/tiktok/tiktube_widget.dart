import 'package:downloader_app/widgets/home/home_widget.dart';
import 'package:flutter/material.dart';

class TikTubeWidget extends StatefulWidget {
  final ValueNotifier<String?> downloadRequest;
  const TikTubeWidget({super.key, required this.downloadRequest});
  @override
  State<TikTubeWidget> createState() => _TikTubeWidgetState();
}

class _TikTubeWidgetState extends State<TikTubeWidget> {
  int _selected = 0;
  static const _blue = Color(0xFF3478F6);

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Container(
          height: 46,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF101722),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _blue.withOpacity(.45)),
          ),
          child: LayoutBuilder(builder: (context, box) => Stack(children: [
            AnimatedAlign(
              alignment: _selected == 0 ? Alignment.centerLeft : Alignment.centerRight,
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              child: Container(
                width: (box.maxWidth - 8) / 2,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF2868E8), Color(0xFF5599FF)]),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: _blue.withOpacity(.24), blurRadius: 12)],
                ),
              ),
            ),
            Row(children: [
              Expanded(child: _choice('LoadTik', 0)),
              Expanded(child: _choice('LoadTube', 1)),
            ]),
          ])),
        ),
      ),
      Expanded(child: _selected == 0
        ? HomeWidget(downloadRequest: widget.downloadRequest)
        : Center(child: Container(
            margin: const EdgeInsets.all(22),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: const Color(0xFF141D2B), borderRadius: BorderRadius.circular(22), border: Border.all(color: _blue.withOpacity(.35))),
            child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.construction_rounded, size: 38, color: Color(0xFF83B5FF)),
              SizedBox(height: 12),
              Text('Tính năng đang triển khai', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              SizedBox(height: 5),
              Text('LoadTube sẽ sớm được bổ sung.', style: TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ))),
    ]);
  }

  Widget _choice(String label, int index) => Semantics(
    button: true, selected: _selected == index,
    child: InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: () => setState(() => _selected = index),
      child: Center(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _selected == index ? Colors.white : Colors.white70))),
    ),
  );
}
