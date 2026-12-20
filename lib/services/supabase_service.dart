import 'dart:typed_data';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static const String projectUrl = 'https://fdiguhurmkosjyvobjeo.supabase.co';
  static const String publishableKey = 'sb_publishable_CwdtVmhXb70NNqCHb962Qw_LLYzAqwM';
  static SupabaseClient? _client;

  static Future<void> initialize() async {
    await Supabase.initialize(url: projectUrl, anonKey: publishableKey);
    _client = Supabase.instance.client;
  }

  static SupabaseClient? get _db => _client;
  static User? get currentUser => _db?.auth.currentUser;
  static bool get isSignedIn => currentUser != null && currentUser!.isAnonymous == false;
  static bool get isGuest => currentUser?.isAnonymous ?? false;

  static Future<void> touchGuestLocalExpiry() async {
    final box = Hive.box('appMetaBox');
    if (isSignedIn) {
      await box.delete('guestLocalExpiresAt');
    } else {
      await box.put('guestLocalExpiresAt', DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch);
    }
  }

  static Future<void> clearExpiredGuestLocalData() async {
    final meta = Hive.box('appMetaBox');
    if (isSignedIn) {
      await meta.delete('guestLocalExpiresAt');
      return;
    }
    final expiry = meta.get('guestLocalExpiresAt');
    if (expiry == null) {
      if (Hive.box('historyBox').isNotEmpty || Hive.box('chatHistoryBox').isNotEmpty) {
        await touchGuestLocalExpiry();
      }
      return;
    }
    if (DateTime.now().millisecondsSinceEpoch >= (expiry as num).toInt()) {
      await Hive.box('historyBox').clear();
      await Hive.box('chatHistoryBox').clear();
      await meta.delete('guestLocalExpiresAt');
    }
  }

  static Future<void> ensureGuestSession() async {
    final db = _db;
    if (db != null && db.auth.currentUser == null) {
      await db.auth.signInAnonymously();
    }
  }

  static Future<void> _captureGuestData() async {
    final db = _db;
    final guest = currentUser;
    if (db == null || guest == null || !guest.isAnonymous) return;
    final box = Hive.box('guestTransferBox');
    if (box.containsKey('payload')) return;

    List<dynamic> downloads = [];
    List<dynamic> chats = [];
    List<dynamic> albums = [];
    List<dynamic> media = [];
    String memory = '';
    try {
      downloads = await db.from('app_download_history').select()
          .eq('user_id', guest.id);
    } catch (_) {}
    try {
      chats = await db.from('app_chat_sessions').select()
          .eq('user_id', guest.id);
    } catch (_) {}
    try {
      albums = await db.from('app_media_albums').select().eq('user_id', guest.id);
    } catch (_) {}
    try {
      media = await db.from('app_media_items').select().eq('user_id', guest.id);
    } catch (_) {}
    try {
      final row = await db.from('app_ai_memories').select('memory')
          .eq('user_id', guest.id).maybeSingle();
      memory = row?['memory']?.toString() ?? '';
    } catch (_) {}

    await box.put('payload', {
      'downloads': downloads,
      'chats': chats,
      'albums': albums,
      'media': media,
      'memory': memory,
    });
  }

  static Future<void> completePendingGuestTransfer() async {
    final db = _db;
    if (db == null || !isSignedIn) return;
    final box = Hive.box('guestTransferBox');
    final payload = box.get('payload');
    if (payload is! Map) return;

    final downloads = (payload['downloads'] as List? ?? []);
    for (final value in downloads) {
      final row = Map<String, dynamic>.from(value as Map);
      await db.from('app_download_history').insert({
        'user_id': currentUser!.id,
        'video_id': row['video_id'],
        'source_url': row['source_url'],
        'cover_url': row['cover_url'],
        'author': row['author'],
        'title': row['title'],
        'media_type': row['media_type'] ?? 'video',
      });
    }

    final chats = (payload['chats'] as List? ?? []);
    for (final value in chats) {
      final row = Map<String, dynamic>.from(value as Map);
      await db.from('app_chat_sessions').upsert({
        'id': const Uuid().v4(),
        'user_id': currentUser!.id,
        'title': row['title'] ?? 'Cuộc trò chuyện mới',
        'messages': row['messages'] ?? [],
        'created_at': row['created_at'],
        'updated_at': row['updated_at'],
      });
    }

    final albumMap = <String, String>{};
    final albums = (payload['albums'] as List? ?? []);
    for (final value in albums) {
      final row = Map<String, dynamic>.from(value as Map);
      final created = await db.from('app_media_albums').insert({
        'user_id': currentUser!.id,
        'name': row['name'] ?? 'Album',
      }).select('id').single();
      albumMap[row['id'].toString()] = created['id'].toString();
    }
    final media = (payload['media'] as List? ?? []);
    for (final value in media) {
      final row = Map<String, dynamic>.from(value as Map);
      await db.from('app_media_items').upsert({
        'user_id': currentUser!.id,
        'album_id': albumMap[row['album_id']?.toString()],
        'source_url': row['source_url'],
        'cover_url': row['cover_url'],
        'title': row['title'] ?? '',
        'author': row['author'] ?? '',
        'media_type': row['media_type'] ?? 'video',
        'is_favorite': row['is_favorite'] ?? false,
      }, onConflict: 'user_id,source_url');
    }

    final memory = (payload['memory'] ?? '').toString();
    if (memory.isNotEmpty) await saveMemory(memory);
    await box.delete('payload');
  }

  static Future<void> signUp(String email, String password) async {
    final db = _db;
    if (db == null) throw Exception('Cloud chưa sẵn sàng.');
    await _captureGuestData();
    await db.auth.signUp(email: email.trim(), password: password);
    if (isSignedIn) {
      try { await completePendingGuestTransfer(); } catch (_) {}
      await Hive.box('appMetaBox').delete('guestLocalExpiresAt');
    }
  }

  static Future<void> signIn(String email, String password) async {
    final db = _db;
    if (db == null) throw Exception('Cloud chưa sẵn sàng.');
    await _captureGuestData();
    await db.auth.signInWithPassword(email: email.trim(), password: password);
    try {
      await completePendingGuestTransfer();
    } catch (_) {
      // Keep the transfer payload so it can be retried without blocking sign-in.
    }
    await Hive.box('appMetaBox').delete('guestLocalExpiresAt');
  }

  static Future<void> signOutToGuest() async {
    final db = _db;
    if (db == null) return;
    await Hive.box('historyBox').clear();
    await Hive.box('chatHistoryBox').clear();
    await db.auth.signOut();
    await ensureGuestSession();
    await touchGuestLocalExpiry();
  }

  static Future<void> saveDownload({
    required String sourceUrl,
    required String videoId,
    required String coverUrl,
    required String author,
    required String title,
    String mediaType = 'video',
  }) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || sourceUrl.isEmpty) return;
    await db.from('app_download_history').insert({
      'user_id': user.id,
      'video_id': videoId,
      'source_url': sourceUrl,
      'cover_url': coverUrl,
      'author': author,
      'title': title,
      'media_type': mediaType,
    });
  }

  static Future<List<Map<String, dynamic>>> loadDownloads() async {
    final db = _db;
    if (db == null || currentUser == null) return [];
    final rows = await db.from('app_download_history')
        .select('id,video_id,source_url,cover_url,author,title,media_type,created_at')
        .order('created_at', ascending: false);
    return (rows as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  static Future<void> saveChat({
    required String id,
    required String title,
    required List<Map<String, String>> messages,
    required DateTime updatedAt,
  }) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return;
    await db.from('app_chat_sessions').upsert({
      'id': id,
      'user_id': user.id,
      'title': title,
      'messages': messages,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> loadChats() async {
    final db = _db;
    if (db == null || currentUser == null) return [];
    final rows = await db.from('app_chat_sessions')
        .select('id,title,messages,created_at,updated_at')
        .order('updated_at', ascending: false);
    return (rows as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  static Future<void> updateChatTitle(String id, String title) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || id.isEmpty) return;
    await db.from('app_chat_sessions').update({
      'title': title,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id).eq('user_id', user.id);
  }

  static Future<void> deleteChat(String id) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || id.isEmpty) return;
    await db.from('app_chat_sessions').delete()
        .eq('id', id).eq('user_id', user.id);
  }

  static Future<void> saveMemory(String memory) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return;
    await db.from('app_ai_memories').upsert({
      'user_id': user.id,
      'memory': memory,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<String> loadMemory() async {
    final db = _db;
    if (db == null || currentUser == null) return '';
    final row = await db.from('app_ai_memories').select('memory').maybeSingle();
    return (row?['memory'] ?? '').toString();
  }

  static Future<Map<String, dynamic>> loadProfile() async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || user.isAnonymous) return {};
    final row = await db.from('app_user_profiles')
        .select('display_name,avatar_url,cover_url')
        .eq('user_id', user.id).maybeSingle();
    if (row != null) return Map<String, dynamic>.from(row);
    return {'display_name': 'LoadTik User'};
  }

  static Future<void> saveProfile({
    required String displayName,
    String? avatarUrl,
    String? coverUrl,
  }) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || user.isAnonymous) {
      throw Exception('Hãy đăng nhập để chỉnh sửa hồ sơ.');
    }
    final cleanName = displayName.trim();
    if (cleanName.isEmpty) throw Exception('Tên hiển thị không được để trống.');
    await db.auth.updateUser(UserAttributes(data: {'name': cleanName, 'display_name': cleanName}));
    await db.from('app_user_profiles').upsert({
      'user_id': user.id,
      'display_name': cleanName,
      'avatar_url': avatarUrl,
      'cover_url': coverUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<String> uploadProfileImage(Uint8List bytes, String fileName, String mimeType) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || user.isAnonymous) {
      throw Exception('Hãy đăng nhập để tải ảnh lên.');
    }
    if (!['image/jpeg', 'image/png', 'image/webp'].contains(mimeType)) {
      throw Exception('Chỉ hỗ trợ ảnh JPG, PNG hoặc WebP.');
    }
    if (bytes.length > 5 * 1024 * 1024) throw Exception('Ảnh tối đa 5 MB.');
    final extension = mimeType == 'image/png' ? 'png' : (mimeType == 'image/webp' ? 'webp' : 'jpg');
    final path = '${user.id}/${DateTime.now().microsecondsSinceEpoch}_${fileName.hashCode.abs()}.$extension';
    await db.storage.from('loadtik-profiles').uploadBinary(
      path, bytes,
      fileOptions: FileOptions(contentType: mimeType, upsert: true),
    );
    return db.storage.from('loadtik-profiles').getPublicUrl(path);
  }

  static Future<List<Map<String, dynamic>>> loadMediaItems() async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return [];
    final rows = await db.from('app_media_items')
        .select('id,album_id,source_url,cover_url,title,author,media_type,is_favorite,created_at')
        .order('created_at', ascending: false);
    return (rows as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> loadMediaAlbums() async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return [];
    final rows = await db.from('app_media_albums')
        .select('id,name,created_at').order('created_at', ascending: false);
    return (rows as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  static Future<void> createMediaAlbum(String name) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) throw Exception('Không thể tạo album khi chưa có phiên người dùng.');
    await db.from('app_media_albums').insert({'user_id': user.id, 'name': name.trim()});
  }

  static Future<void> saveMediaItem({
    required String sourceUrl,
    String? coverUrl,
    required String title,
    required String author,
    required String mediaType,
  }) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null || sourceUrl.isEmpty) return;
    await db.from('app_media_items').upsert({
      'user_id': user.id,
      'source_url': sourceUrl,
      'cover_url': coverUrl,
      'title': title,
      'author': author,
      'media_type': mediaType,
    }, onConflict: 'user_id,source_url');
  }

  static Future<void> setMediaFavorite(String id, bool favorite) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return;
    await db.from('app_media_items').update({'is_favorite': favorite})
        .eq('id', id).eq('user_id', user.id);
  }

  static Future<void> moveMediaToAlbum(String id, String? albumId) async {
    final db = _db;
    final user = currentUser;
    if (db == null || user == null) return;
    await db.from('app_media_items').update({'album_id': albumId})
        .eq('id', id).eq('user_id', user.id);
  }

}
