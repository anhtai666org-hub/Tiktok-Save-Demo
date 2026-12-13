import 'package:flutter/material.dart';
import 'package:downloader_app/services/supabase_service.dart';

Future<void> showAccountDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (_) => const _AccountDialog(),
  );
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog();

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.length < 6) {
      setState(() => _message = 'Nhập email và mật khẩu ít nhất 6 ký tự.');
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      if (_register) {
        final signedIn = await SupabaseService.signUp(email, password);
        if (!mounted) return;
        if (signedIn) {
          Navigator.of(context).pop();
        } else {
          setState(() => _message =
              'Yêu cầu tạo tài khoản đã được tiếp nhận. Hãy kiểm tra email để xác minh, sau đó quay lại đăng nhập. Chưa đăng nhập cho đến khi xác minh xong.');
        }
      } else {
        await SupabaseService.signIn(email, password);
        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        final raw = error.toString().replaceFirst('Exception: ', '');
        final lower = raw.toLowerCase();
        setState(() => _message = lower.contains('over_email_send_rate_limit') ||
                lower.contains('email rate limit')
            ? 'Supabase đang giới hạn email xác minh. Đừng bấm đăng ký liên tục; chờ một lúc rồi kiểm tra hộp thư và thử lại.'
            : lower.contains('user already registered')
                ? 'Email này đã có tài khoản. Hãy chuyển sang Đăng nhập.'
                : raw);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final signedIn = user != null && !user.isAnonymous;
    return AlertDialog(
      backgroundColor: const Color(0xFF171C24),
      title: Text(signedIn ? 'Tài khoản' : 'Đồng bộ lịch sử'),
      content: SizedBox(
        width: 380,
        child: signedIn
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.email ?? 'Đã đăng nhập'),
                  const SizedBox(height: 8),
                  const Text('Lịch sử tài khoản được lưu trên Supabase.'),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
                  ],
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _register
                        ? 'Tạo tài khoản để giữ lịch sử lâu dài.'
                        : 'Khách vẫn được lưu dữ liệu trên cloud trong 24 giờ.',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mật khẩu'),
                    onSubmitted: (_) => _busy ? null : _submit(),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(_message!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        if (signedIn)
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      await SupabaseService.signOutToGuest();
                      if (mounted) Navigator.of(context).pop();
                    } catch (error) {
                      if (mounted) setState(() => _message = error.toString());
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: const Text('Đăng xuất'),
          )
        else ...[
          TextButton(
            onPressed: _busy ? null : () => setState(() {
              _register = !_register;
              _message = null;
            }),
            child: Text(_register ? 'Đã có tài khoản?' : 'Tạo tài khoản'),
          ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_register ? 'Đăng ký' : 'Đăng nhập'),
          ),
        ],
      ],
    );
  }
}
