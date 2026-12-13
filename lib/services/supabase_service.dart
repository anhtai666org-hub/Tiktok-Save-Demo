import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static const String projectUrl = 'https://fdiguhurmkosjyvobjeo.supabase.co';
  static const String publishableKey = 'sb_publishable_CwdtVmhXb70NNqCHb962Qw_LLYzAqwM';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: projectUrl,
      anonKey: publishableKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
  static User? get currentUser => client.auth.currentUser;
  static bool get isSignedIn => currentUser != null && currentUser!.isAnonymous == false;
  static bool get isGuest => currentUser?.isAnonymous ?? false;

  static Future<void> ensureGuestSession() async {
    if (currentUser == null) {
      await client.auth.signInAnonymously();
    }
  }

  static Future<void> signUp(String email, String password) async {
    await client.auth.signUp(email: email.trim(), password: password);
  }

  static Future<void> signIn(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> signOutToGuest() async {
    await client.auth.signOut();
    await ensureGuestSession();
  }

  static Future<void> saveDownload({
    required String sourceUrl,
    required String videoId,
    required String coverUrl,
    required String author,
    required String title,
    String mediaType = 'video',
  }) async {
    if (sourceUrl.isEmpty || currentUser == null) return;
    await client.from('app_download_history').insert({
      'user_id': currentUser!.id,
      'video_id': videoId,
      'source_url': sourceUrl,
      'cover_url': coverUrl,
      'author': author,
      'title': title,
      'media_type': mediaType,
    });
  }

  static Future<void> saveChat({
    required String id,
    required String title,
    required List<Map<String, String>> messages,
    required DateTime updatedAt,
  }) async {
    final user = currentUser;
    if (user == null) return;
    await client.from('app_chat_sessions').upsert({
      'id': id,
      'user_id': user.id,
      'title': title,
      'messages': messages,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> loadChats() async {
    if (currentUser == null) return [];
    final rows = await client
        .from('app_chat_sessions')
        .select('id,title,messages,created_at,updated_at')
        .order('updated_at', ascending: false);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  static Future<void> saveMemory(String memory) async {
    final user = currentUser;
    if (user == null) return;
    await client.from('app_ai_memories').upsert({
      'user_id': user.id,
      'memory': memory,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<String> loadMemory() async {
    if (currentUser == null) return '';
    final row = await client
        .from('app_ai_memories')
        .select('memory')
        .maybeSingle();
    return (row?['memory'] ?? '').toString();
  }
}
