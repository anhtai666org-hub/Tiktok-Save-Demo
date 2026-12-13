import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AiChatWidget extends StatefulWidget {
  const AiChatWidget({super.key});

  @override
  State<AiChatWidget> createState() => _AiChatWidgetState();
}

class _AiChatWidgetState extends State<AiChatWidget> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isSending = true;
      _controller.clear();
    });
    _scrollToBottom();

    try {
      final response = await http
          .post(
            Uri.parse('/api/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'messages': _messages
                  .map((message) => {
                        'role': message['role'],
                        'text': message['text'],
                      })
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw Exception(data['error'] ?? 'Không thể kết nối AI.');
      }

      final answer = (data['reply'] ?? '').toString().trim();
      if (answer.isEmpty) throw Exception('AI chưa trả về nội dung.');
      if (!mounted) return;
      setState(() {
        _messages.add({'role': 'assistant', 'text': answer});
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFF9D3434),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    if (_messages.isEmpty || _isSending) return;
    setState(_messages.clear);
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8BFFB0);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.auto_awesome, color: accent, size: 21),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI Assistant',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text('Gemini 3.5 Flash-Lite',
                        style: TextStyle(fontSize: 10, color: Colors.white54)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cuộc trò chuyện mới',
                onPressed: _clearChat,
                icon: const Icon(Icons.add_comment_outlined, color: Colors.white70),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFF242A32)),
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.10),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.auto_awesome, color: accent, size: 30),
                        ),
                        const SizedBox(height: 18),
                        const Text('Bạn muốn hỏi điều gì?',
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        const Text(
                          'Trò chuyện, hỏi đáp hoặc nhờ AI giải thích một chủ đề bất kỳ.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54, height: 1.5, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  itemCount: _messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 8, left: 8),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                          ),
                        ),
                      );
                    }
                    final message = _messages[index];
                    final isUser = message['role'] == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.82,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: isUser ? const Color(0xFF203A2D) : const Color(0xFF171C24),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: isUser ? accent.withOpacity(0.25) : const Color(0xFF2A313B),
                          ),
                        ),
                        child: SelectableText(
                          message['text'] ?? '',
                          style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.white),
                        ),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Nhập tin nhắn...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFF303844)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFF303844)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                SizedBox(
                  height: 48,
                  width: 48,
                  child: FilledButton(
                    onPressed: _isSending ? null : _sendMessage,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: const Color(0xFF08090D),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF08090D)),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
