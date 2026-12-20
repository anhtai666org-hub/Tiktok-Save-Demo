import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:downloader_app/models/Tiktok.dart';

class AiChatWidget extends StatefulWidget {
  final ValueNotifier<String?> selectedSessionId;
  final ValueChanged<String> onOpenDownload;
  const AiChatWidget({super.key, required this.selectedSessionId, required this.onOpenDownload});
  @override
  State<AiChatWidget> createState() => _AiChatWidgetState();
}

class _AiChatWidgetState extends State<AiChatWidget> {
  static const _accent = Color(0xFFFF365D);
  static const _maxAttachmentBytes = 2500000;
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final Box _box;
  final List<Map<String, String>> _messages = [];
  final List<Map<String, String>> _pendingAttachments = [];
  String? _sessionId;
  String _memory = '';
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _box = Hive.box('chatHistoryBox');
    _memory = (_box.get('_memory') ?? '').toString();
    _restoreLatest();
    _restoreCloudData();
    widget.selectedSessionId.addListener(_onExternalSessionSelected);
  }

  void _onExternalSessionSelected() {
    final id = widget.selectedSessionId.value;
    if (id != null && id.isNotEmpty) _openSession(id);
  }

  Future<void> _restoreCloudData() async {
    try {
      final cloudMemory = await SupabaseService.loadMemory();
      if (cloudMemory.isNotEmpty) {
        _memory = cloudMemory;
        await _box.put('_memory', _memory);
      }
      final cloudChats = await SupabaseService.loadChats();
      for (final chat in cloudChats) {
        final id = chat['id']?.toString();
        if (id == null || id.isEmpty || _box.containsKey(id)) continue;
        final updated = DateTime.tryParse(chat['updated_at']?.toString() ?? '') ?? DateTime.now();
        await _box.put(id, {
          'title': chat['title'] ?? 'Cuộc trò chuyện mới',
          'updatedAt': updated.millisecondsSinceEpoch,
          'messages': (chat['messages'] as List? ?? []).map((message) => {
            'role': (message['role'] ?? 'user').toString(),
            'text': (message['text'] ?? '').toString(),
            'attachments': message['attachments'] is String
                ? message['attachments'].toString()
                : jsonEncode(message['attachments'] ?? []),
            if (message['action'] != null) 'action': message['action'].toString(),
            if (message['url'] != null) 'url': message['url'].toString(),
            if (message['preview'] != null) 'preview': message['preview'].toString(),
          }).toList(),
        });
      }
      if (mounted && _messages.isEmpty) {
        _messages.clear();
        _restoreLatest();
        setState(() {});
      }
    } catch (_) {}
  }

  void _restoreLatest() {
    final entries = _box.toMap().entries
        .where((e) => e.key != '_memory' && e.value is Map)
        .toList()
      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0).compareTo((a.value as Map)['updatedAt'] ?? 0));
    if (entries.isEmpty) return;
    _loadEntry(entries.first.key.toString(), entries.first.value as Map);
  }

  void _loadEntry(String id, Map entry) {
    final saved = entry['messages'] as List? ?? [];
    _sessionId = id;
    _messages
      ..clear()
      ..addAll(saved.map((m) => {
        'role': (m['role'] ?? 'user').toString(),
        'text': (m['text'] ?? '').toString(),
        'attachments': m['attachments'] is String
            ? m['attachments'].toString()
            : jsonEncode(m['attachments'] ?? []),
        if (m['action'] != null) 'action': m['action'].toString(),
        if (m['url'] != null) 'url': m['url'].toString(),
        if (m['preview'] != null) 'preview': m['preview'].toString(),
      }));
    _pendingAttachments.clear();
  }

  void _openSession(String id) {
    final entry = _box.get(id);
    if (entry is Map && mounted) {
      setState(() => _loadEntry(id, entry));
      _scrollToBottom();
    }
  }

  List<Map<String, dynamic>> _attachmentsOf(Map<String, String> message) {
    try {
      final value = jsonDecode(message['attachments'] ?? '[]');
      if (value is List) return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {}
    return [];
  }

  Future<void> _pickAttachments() async {
    if (_isSending) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.media,
        allowMultiple: true,
        withData: true,
      );
      if (result == null) return;
      var total = _pendingAttachments.fold<int>(0, (sum, item) => sum + (base64Decode(item['data']!).length));
      final additions = <Map<String, String>>[];
      for (final file in result.files) {
        final bytes = file.bytes;
        if (bytes == null) continue;
        var mime = _guessMime(file.name);
        if (mime == 'video/quicktime') mime = 'video/mov';
        if (!(mime.startsWith('image/') || mime.startsWith('video/'))) continue;
        total += bytes.length;
        if (total > _maxAttachmentBytes) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tổng dung lượng tệp đính kèm tối đa là 2,5 MB.')),
          );
          break;
        }
        additions.add({
          'name': file.name,
          'mime': mime,
          'data': base64Encode(bytes),
        });
      }
      if (mounted && additions.isNotEmpty) {
        setState(() => _pendingAttachments.addAll(additions));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể đính kèm tệp: $error')),
      );
    }
  }

  String _guessMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.webm')) return 'video/webm';
    if (lower.endsWith('.mov')) return 'video/mov';
    return 'image/jpeg';
  }

  Future<void> _saveChat() async {
    if (_sessionId == null || _messages.isEmpty) return;
    final existing = _box.get(_sessionId);
    final firstUser = _messages.firstWhere((m) => m['role'] == 'user', orElse: () => {'text': 'Cuộc trò chuyện mới'});
    final firstText = (firstUser['text'] ?? '').replaceAll('\n', ' ').trim();
    final generatedTitle = firstText.isEmpty ? 'Tệp đính kèm' : firstText;
    final oldTitle = existing is Map ? (existing['title'] ?? '').toString() : '';
    final title = oldTitle.isNotEmpty ? oldTitle : generatedTitle;
    final savedTitle = title.length > 42 ? '${title.substring(0, 42)}…' : title;
    final updatedAt = DateTime.now();
    final savedMessages = _messages.map((m) => Map<String, String>.from(m)).toList();
    await SupabaseService.touchGuestLocalExpiry();
    await _box.put(_sessionId, {
      'title': savedTitle,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'messages': savedMessages,
    });
    try {
      await SupabaseService.saveChat(id: _sessionId!, title: savedTitle, messages: savedMessages, updatedAt: updatedAt);
    } catch (_) {}
  }


  String? _extractTikTokUrl(String text) {
    final match = RegExp(r'https?://[^\\s]+', caseSensitive: false).firstMatch(text);
    if (match == null) return null;
    final raw = match.group(0)!.replaceAll(RegExp(r'[),.!?]+, '');
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || !(uri.host == 'tiktok.com' || uri.host.endsWith('.tiktok.com'))) return null;
    return uri.toString();
  }
  Future<void> _handleDownloadChoice(int index, bool accept) async {
    if (_isSending || index < 0 || index >= _messages.length) return;
    final original = _messages[index];
    if (original['action'] != 'pending') return;
    if (!accept) {
      setState(() { original['action'] = 'declined'; _messages.add({'role':'assistant','text':'Được thôi! Mình sẽ không tải nội dung này. Bạn cứ nhắn tiếp nhé.','attachments':'[]'}); });
      await _saveChat(); _scrollToBottom(); return;
    }
    final url = original['url'] ?? '';
    setState(() { original['action']='loading'; _messages.add({'role':'assistant','text':'Đang tải dữ liệu video...','attachments':'[]','action':'loading'}); _isSending=true; });
    await _saveChat(); _scrollToBottom();
    try {
      final uri=Uri.base.resolve('/api/tiktok').replace(queryParameters:{'url':url});
      final response=await http.get(uri).timeout(const Duration(seconds:30));
      final body=jsonDecode(response.body);
      if(response.statusCode!=200 || body is! Map<String,dynamic>) throw Exception(body is Map ? (body['error'] ?? body['msg'] ?? 'Không lấy được dữ liệu TikTok.') : 'Dữ liệu TikTok không hợp lệ.');
      final data=Tiktok.fromJson(body).data;
      if(data==null || ((data.play??'').isEmpty && data.images.isEmpty)) throw Exception('Không tìm thấy video hoặc ảnh công khai trong liên kết này.');
      String proxy(String source)=>Uri.base.resolve('/api/video').replace(queryParameters:{'url':source}).toString();
      final preview=<String,dynamic>{'url':url,'id':data.id??'','title':data.title??'','author':data.author?.nickname??'TikTok creator','cover':data.originCover??data.cover??(data.images.isNotEmpty?data.images.first:''),'play':(data.play??'').isNotEmpty?proxy(data.play!):'','audio':(data.musicInfo?.play??data.music??'').isNotEmpty?proxy(data.musicInfo?.play??data.music!):'','images':data.images.map(proxy).toList()};
      final loadingIndex=_messages.lastIndexWhere((m)=>m['action']=='loading');
      if(!mounted || loadingIndex<0)return;
      setState(() {
        _messages[loadingIndex]..['action']='ready'..['text']='Mình đã lấy được nội dung rồi. Xem trước bên dưới nhé!'..['preview']=jsonEncode(preview);
        original['action']='accepted';
      });
      await _saveChat(); _scrollToBottom();
    } catch(error) {
      if(!mounted)return;
      final loadingIndex=_messages.lastIndexWhere((m)=>m['action']=='loading');
      setState(() { if(loadingIndex>=0) _messages[loadingIndex]..['action']='failed'..['text']='Mình chưa lấy được nội dung từ link này: ${error.toString().replaceFirst('Exception: ', '')}'; });
      await _saveChat();
    } finally { if(mounted)setState(()=>_isSending=false); }
  }
  Widget _downloadPrompt(Map<String,String> message,int index) {
    final action=message['action']??'';
    if(action=='pending') return Padding(padding:const EdgeInsets.only(top:10),child:Row(children:[
      Expanded(child:OutlinedButton(onPressed:_isSending?null:()=>_handleDownloadChoice(index,false),child:const Text('Không'))),
      const SizedBox(width:9),
      Expanded(child:FilledButton(onPressed:_isSending?null:()=>_handleDownloadChoice(index,true),style:FilledButton.styleFrom(backgroundColor:_accent),child:const Text('Có'))),
    ]));
    if(action=='loading') return const Padding(padding:EdgeInsets.only(top:10),child:LinearProgressIndicator(color:_accent,minHeight:3));
    if(action=='ready') {
      Map<String,dynamic> preview={}; try{preview=Map<String,dynamic>.from(jsonDecode(message['preview']??'{}'));}catch(_){}
      final images=(preview['images'] as List? ?? []).map((e)=>e.toString()).toList();
      final play=(preview['play']??'').toString(); final isPhoto=images.isNotEmpty;
      return Padding(padding:const EdgeInsets.only(top:10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(isPhoto) ClipRRect(borderRadius:BorderRadius.circular(13),child:SizedBox(height:260,child:PageView.builder(itemCount:images.length,itemBuilder:(_,i)=>Image.network(images[i],fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined))))))
        else if(play.isNotEmpty) _TikTokInlinePreview(videoUrl:play,cover:(preview['cover']??'').toString()),
        const SizedBox(height:9),Text((preview['author']??'TikTok creator').toString(),style:const TextStyle(fontWeight:FontWeight.w800)),
        if((preview['title']??'').toString().isNotEmpty) Padding(padding:const EdgeInsets.only(top:4),child:Text(preview['title'].toString(),style:const TextStyle(color:Colors.white70,fontSize:12))),
        const SizedBox(height:10),SizedBox(height:45,child:FilledButton.icon(onPressed:()=>widget.onOpenDownload((preview['url']??'').toString()),icon:const Icon(Icons.download_rounded),label:Text(isPhoto?'MỞ TRANG TẢI ẢNH':'CHUYỂN SANG TRANG TẢI VIDEO'),style:FilledButton.styleFrom(backgroundColor:_accent))),
      ]));
    }
    return const SizedBox.shrink();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if ((text.isEmpty && _pendingAttachments.isEmpty) || _isSending) return;
    _sessionId ??= const Uuid().v4();
    final tiktokUrl = _pendingAttachments.isEmpty ? _extractTikTokUrl(text) : null;
    final attachments = _pendingAttachments.map((item) => Map<String, String>.from(item)).toList();
    setState(() {
      _messages.add({
        'role': 'user',
        'text': text,
        'attachments': jsonEncode(attachments),
      });
      _pendingAttachments.clear();
      _isSending = true;
      _controller.clear();
    });
    await _saveChat();
    _scrollToBottom();
    if (tiktokUrl != null) {
      setState(() {
        _messages.add({'role':'assistant','text':'Mình đã nhận được link TikTok. Bạn có muốn tải nội dung này không?','attachments':'[]','action':'pending','url':tiktokUrl});
        _isSending=false;
      });
      await _saveChat(); _scrollToBottom(); return;
    }
    try {
      final recent = List<Map<String, String>>.from(_messages.length > 12 ? _messages.sublist(_messages.length - 12) : _messages);
      while (recent.isNotEmpty && recent.first['role'] != 'user') { recent.removeAt(0); }
      final response = await http.post(
        Uri.base.resolve('/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': recent.map((message) {
            final attachments = _attachmentsOf(message);
            return {
              'role': message['role'],
              'text': (message['text'] ?? '').isEmpty && attachments.isNotEmpty
                  ? '[Đã gửi tệp đính kèm ở tin nhắn trước]'
                  : message['text'] ?? '',
              'attachments': message == recent.last ? attachments : [],
            };
          }).toList(),
          'memory': _memory,
          'accountName': (SupabaseService.currentUser?.userMetadata?['name'] ??
              SupabaseService.currentUser?.email?.split('@').first ?? 'bạn').toString(),
          'messageCount': _messages.where((m) => m['role'] == 'user').length,
        }),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'Không thể kết nối AI.');
      final answer = (data['reply'] ?? '').toString().trim();
      if (answer.isEmpty) throw Exception('AI chưa trả về nội dung.');
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'text': answer, 'attachments': '[]'});
        if (data['memory'] is String && (data['memory'] as String).isNotEmpty) _memory = data['memory'] as String;
      });
      if (_memory.isNotEmpty) {
        await _box.put('_memory', _memory);
        try { await SupabaseService.saveMemory(_memory); } catch (_) {}
      }
      await _saveChat();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
        backgroundColor: const Color(0xFF9D3434),
      ));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _newChat() {
    if (_isSending) return;
    setState(() {
      _messages.clear();
      _pendingAttachments.clear();
      _sessionId = null;
    });
  }

  void _showChats() {
    final sessions = _box.toMap().entries.where((e) => e.key != '_memory' && e.value is Map).toList()
      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0).compareTo((a.value as Map)['updatedAt'] ?? 0));
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF171A22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .65,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(padding: EdgeInsets.fromLTRB(3, 4, 3, 14),
                child: Text('Các cuộc trò chuyện', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
              for (final entry in sessions)
                Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF20232D),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _accent.withOpacity(.25)),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.forum_rounded, color: Color(0xFFFF8295)),
                    title: Text((entry.value as Map)['title']?.toString() ?? 'Chat AI', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text((((entry.value as Map)['messages'] as List?)?.lastOrNull?['text'] ?? '').toString(),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      setState(() => _loadEntry(entry.key.toString(), entry.value as Map));
                      Navigator.pop(sheetContext);
                      _scrollToBottom();
                    },
                  ),
                ),
              if (sessions.isEmpty)
                const Padding(padding: EdgeInsets.all(24), child: Text('Chưa có lịch sử chat.', textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _openAttachment(Map<String, dynamic> attachment) async {
    final mime = (attachment['mime'] ?? '').toString();
    final name = (attachment['name'] ?? 'Tệp đính kèm').toString();
    final bytes = base64Decode((attachment['data'] ?? '').toString());
    if (mime.startsWith('image/')) {
      await showDialog<void>(context: context, builder: (context) => Dialog(
        backgroundColor: const Color(0xFF151821),
        insetPadding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(alignment: Alignment.centerRight, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))),
          ConstrainedBox(constraints: const BoxConstraints(maxHeight: 560), child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))),
          Padding(padding: const EdgeInsets.all(12), child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ));
    } else if (mime.startsWith('video/')) {
      await showDialog<void>(context: context, builder: (_) => _VideoAttachmentDialog(bytes: bytes, mime: mime, name: name));
    }
  }

  Widget _mediaStrip(List<Map<String, dynamic>> attachments) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: attachments.map((item) {
          final mime = (item['mime'] ?? '').toString();
          final bytes = base64Decode((item['data'] ?? '').toString());
          return GestureDetector(
            onTap: () => _openAttachment(item),
            child: Container(
              width: 112,
              height: 94,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF0D1017),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _accent.withOpacity(.38)),
              ),
              child: mime.startsWith('image/')
                  ? Image.memory(bytes, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image))
                  : Stack(fit: StackFit.expand, children: [
                      Container(color: const Color(0xFF242936), child: const Icon(Icons.movie_rounded, size: 35, color: Colors.white70)),
                      const Align(alignment: Alignment.center, child: Icon(Icons.play_circle_fill_rounded, size: 34, color: Color(0xFFFF8295))),
                    ]),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  void dispose() {
    widget.selectedSessionId.removeListener(_onExternalSessionSelected);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 15, 12, 12),
        child: Row(children: [
          Container(width: 40, height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF365D), Color(0xFFFF8295)]),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [BoxShadow(color: _accent.withOpacity(.18), blurRadius: 14)],
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 21)),
          const SizedBox(width: 11),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Assistant', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            SizedBox(height: 2),
            Text('Mia 5.6 Beta - Lite • Có trí nhớ', style: TextStyle(fontSize: 10, color: Colors.white54)),
          ])),
          IconButton(tooltip: 'Lịch sử chat', onPressed: _showChats, icon: const Icon(Icons.history_rounded, color: Color(0xFFFF8295))),
          IconButton(tooltip: 'Chat mới', onPressed: _newChat, icon: const Icon(Icons.add_comment_outlined, color: Colors.white70)),
        ]),
      ),
      const Divider(height: 1, color: Color(0xFF292E3A)),
      Expanded(
        child: _messages.isEmpty
            ? const Center(child: Padding(padding: EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF8295), size: 34),
                  SizedBox(height: 12),
                  Text('Bạn muốn hỏi điều gì?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Mia có thể đọc ảnh và video bạn đính kèm.', style: TextStyle(fontSize: 11, color: Colors.white54)),
                ])))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(15, 16, 15, 18),
                itemCount: _messages.length + (_isSending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const Align(alignment: Alignment.centerLeft, child: Padding(
                      padding: EdgeInsets.all(9), child: SizedBox(width: 19, height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _accent))));
                  }
                  final message = _messages[index];
                  final user = message['role'] == 'user';
                  final attachments = _attachmentsOf(message);
                  return Align(
                    alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: user ? const Color(0xFF3A1D28) : const Color(0xFF191D27),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: user ? _accent.withOpacity(.43) : const Color(0xFF343A47)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if ((message['text'] ?? '').isNotEmpty)
                          SelectableText(message['text'] ?? '', style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.white)),
                        _mediaStrip(attachments),
                        _downloadPrompt(message, index),
                      ]),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_pendingAttachments.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFF191D27),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withOpacity(.38)),
                ),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < _pendingAttachments.length; i++)
                    Stack(children: [
                      Container(
                        width: 66, height: 58,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), color: const Color(0xFF282D38)),
                        child: _pendingAttachments[i]['mime']!.startsWith('image/')
                            ? Image.memory(base64Decode(_pendingAttachments[i]['data']!), fit: BoxFit.cover)
                            : const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF8295), size: 30),
                      ),
                      Positioned(right: 0, top: 0, child: GestureDetector(
                        onTap: () => setState(() => _pendingAttachments.removeAt(i)),
                        child: Container(decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                          padding: const EdgeInsets.all(2), child: const Icon(Icons.close, size: 13)),
                      )),
                    ]),
                ]),
              ),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(width: 45, height: 48, child: OutlinedButton(
                onPressed: _isSending ? null : _pickAttachments,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  side: BorderSide(color: _accent.withOpacity(.55)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Icon(Icons.attach_file_rounded, color: Color(0xFFFF8295), size: 21),
              )),
              const SizedBox(width: 8),
              Expanded(child: TextField(
                controller: _controller, minLines: 1, maxLines: 5,
                textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(),
                decoration: const InputDecoration(
                  hintText: 'Nhập tin nhắn...',
                  contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                ),
              )),
              const SizedBox(width: 8),
              SizedBox(width: 48, height: 48, child: FilledButton(
                onPressed: _isSending ? null : _sendMessage,
                style: FilledButton.styleFrom(
                  backgroundColor: _accent, foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 20),
              )),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

class _TikTokInlinePreview extends StatefulWidget {
  final String videoUrl; final String cover;
  const _TikTokInlinePreview({required this.videoUrl,required this.cover});
  @override State<_TikTokInlinePreview> createState()=>_TikTokInlinePreviewState();
}
class _TikTokInlinePreviewState extends State<_TikTokInlinePreview>{
  late final VideoPlayerController _controller; bool _ready=false;
  @override void initState(){super.initState();_controller=VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));_controller.initialize().then((_){if(mounted)setState(()=>_ready=true);}).catchError((_){});}
  @override void dispose(){_controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>ClipRRect(borderRadius:BorderRadius.circular(13),child:AspectRatio(aspectRatio:_ready&&_controller.value.aspectRatio>0?_controller.value.aspectRatio:9/16,child:Stack(fit:StackFit.expand,children:[
    if(_ready) VideoPlayer(_controller) else if(widget.cover.isNotEmpty) Image.network(widget.cover,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(color:const Color(0xFF252936))) else Container(color:const Color(0xFF252936)),
    if(!_ready) const Center(child:CircularProgressIndicator(color:Color(0xFFFF365D))) else Center(child:IconButton.filledTonal(onPressed:()=>setState(()=>_controller.value.isPlaying?_controller.pause():_controller.play()),icon:Icon(_controller.value.isPlaying?Icons.pause:Icons.play_arrow,size:32))),
  ])));
}
class _VideoAttachmentDialog extends StatefulWidget {
  final List<int> bytes;
  final String mime;
  final String name;
  const _VideoAttachmentDialog({required this.bytes, required this.mime, required this.name});
  @override
  State<_VideoAttachmentDialog> createState() => _VideoAttachmentDialogState();
}

class _VideoAttachmentDialogState extends State<_VideoAttachmentDialog> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.dataFromBytes(widget.bytes, mimeType: widget.mime));
    _controller.initialize().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF171A22),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          if (_ready) AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller))
          else const SizedBox(height: 190, child: Center(child: CircularProgressIndicator(color: Color(0xFFFF365D)))),
          if (_ready) IconButton(
            onPressed: () => setState(() => _controller.value.isPlaying ? _controller.pause() : _controller.play()),
            icon: Icon(_controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle, size: 34, color: const Color(0xFFFF8295)),
          ),
        ]),
      ),
    );
  }
}
), '');
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || !(uri.host == 'tiktok.com' || uri.host.endsWith('.tiktok.com'))) return null;
    return uri.toString();
  }
  Future<void> _handleDownloadChoice(int index, bool accept) async {
    if (_isSending || index < 0 || index >= _messages.length) return;
    final original = _messages[index];
    if (original['action'] != 'pending') return;
    if (!accept) {
      setState(() { original['action'] = 'declined'; _messages.add({'role':'assistant','text':'Được thôi! Mình sẽ không tải nội dung này. Bạn cứ nhắn tiếp nhé.','attachments':'[]'}); });
      await _saveChat(); _scrollToBottom(); return;
    }
    final url = original['url'] ?? '';
    setState(() { original['action']='loading'; _messages.add({'role':'assistant','text':'Đang tải dữ liệu video...','attachments':'[]','action':'loading'}); _isSending=true; });
    await _saveChat(); _scrollToBottom();
    try {
      final uri=Uri.base.resolve('/api/tiktok').replace(queryParameters:{'url':url});
      final response=await http.get(uri).timeout(const Duration(seconds:30));
      final body=jsonDecode(response.body);
      if(response.statusCode!=200 || body is! Map<String,dynamic>) throw Exception(body is Map ? (body['error'] ?? body['msg'] ?? 'Không lấy được dữ liệu TikTok.') : 'Dữ liệu TikTok không hợp lệ.');
      final data=Tiktok.fromJson(body).data;
      if(data==null || ((data.play??'').isEmpty && data.images.isEmpty)) throw Exception('Không tìm thấy video hoặc ảnh công khai trong liên kết này.');
      String proxy(String source)=>Uri.base.resolve('/api/video').replace(queryParameters:{'url':source}).toString();
      final preview=<String,dynamic>{'url':url,'id':data.id??'','title':data.title??'','author':data.author?.nickname??'TikTok creator','cover':data.originCover??data.cover??(data.images.isNotEmpty?data.images.first:''),'play':(data.play??'').isNotEmpty?proxy(data.play!):'','audio':(data.musicInfo?.play??data.music??'').isNotEmpty?proxy(data.musicInfo?.play??data.music!):'','images':data.images.map(proxy).toList()};
      final loadingIndex=_messages.lastIndexWhere((m)=>m['action']=='loading');
      if(!mounted || loadingIndex<0)return;
      setState(() {
        _messages[loadingIndex]..['action']='ready'..['text']='Mình đã lấy được nội dung rồi. Xem trước bên dưới nhé!'..['preview']=jsonEncode(preview);
        original['action']='accepted';
      });
      await _saveChat(); _scrollToBottom();
    } catch(error) {
      if(!mounted)return;
      final loadingIndex=_messages.lastIndexWhere((m)=>m['action']=='loading');
      setState(() { if(loadingIndex>=0) _messages[loadingIndex]..['action']='failed'..['text']='Mình chưa lấy được nội dung từ link này: ${error.toString().replaceFirst('Exception: ', '')}'; });
      await _saveChat();
    } finally { if(mounted)setState(()=>_isSending=false); }
  }
  Widget _downloadPrompt(Map<String,String> message,int index) {
    final action=message['action']??'';
    if(action=='pending') return Padding(padding:const EdgeInsets.only(top:10),child:Row(children:[
      Expanded(child:OutlinedButton(onPressed:_isSending?null:()=>_handleDownloadChoice(index,false),child:const Text('Không'))),
      const SizedBox(width:9),
      Expanded(child:FilledButton(onPressed:_isSending?null:()=>_handleDownloadChoice(index,true),style:FilledButton.styleFrom(backgroundColor:_accent),child:const Text('Có'))),
    ]));
    if(action=='loading') return const Padding(padding:EdgeInsets.only(top:10),child:LinearProgressIndicator(color:_accent,minHeight:3));
    if(action=='ready') {
      Map<String,dynamic> preview={}; try{preview=Map<String,dynamic>.from(jsonDecode(message['preview']??'{}'));}catch(_){}
      final images=(preview['images'] as List? ?? []).map((e)=>e.toString()).toList();
      final play=(preview['play']??'').toString(); final isPhoto=images.isNotEmpty;
      return Padding(padding:const EdgeInsets.only(top:10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(isPhoto) ClipRRect(borderRadius:BorderRadius.circular(13),child:SizedBox(height:260,child:PageView.builder(itemCount:images.length,itemBuilder:(_,i)=>Image.network(images[i],fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined))))))
        else if(play.isNotEmpty) _TikTokInlinePreview(videoUrl:play,cover:(preview['cover']??'').toString()),
        const SizedBox(height:9),Text((preview['author']??'TikTok creator').toString(),style:const TextStyle(fontWeight:FontWeight.w800)),
        if((preview['title']??'').toString().isNotEmpty) Padding(padding:const EdgeInsets.only(top:4),child:Text(preview['title'].toString(),style:const TextStyle(color:Colors.white70,fontSize:12))),
        const SizedBox(height:10),SizedBox(height:45,child:FilledButton.icon(onPressed:()=>widget.onOpenDownload((preview['url']??'').toString()),icon:const Icon(Icons.download_rounded),label:Text(isPhoto?'MỞ TRANG TẢI ẢNH':'CHUYỂN SANG TRANG TẢI VIDEO'),style:FilledButton.styleFrom(backgroundColor:_accent))),
      ]));
    }
    return const SizedBox.shrink();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if ((text.isEmpty && _pendingAttachments.isEmpty) || _isSending) return;
    _sessionId ??= const Uuid().v4();
    final tiktokUrl = _pendingAttachments.isEmpty ? _extractTikTokUrl(text) : null;
    final attachments = _pendingAttachments.map((item) => Map<String, String>.from(item)).toList();
    setState(() {
      _messages.add({
        'role': 'user',
        'text': text,
        'attachments': jsonEncode(attachments),
      });
      _pendingAttachments.clear();
      _isSending = true;
      _controller.clear();
    });
    await _saveChat();
    _scrollToBottom();
    if (tiktokUrl != null) {
      setState(() {
        _messages.add({'role':'assistant','text':'Mình đã nhận được link TikTok. Bạn có muốn tải nội dung này không?','attachments':'[]','action':'pending','url':tiktokUrl});
        _isSending=false;
      });
      await _saveChat(); _scrollToBottom(); return;
    }
    try {
      final recent = List<Map<String, String>>.from(_messages.length > 12 ? _messages.sublist(_messages.length - 12) : _messages);
      while (recent.isNotEmpty && recent.first['role'] != 'user') { recent.removeAt(0); }
      final response = await http.post(
        Uri.base.resolve('/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': recent.map((message) {
            final attachments = _attachmentsOf(message);
            return {
              'role': message['role'],
              'text': (message['text'] ?? '').isEmpty && attachments.isNotEmpty
                  ? '[Đã gửi tệp đính kèm ở tin nhắn trước]'
                  : message['text'] ?? '',
              'attachments': message == recent.last ? attachments : [],
            };
          }).toList(),
          'memory': _memory,
          'accountName': (SupabaseService.currentUser?.userMetadata?['name'] ??
              SupabaseService.currentUser?.email?.split('@').first ?? 'bạn').toString(),
          'messageCount': _messages.where((m) => m['role'] == 'user').length,
        }),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'Không thể kết nối AI.');
      final answer = (data['reply'] ?? '').toString().trim();
      if (answer.isEmpty) throw Exception('AI chưa trả về nội dung.');
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'text': answer, 'attachments': '[]'});
        if (data['memory'] is String && (data['memory'] as String).isNotEmpty) _memory = data['memory'] as String;
      });
      if (_memory.isNotEmpty) {
        await _box.put('_memory', _memory);
        try { await SupabaseService.saveMemory(_memory); } catch (_) {}
      }
      await _saveChat();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
        backgroundColor: const Color(0xFF9D3434),
      ));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _newChat() {
    if (_isSending) return;
    setState(() {
      _messages.clear();
      _pendingAttachments.clear();
      _sessionId = null;
    });
  }

  void _showChats() {
    final sessions = _box.toMap().entries.where((e) => e.key != '_memory' && e.value is Map).toList()
      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0).compareTo((a.value as Map)['updatedAt'] ?? 0));
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF171A22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .65,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(padding: EdgeInsets.fromLTRB(3, 4, 3, 14),
                child: Text('Các cuộc trò chuyện', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
              for (final entry in sessions)
                Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF20232D),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _accent.withOpacity(.25)),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.forum_rounded, color: Color(0xFFFF8295)),
                    title: Text((entry.value as Map)['title']?.toString() ?? 'Chat AI', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text((((entry.value as Map)['messages'] as List?)?.lastOrNull?['text'] ?? '').toString(),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      setState(() => _loadEntry(entry.key.toString(), entry.value as Map));
                      Navigator.pop(sheetContext);
                      _scrollToBottom();
                    },
                  ),
                ),
              if (sessions.isEmpty)
                const Padding(padding: EdgeInsets.all(24), child: Text('Chưa có lịch sử chat.', textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _openAttachment(Map<String, dynamic> attachment) async {
    final mime = (attachment['mime'] ?? '').toString();
    final name = (attachment['name'] ?? 'Tệp đính kèm').toString();
    final bytes = base64Decode((attachment['data'] ?? '').toString());
    if (mime.startsWith('image/')) {
      await showDialog<void>(context: context, builder: (context) => Dialog(
        backgroundColor: const Color(0xFF151821),
        insetPadding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(alignment: Alignment.centerRight, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))),
          ConstrainedBox(constraints: const BoxConstraints(maxHeight: 560), child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))),
          Padding(padding: const EdgeInsets.all(12), child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ));
    } else if (mime.startsWith('video/')) {
      await showDialog<void>(context: context, builder: (_) => _VideoAttachmentDialog(bytes: bytes, mime: mime, name: name));
    }
  }

  Widget _mediaStrip(List<Map<String, dynamic>> attachments) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: attachments.map((item) {
          final mime = (item['mime'] ?? '').toString();
          final bytes = base64Decode((item['data'] ?? '').toString());
          return GestureDetector(
            onTap: () => _openAttachment(item),
            child: Container(
              width: 112,
              height: 94,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFF0D1017),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _accent.withOpacity(.38)),
              ),
              child: mime.startsWith('image/')
                  ? Image.memory(bytes, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image))
                  : Stack(fit: StackFit.expand, children: [
                      Container(color: const Color(0xFF242936), child: const Icon(Icons.movie_rounded, size: 35, color: Colors.white70)),
                      const Align(alignment: Alignment.center, child: Icon(Icons.play_circle_fill_rounded, size: 34, color: Color(0xFFFF8295))),
                    ]),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  void dispose() {
    widget.selectedSessionId.removeListener(_onExternalSessionSelected);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 15, 12, 12),
        child: Row(children: [
          Container(width: 40, height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF365D), Color(0xFFFF8295)]),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [BoxShadow(color: _accent.withOpacity(.18), blurRadius: 14)],
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 21)),
          const SizedBox(width: 11),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI Assistant', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            SizedBox(height: 2),
            Text('Mia 5.6 Beta - Lite • Có trí nhớ', style: TextStyle(fontSize: 10, color: Colors.white54)),
          ])),
          IconButton(tooltip: 'Lịch sử chat', onPressed: _showChats, icon: const Icon(Icons.history_rounded, color: Color(0xFFFF8295))),
          IconButton(tooltip: 'Chat mới', onPressed: _newChat, icon: const Icon(Icons.add_comment_outlined, color: Colors.white70)),
        ]),
      ),
      const Divider(height: 1, color: Color(0xFF292E3A)),
      Expanded(
        child: _messages.isEmpty
            ? const Center(child: Padding(padding: EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFFFF8295), size: 34),
                  SizedBox(height: 12),
                  Text('Bạn muốn hỏi điều gì?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Mia có thể đọc ảnh và video bạn đính kèm.', style: TextStyle(fontSize: 11, color: Colors.white54)),
                ])))
            : ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(15, 16, 15, 18),
                itemCount: _messages.length + (_isSending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const Align(alignment: Alignment.centerLeft, child: Padding(
                      padding: EdgeInsets.all(9), child: SizedBox(width: 19, height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _accent))));
                  }
                  final message = _messages[index];
                  final user = message['role'] == 'user';
                  final attachments = _attachmentsOf(message);
                  return Align(
                    alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: user ? const Color(0xFF3A1D28) : const Color(0xFF191D27),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: user ? _accent.withOpacity(.43) : const Color(0xFF343A47)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if ((message['text'] ?? '').isNotEmpty)
                          SelectableText(message['text'] ?? '', style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.white)),
                        _mediaStrip(attachments),
                        _downloadPrompt(message, index),
                      ]),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_pendingAttachments.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFF191D27),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withOpacity(.38)),
                ),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < _pendingAttachments.length; i++)
                    Stack(children: [
                      Container(
                        width: 66, height: 58,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), color: const Color(0xFF282D38)),
                        child: _pendingAttachments[i]['mime']!.startsWith('image/')
                            ? Image.memory(base64Decode(_pendingAttachments[i]['data']!), fit: BoxFit.cover)
                            : const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF8295), size: 30),
                      ),
                      Positioned(right: 0, top: 0, child: GestureDetector(
                        onTap: () => setState(() => _pendingAttachments.removeAt(i)),
                        child: Container(decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                          padding: const EdgeInsets.all(2), child: const Icon(Icons.close, size: 13)),
                      )),
                    ]),
                ]),
              ),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              SizedBox(width: 45, height: 48, child: OutlinedButton(
                onPressed: _isSending ? null : _pickAttachments,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  side: BorderSide(color: _accent.withOpacity(.55)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Icon(Icons.attach_file_rounded, color: Color(0xFFFF8295), size: 21),
              )),
              const SizedBox(width: 8),
              Expanded(child: TextField(
                controller: _controller, minLines: 1, maxLines: 5,
                textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(),
                decoration: const InputDecoration(
                  hintText: 'Nhập tin nhắn...',
                  contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                ),
              )),
              const SizedBox(width: 8),
              SizedBox(width: 48, height: 48, child: FilledButton(
                onPressed: _isSending ? null : _sendMessage,
                style: FilledButton.styleFrom(
                  backgroundColor: _accent, foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 20),
              )),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

class _TikTokInlinePreview extends StatefulWidget {
  final String videoUrl; final String cover;
  const _TikTokInlinePreview({required this.videoUrl,required this.cover});
  @override State<_TikTokInlinePreview> createState()=>_TikTokInlinePreviewState();
}
class _TikTokInlinePreviewState extends State<_TikTokInlinePreview>{
  late final VideoPlayerController _controller; bool _ready=false;
  @override void initState(){super.initState();_controller=VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));_controller.initialize().then((_){if(mounted)setState(()=>_ready=true);}).catchError((_){});}
  @override void dispose(){_controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>ClipRRect(borderRadius:BorderRadius.circular(13),child:AspectRatio(aspectRatio:_ready&&_controller.value.aspectRatio>0?_controller.value.aspectRatio:9/16,child:Stack(fit:StackFit.expand,children:[
    if(_ready) VideoPlayer(_controller) else if(widget.cover.isNotEmpty) Image.network(widget.cover,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(color:const Color(0xFF252936))) else Container(color:const Color(0xFF252936)),
    if(!_ready) const Center(child:CircularProgressIndicator(color:_accent)) else Center(child:IconButton.filledTonal(onPressed:()=>setState(()=>_controller.value.isPlaying?_controller.pause():_controller.play()),icon:Icon(_controller.value.isPlaying?Icons.pause:Icons.play_arrow,size:32))),
  ])));
}
class _VideoAttachmentDialog extends StatefulWidget {
  final List<int> bytes;
  final String mime;
  final String name;
  const _VideoAttachmentDialog({required this.bytes, required this.mime, required this.name});
  @override
  State<_VideoAttachmentDialog> createState() => _VideoAttachmentDialogState();
}

class _VideoAttachmentDialogState extends State<_VideoAttachmentDialog> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.dataFromBytes(widget.bytes, mimeType: widget.mime));
    _controller.initialize().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF171A22),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          if (_ready) AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller))
          else const SizedBox(height: 190, child: Center(child: CircularProgressIndicator(color: Color(0xFFFF365D)))),
          if (_ready) IconButton(
            onPressed: () => setState(() => _controller.value.isPlaying ? _controller.pause() : _controller.play()),
            icon: Icon(_controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle, size: 34, color: const Color(0xFFFF8295)),
          ),
        ]),
      ),
    );
  }
}
