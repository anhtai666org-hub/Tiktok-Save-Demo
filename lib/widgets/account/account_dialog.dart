import 'package:flutter/material.dart';
import 'package:downloader_app/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> showAccountDialog(BuildContext context) async {
  await showDialog<void>(context: context, builder: (_) => const _AccountDialog());
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog();
  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  static const _accent = Color(0xFFFF365D);
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String _friendlyError(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login credentials')) return 'Email hoặc mật khẩu không chính xác.';
      if (message.contains('email not confirmed')) return 'Email chưa được xác minh. Hãy kiểm tra hộp thư của bạn.';
      if (message.contains('user already registered')) return 'Email này đã có tài khoản. Hãy chuyển sang Đăng nhập.';
      if (message.contains('password should be at least')) return 'Mật khẩu cần có ít nhất 6 ký tự.';
      if (message.contains('rate limit')) return 'Bạn thao tác quá nhanh. Hãy đợi một chút rồi thử lại.';
      return error.message;
    }
    if (error is PostgrestException) return 'Lỗi đồng bộ dữ liệu: ${error.message}';
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    final validEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
    if (!validEmail) {
      setState(() { _message = 'Địa chỉ email chưa hợp lệ.'; _success = false; });
      return;
    }
    if (password.length < 6) {
      setState(() { _message = 'Mật khẩu cần có ít nhất 6 ký tự.'; _success = false; });
      return;
    }
    setState(() { _busy = true; _message = null; _success = false; });
    try {
      if (_register) {
        await SupabaseService.signUp(email, password);
        if (!mounted) return;
        if (SupabaseService.isSignedIn) {
          Navigator.of(context).pop();
        } else {
          setState(() {
            _message = 'Đã tạo yêu cầu đăng ký. Hãy xác minh email nếu được yêu cầu, sau đó đăng nhập.';
            _success = true;
            _register = false;
          });
        }
      } else {
        await SupabaseService.signIn(email, password);
        if (mounted) Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) setState(() { _message = _friendlyError(error); _success = false; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final signedIn = user != null && !user.isAnonymous;
    return AlertDialog(
      backgroundColor: const Color(0xFF191D27),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23), side: BorderSide(color: _accent.withOpacity(.38))),
      title: Text(signedIn ? 'Tài khoản' : (_register ? 'Tạo tài khoản' : 'Đăng nhập LoadTik')),
      content: SizedBox(
        width: 390,
        child: signedIn
            ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.email ?? 'Đã đăng nhập'),
                const SizedBox(height: 8),
                const Text('Lịch sử tài khoản được đồng bộ trên Supabase.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
                ],
              ])
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_register ? 'Tạo tài khoản để giữ lịch sử lâu dài.' : 'Khách vẫn được lưu dữ liệu trên cloud trong 24 giờ.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 17),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: _register ? const [AutofillHints.newPassword] : const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                      icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                  onSubmitted: (_) => _busy ? null : _submit(),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: Text(_message!,
                    style: TextStyle(color: _success ? const Color(0xFFFF8295) : const Color(0xFFFFA0A0), fontSize: 12))),
                ],
              ]),
      ),
      actions: [
        if (signedIn)
          TextButton(
            onPressed: _busy ? null : () async {
              setState(() => _busy = true);
              try {
                await SupabaseService.signOutToGuest();
                if (mounted) Navigator.of(context).pop();
              } catch (error) {
                if (mounted) setState(() => _message = _friendlyError(error));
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
              _success = false;
            }),
            child: Text(_register ? 'Đã có tài khoản?' : 'Tạo tài khoản'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_register ? 'Đăng ký' : 'Đăng nhập'),
          ),
        ],
      ],
    );
  }
}
