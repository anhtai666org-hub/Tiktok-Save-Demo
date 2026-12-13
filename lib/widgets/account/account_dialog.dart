import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AccountDialog extends StatefulWidget {
  const AccountDialog({super.key});
  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      if (_register) {
        final result = await Supabase.instance.client.auth.signUp(
          email: _email.text.trim(), password: _password.text,
        );
        if (result.session == null && mounted) {
          setState(() => _error = 'Kiểm tra email để xác nhận tài khoản nhé.');
          return;
        }
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: _email.text.trim(), password: _password.text,
        );
      }
      if (mounted) Navigator.pop(context);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Có lỗi kết nối. Thử lại nhé.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose(); _password.dispose(); super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      return AlertDialog(
        backgroundColor: const Color(0xFF171C24),
        title: const Text('Tài khoản'),
        content: Text(user.email ?? 'Đã đăng nhập'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
          FilledButton.tonal(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      );
    }
    return AlertDialog(
      backgroundColor: const Color(0xFF171C24),
      title: Text(_register ? 'Tạo tài khoản' : 'Đăng nhập'),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _email, keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 10),
          TextField(controller: _password, obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu')),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
          ],
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }),
          child: Text(_register ? 'Đã có tài khoản?' : 'Tạo tài khoản'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Đang xử lý...' : _register ? 'Đăng ký' : 'Đăng nhập'),
        ),
      ],
    );
  }
}
