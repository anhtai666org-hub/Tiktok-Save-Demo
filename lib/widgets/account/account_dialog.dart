import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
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
  final _displayName = TextEditingController();
  bool _register = false, _busy = false, _showPassword = false, _editingName = false;
  String? _message, _avatarUrl, _coverUrl;
  bool _success = false;

  @override
  void initState() { super.initState(); _loadProfile(); }
  @override
  void dispose() { _email.dispose(); _password.dispose(); _displayName.dispose(); super.dispose(); }

  Future<void> _loadProfile() async {
    if (!SupabaseService.isSignedIn) return;
    try {
      final profile = await SupabaseService.loadProfile();
      if (!mounted) return;
      setState(() {
        _displayName.text = (profile['display_name'] ?? 'LoadTik User').toString();
        _avatarUrl = profile['avatar_url']?.toString();
        _coverUrl = profile['cover_url']?.toString();
      });
    } catch (_) {}
  }

  String _friendlyError(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login credentials')) return 'Email hoặc mật khẩu không chính xác.';
      if (message.contains('email not confirmed')) return 'Email chưa được xác minh. Hãy kiểm tra hộp thư.';
      if (message.contains('user already registered')) return 'Email này đã có tài khoản. Hãy chuyển sang Đăng nhập.';
      if (message.contains('password should be at least')) return 'Mật khẩu cần có ít nhất 6 ký tự.';
      if (message.contains('rate limit')) return 'Bạn thao tác quá nhanh. Hãy đợi một chút.';
      return error.message;
    }
    if (error is PostgrestException) return 'Lỗi đồng bộ dữ liệu: ${error.message}';
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    final email = _email.text.trim(), password = _password.text;
    if (!RegExp(r'^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$').hasMatch(email)) {
      setState(() { _message = 'Địa chỉ email chưa hợp lệ.'; _success = false; }); return;
    }
    if (password.length < 6) {
      setState(() { _message = 'Mật khẩu cần có ít nhất 6 ký tự.'; _success = false; }); return;
    }
    setState(() { _busy = true; _message = null; _success = false; });
    try {
      if (_register) {
        await SupabaseService.signUp(email, password);
        if (!mounted) return;
        if (SupabaseService.isSignedIn) {
          await SupabaseService.saveProfile(displayName: 'LoadTik User');
          await _loadProfile();
        } else {
          setState(() { _message = 'Đã gửi yêu cầu đăng ký. Hãy xác minh email rồi đăng nhập.'; _success = true; _register = false; });
        }
      } else {
        await SupabaseService.signIn(email, password);
        await _loadProfile();
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() { _message = _friendlyError(error); _success = false; });
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _pickProfileImage(bool cover) async {
    if (!SupabaseService.isSignedIn || _busy) return;
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: false, withData: true);
      if (result == null || result.files.single.bytes == null) return;
      final file = result.files.single;
      final mime = file.extension?.toLowerCase() == 'png' ? 'image/png'
          : file.extension?.toLowerCase() == 'webp' ? 'image/webp' : 'image/jpeg';
      setState(() => _busy = true);
      final url = await SupabaseService.uploadProfileImage(file.bytes!, file.name, mime);
      if (!mounted) return;
      final nextAvatar = cover ? _avatarUrl : url;
      final nextCover = cover ? url : _coverUrl;
      await SupabaseService.saveProfile(
        displayName: _displayName.text.trim().isEmpty ? 'LoadTik User' : _displayName.text.trim(),
        avatarUrl: nextAvatar, coverUrl: nextCover,
      );
      setState(() { _avatarUrl = nextAvatar; _coverUrl = nextCover; _success = true; _message = cover ? 'Đã cập nhật ảnh bìa.' : 'Đã cập nhật avatar.'; });
    } catch (error) {
      if (mounted) setState(() => _message = _friendlyError(error));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _saveProfile() async {
    final name = _displayName.text.trim();
    if (name.isEmpty) { setState(() => _message = 'Tên hiển thị không được để trống.'); return; }
    setState(() { _busy = true; _message = null; });
    try {
      await SupabaseService.saveProfile(displayName: name, avatarUrl: _avatarUrl, coverUrl: _coverUrl);
      if (mounted) setState(() { _editingName = false; _success = true; _message = 'Đã lưu hồ sơ.'; });
    } catch (error) { if (mounted) setState(() => _message = _friendlyError(error)); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final signedIn = user != null && !user.isAnonymous;
    return Dialog(
      backgroundColor: const Color(0xFF17131D),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25), side: BorderSide(color: _accent.withOpacity(.28))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
        child: signedIn ? _profileContent(user.email ?? '') : _authContent(),
      ),
    );
  }

  Widget _profileContent(String email) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('Hồ sơ tài khoản', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
      ]),
      const SizedBox(height: 6),
      Stack(children: [
        Container(height: 145, width: double.infinity, decoration: BoxDecoration(
          color: const Color(0xFF35202A), borderRadius: BorderRadius.circular(20),
          image: _coverUrl != null && _coverUrl!.isNotEmpty ? DecorationImage(image: NetworkImage(_coverUrl!), fit: BoxFit.cover) : null,
          gradient: _coverUrl == null || _coverUrl!.isEmpty ? const LinearGradient(colors: [Color(0xFF4A1828), Color(0xFF241823)], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
        )),
        Positioned(right: 8, top: 8, child: Material(color: Colors.black.withOpacity(.55), shape: const CircleBorder(), child: IconButton(
          tooltip: 'Đổi ảnh bìa', onPressed: () => _pickProfileImage(true),
          icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 19),
        ))),
        Positioned(left: 0, right: 0, bottom: -1, child: Center(child: Stack(children: [
          Container(width: 108, height: 108, padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF211722), border: Border.all(color: const Color(0xFFFF8295), width: 2)),
            child: CircleAvatar(backgroundColor: const Color(0xFF3A1D28),
              backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty ? NetworkImage(_avatarUrl!) : null,
              child: _avatarUrl == null || _avatarUrl!.isEmpty ? const Icon(Icons.person_rounded, size: 48, color: Color(0xFFFF8295)) : null),
          ),
          Positioned(right: 0, bottom: 2, child: Material(color: const Color(0xFFFF8295), shape: const CircleBorder(), child: IconButton(
            constraints: const BoxConstraints.tightFor(width: 34, height: 34), padding: EdgeInsets.zero,
            tooltip: 'Đổi avatar', onPressed: () => _pickProfileImage(false),
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF281626), size: 17),
          ))),
        ]))),
      ]),
      const SizedBox(height: 62),
      Center(child: Text(email, style: const TextStyle(color: Colors.white54, fontSize: 12))),
      const SizedBox(height: 22),
      const Text('Tên hiển thị', style: TextStyle(color: Colors.white60, fontSize: 13)),
      const SizedBox(height: 7),
      Row(children: [
        Expanded(child: _editingName
          ? TextField(controller: _displayName, autofocus: true, maxLength: 32, decoration: const InputDecoration(counterText: '', hintText: 'Tên bạn muốn Mia gọi'))
          : Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16), decoration: BoxDecoration(
              color: const Color(0xFF100E16), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF38313D))),
              child: Text(_displayName.text.isEmpty ? 'LoadTik User' : _displayName.text, style: const TextStyle(fontSize: 16, color: Colors.white70)))),
        const SizedBox(width: 7),
        IconButton.filledTonal(onPressed: () => setState(() { _editingName = !_editingName; _message = null; }),
          style: IconButton.styleFrom(backgroundColor: const Color(0xFF38202F), foregroundColor: const Color(0xFFFF8295)),
          icon: Icon(_editingName ? Icons.close_rounded : Icons.edit_rounded)),
      ]),
      if (_editingName) ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _busy ? null : () { setState(() { _editingName = false; _message = null; }); _loadProfile(); }, child: const Text('Hủy'))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton(onPressed: _busy ? null : _saveProfile, style: FilledButton.styleFrom(backgroundColor: _accent), child: const Text('Lưu thay đổi'))),
        ]),
      ],
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: TextStyle(color: _success ? const Color(0xFFFF8295) : Colors.orangeAccent, fontSize: 12))),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: _busy ? null : () async {
          setState(() => _busy = true);
          try { await SupabaseService.signOutToGuest(); if (mounted) Navigator.pop(context); }
          catch (error) { if (mounted) setState(() => _message = _friendlyError(error)); }
          finally { if (mounted) setState(() => _busy = false); }
        },
        icon: const Icon(Icons.logout_rounded), label: const Align(alignment: Alignment.centerLeft, child: Text('Đăng xuất')),
        style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF39313D)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17)),
      ),
      if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: _accent)),
    ]),
  );

  Widget _authContent() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(_register ? 'Tạo tài khoản LoadTik' : 'Đăng nhập LoadTik', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
      ]),
      const SizedBox(height: 8),
      const Text('Đăng nhập để đồng bộ lịch sử và hồ sơ trên nhiều thiết bị.', style: TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 17),
      TextField(controller: _email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
      const SizedBox(height: 10),
      TextField(controller: _password, obscureText: !_showPassword, textInputAction: TextInputAction.done,
        autofillHints: _register ? const [AutofillHints.newPassword] : const [AutofillHints.password],
        decoration: InputDecoration(labelText: 'Mật khẩu', prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined))),
        onSubmitted: (_) => _busy ? null : _submit()),
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!, style: TextStyle(color: _success ? const Color(0xFFFF8295) : Colors.orangeAccent, fontSize: 12))),
      const SizedBox(height: 16),
      Row(children: [
        TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _message = null; _success = false; }),
          child: Text(_register ? 'Đã có tài khoản?' : 'Tạo tài khoản')),
        const Spacer(),
        FilledButton(onPressed: _busy ? null : _submit, style: FilledButton.styleFrom(backgroundColor: _accent),
          child: _busy ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2,color: Colors.white)) : Text(_register ? 'Đăng ký' : 'Đăng nhập')),
      ]),
    ]),
  );
}
