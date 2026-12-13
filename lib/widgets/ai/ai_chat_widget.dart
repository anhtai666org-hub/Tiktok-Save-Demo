import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:downloader_app/services/app_data_service.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AiChatWidget extends StatefulWidget {
  const AiChatWidget({super.key});
  @override
  State<AiChatWidget> createState() => _AiChatWidgetState();
}

class _AiChatWidgetState extends State<AiChatWidget> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final Box _box;
  final List<Map<String, String>> _messages = [];
  String? _sessionId;
  String? _remoteSessionId;
  String _memory = '';
  bool _isSending = false;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _box = Hive.box('chatHistoryBox');
    final savedMemory = _box.get('_memory');
    _memory = savedMemory is Map ? (savedMemory['summary'] ?? '').toString() : (savedMemory ?? '').toString();
    _restoreLatest();
    _loadAccountData();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn) {
        _loadAccountData();
      } else if (state.event == AuthChangeEvent.signedOut && mounted) {
        final guestMemory = _box.get('_memory');
        setState(() {
          _memory = guestMemory is Map ? (guestMemory['summary'] ?? '').toString() : '';
          _remoteSessionId = null;
        });
      }
    });
  }

  void _restoreLatest() {
    final entries = _box.toMap().entries
        .where((e) => e.key != '_memory' && e.value is Map)
        .toList()
      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0)
          .compareTo((a.value as Map)['updatedAt'] ?? 0));
    if (entries.isEmpty) return;
    final entry = entries.first;
    _sessionId = entry.key.toString();
    _remoteSessionId = (entry.value as Map)['remoteId']?.toString();
    final saved = (entry.value as Map)['messages'] as List? ?? [];
    _messages.addAll(saved.map((m) => {
      'role': (m['role'] ?? 'user').toString(),
      'text': (m['text'] ?? '').toString(),
    }));
  }

  Future<void> _saveChat() async {
    if (_sessionId == null || _messages.isEmpty) return;
    final firstUser = _messages.firstWhere(
      (m) => m['role'] == 'user',
      orElse: () => {'text': 'Cuộc trò chuyện mới'},
    );
    final title = (firstUser['text'] ?? 'Cuộc trò chuyện mới').replaceAll('\n', ' ');
    await _box.put(_sessionId, {
      'title': title.length > 42 ? '${title.substring(0, 42)}…' : title,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'remoteId': _remoteSessionId,
      'messages': _messages.map((m) => Map<String, String>.from(m)).toList(),
    });
    if (AppDataService.signedIn) {
      try {
        _remoteSessionId = await AppDataService.saveChat(
          remoteId: _remoteSessionId,
          title: title.length > 42 ? title.substring(0, 42) : title,
          messages: _messages,
        );
        await _box.put(_sessionId, {
          'title': title.length > 42 ? '${title.substring(0, 42)}…' : title,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
          'remoteId': _remoteSessionId,
          'messages': _messages.map((m) => Map<String, String>.from(m)).toList(),
        });
      } catch (_) {}
    }
  }

  Future<void> _loadAccountData() async {
    if (!AppDataService.signedIn) return;
    if (mounted) setState(() => _memory = '');
    try {
      final cloudMemory = await AppDataService.loadMemory();
      if (!mounted) return;
      if (cloudMemory.isNotEmpty) setState(() => _memory = cloudMemory);
      final sessions = await AppDataService.loadChats();
      if (!mounted || sessions.isEmpty || _messages.isNotEmpty) return;
      final session = sessions.first;
      final saved = (session['messages'] as List?) ?? [];
      setState(() {
        _remoteSessionId = session['id']?.toString();
        _sessionId = 'cloud-$_remoteSessionId';
        _messages.addAll(saved.map((m) => {
          'role': (m['role'] ?? 'user').toString(),
          'text': (m['text'] ?? '').toString(),
        }));
      });
      _scrollToBottom();
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;
    _sessionId ??= DateTime.now().microsecondsSinceEpoch.toString();
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isSending = true;
      _controller.clear();
    });
    await _saveChat();
    _scrollToBottom();
    try {
      final recent = _messages.length > 12
          ? _messages.sublist(_messages.length - 12)
          : _messages;
      final response = await http.post(
        Uri.base.resolve('/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': recent,
          'memory': _memory,
          'messageCount': _messages.where((m) => m['role'] == 'user').length,
        }),
      ).timeout(const Duration(seconds: 60));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw Exception(data['error'] ?? 'Không thể kết nối AI.');
      }
      final answer = (data['reply'] ?? '').toString().trim();
      if (answer.isEmpty) throw Exception('AI chưa trả về nội dung.');
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'text': answer});
        if (data['memory'] is String && (data['memory'] as String).isNotEmpty) {
          _memory = data['memory'] as String;
        }
      });
      if (_memory.isNotEmpty) {
        if (AppDataService.signedIn) {
          await AppDataService.saveMemory(_memory);
        } else {
          await _box.put('_memory', {
            'summary': _memory,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          });
        }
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
      _sessionId = null;
      _remoteSessionId = null;
    });
  }

  Future<void> _showChats() async {
    final cloudSessions = AppDataService.signedIn ? await AppDataService.loadChats() : <Map<String, dynamic>>[];
    final sessions = _box.toMap().entries
        .where((e) => e.key != '_memory' && e.value is Map)
        .toList()
      ..sort((a, b) => ((b.value as Map)['updatedAt'] ?? 0)
          .compareTo((a.value as Map)['updatedAt'] ?? 0));
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF171C24),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text('Các cuộc trò chuyện', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            for (final entry in sessions)
              ListTile(
                leading: const Icon(Icons.forum_outlined, color: Color(0xFF8BFFB0)),
                title: Text((entry.value as Map)['title']?.toString() ?? 'Chat AI',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  final saved = ((entry.value as Map)['messages'] as List?) ?? [];
                  setState(() {
                    _sessionId = entry.key.toString();
                    _remoteSessionId = (entry.value as Map)['remoteId']?.toString();
                    _messages
                      ..clear()
                      ..addAll(saved.map((m) => {
                        'role': (m['role'] ?? 'user').toString(),
                        'text': (m['text'] ?? '').toString(),
                      }));
                  });
                  Navigator.pop(context);
                  _scrollToBottom();
                },
              ),
            for (final entry in cloudSessions)
              ListTile(
                leading: const Icon(Icons.cloud_done_outlined, color: Color(0xFF8BFFB0)),
                title: Text((entry['title'] ?? 'Chat AI').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  final saved = (entry['messages'] as List?) ?? [];
                  setState(() {
                    _remoteSessionId = entry['id']?.toString();
                    _sessionId = 'cloud-$_remoteSessionId';
                    _messages
                      ..clear()
                      ..addAll(saved.map((m) => {
                        'role': (m['role'] ?? 'user').toString(),
                        'text': (m['text'] ?? '').toString(),
                      }));
                  });
                  Navigator.pop(context);
                  _scrollToBottom();
                },
              ),
            if (sessions.isEmpty && cloudSessions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(22),
                child: Text('Chưa có lịch sử chat.', textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54)),
              ),
          ],
        ),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8BFFB0);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 15, 12, 12),
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(color: accent.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.auto_awesome, color: accent, size: 21),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('AI Assistant', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  SizedBox(height: 2),
                  Text('Gemini Flash-Lite • Có trí nhớ', style: TextStyle(fontSize: 10, color: Colors.white54)),
                ]),
              ),
              IconButton(tooltip: 'Lịch sử chat', onPressed: _showChats,
                  icon: const Icon(Icons.history, color: Colors.white70)),
              IconButton(tooltip: 'Chat mới', onPressed: _newChat,
                  icon: const Icon(Icons.add_comment_outlined, color: Colors.white70)),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFF242A32)),
        Expanded(
          child: _messages.isEmpty
              ? const Center(child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text('Bạn muốn hỏi điều gì?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ))
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const Align(alignment: Alignment.centerLeft,
                        child: Padding(padding: EdgeInsets.all(8),
                          child: SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: accent))));
                    }
                    final message = _messages[index];
                    final user = message['role'] == 'user';
                    return Align(
                      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: user ? const Color(0xFF203A2D) : const Color(0xFF171C24),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: user ? accent.withOpacity(0.25) : const Color(0xFF2A313B)),
                        ),
                        child: SelectableText(message['text'] ?? '',
                            style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.white)),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: TextField(
                controller: _controller, minLines: 1, maxLines: 5,
                textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Nhập tin nhắn...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                ),
              )),
              const SizedBox(width: 9),
              SizedBox(width: 48, height: 48,
                child: FilledButton(
                  onPressed: _isSending ? null : _sendMessage,
                  style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: const Color(0xFF08090D),
                      padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  child: _isSending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF08090D)))
                      : const Icon(Icons.send_rounded, size: 20),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
