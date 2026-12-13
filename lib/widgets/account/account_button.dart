import 'package:downloader_app/widgets/account/account_dialog.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = Supabase.instance.client.auth.currentUser;
        return IconButton(
          tooltip: user == null ? 'Đăng nhập' : 'Tài khoản',
          icon: Icon(user == null ? Icons.account_circle_outlined : Icons.account_circle,
              color: const Color(0xFF8BFFB0)),
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const AccountDialog(),
          ),
        );
      },
    );
  }
}
