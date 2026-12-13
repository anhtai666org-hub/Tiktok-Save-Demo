import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppDataService {
  static SupabaseClient get client => Supabase.instance.client;
  static User? get user => client.auth.currentUser;
  static bool get signedIn => user != null;

  static Future<void> cleanupGuestData() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cutoff = now - const Duration(hours: 24).inMilliseconds;
    final downloads = Hive.box('historyBox');
    for (final key in downloads.keys.toList()) {
      final item = downloads.get(key);
      final createdAt = item?.createdAt is int ? item.createdAt as int : 0;
      if (createdAt == 0 || createdAt < cutoff) await downloads.delete(key);
    }
    final chats = Hive.box('chatHistoryBox');
    for (final key in chats.keys.toList()) {
      if (key == '_memory') continue;
      final item = chats.get(key);
      final updatedAt = item is Map ? (item['updatedAt'] as int? ?? 0) : 0;
      if (updatedAt == 0 || updatedAt < cutoff) await chats.delete(key);
    }
    final memory = chats.get('_memory');
    if (memory is Map && (memory['updatedAt'] as int? ?? 0) < cutoff) {
      await chats.delete('_memory');
    }
  }

  static Future<void> saveDownload({
    required String title,
    required String author,
    required String cover,
    required String sourceUrl,
    String format = 'video',
  }) async {
    final current = user;
    if (current == null) return;
    await client.from('app_download_history').insert({
      'user_id': current.id,
      'title': title,
      'author': author,
      'cover_url': cover,
      'source_url': sourceUrl,
      'media_format': format,
    });
  }

  static Future<List<Map<String, dynamic>>> loadDownloads() async {
    final current = user;
    if (current == null) return [];
    final rows = await client.from('app_download_history')
        .select('id,title,author,cover_url,source_url,media_format,created_at')
        .eq('user_id', current.id)
        .order('created_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<String?> saveChat({
    required String? remoteId,
    required String title,
    required List<Map<String, String>> messages,
  }) async {
    final current = user;
    if (current == null) return null;
    final payload = {
      'user_id': current.id,
      'title': title,
      'messages': messages,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (remoteId == null) {
      final row = await client.from('app_chat_sessions')
          .insert(payload).select('id').single();
      return row['id'] as String;
    }
    await client.from('app_chat_sessions').update(payload).eq('id', remoteId);
    return remoteId;
  }

  static Future<List<Map<String, dynamic>>> loadChats() async {
    final current = user;
    if (current == null) return [];
    final rows = await client.from('app_chat_sessions')
        .select('id,title,messages,updated_at,created_at')
        .eq('user_id', current.id)
        .order('updated_at', ascending: false)
        .limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<String> loadMemory() async {
    final current = user;
    if (current == null) return '';
    final row = await client.from('app_ai_memories')
        .select('summary').eq('user_id', current.id).maybeSingle();
    return (row?['summary'] ?? '').toString();
  }

  static Future<void> saveMemory(String summary) async {
    final current = user;
    if (current == null) return;
    await client.from('app_ai_memories').upsert({
      'user_id': current.id,
      'summary': summary,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
