import 'dart:typed_data';

/// Local-only compatibility facade. No account, network sync, or Supabase SDK.
class SupabaseService {
  SupabaseService._();
  static bool get isSignedIn => false;
  static bool get isGuest => true;
  static Future<void> initialize() async {}
  static Future<void> ensureGuestSession() async {}
  static Future<void> completePendingGuestTransfer() async {}
  static Future<void> clearExpiredGuestLocalData() async {}
  static Future<void> touchGuestLocalExpiry() async {}
  static Future<void> signUp(String email, String password) async => throw UnsupportedError('Tài khoản đã được tắt.');
  static Future<void> signIn(String email, String password) async => throw UnsupportedError('Tài khoản đã được tắt.');
  static Future<void> signOutToGuest() async {}
  static Future<void> saveDownload({required String sourceUrl, required String videoId, required String coverUrl, required String author, required String title, String mediaType = 'video'}) async {}
  static Future<List<Map<String,dynamic>>> loadDownloads() async => [];
  static Future<void> saveChat({required String id, required String title, required List<Map<String,String>> messages, required DateTime updatedAt}) async {}
  static Future<List<Map<String,dynamic>>> loadChats() async => [];
  static Future<void> updateChatTitle(String id, String title) async {}
  static Future<void> deleteChat(String id) async {}
  static Future<void> saveMemory(String memory) async {}
  static Future<String> loadMemory() async => '';
  static Future<Map<String,dynamic>> loadProfile() async => {};
  static Future<void> saveProfile({required String displayName, String? avatarUrl, String? coverUrl}) async => throw UnsupportedError('Hồ sơ tài khoản đã được tắt.');
  static Future<String> uploadProfileImage(Uint8List bytes, String fileName, String mimeType) async => throw UnsupportedError('Tài khoản đã được tắt.');
  static Future<List<Map<String,dynamic>>> loadMediaItems() async => [];
  static Future<List<Map<String,dynamic>>> loadMediaAlbums() async => [];
  static Future<void> createMediaAlbum(String name) async => throw UnsupportedError('Album cloud đã được tắt.');
  static Future<void> saveMediaItem({required String sourceUrl, String? coverUrl, required String title, required String author, required String mediaType}) async {}
  static Future<void> setMediaFavorite(String id, bool favorite) async {}
  static Future<void> moveMediaToAlbum(String id, String? albumId) async {}
}
