import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/message_model.dart';

class ChatRealtimeService {
  SupabaseClient? get _client =>
      SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  /// Tạo room_id nhất quán giữa 2 user (và optional textbookId)
  static String buildRoomId(String userA, String userB, {String? textbookId}) {
    final ids = [userA, userB]..sort();
    return textbookId != null
        ? '${ids[0]}_${ids[1]}_$textbookId'
        : '${ids[0]}_${ids[1]}';
  }

  Stream<List<MessageModel>> subscribeRoomMessages(String roomId) {
    final client = _client;
    if (client == null) {
      return Stream.value([]);
    }

    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(MessageModel.fromJson).toList());
  }

  Future<List<MessageModel>> fetchRecentConversations(String userId) async {
    final client = _client;
    if (client == null) return [];

    final rows = await client
        .from('messages')
        .select()
        .or('sender_id.eq.$userId,receiver_id.eq.$userId')
        .order('created_at', ascending: false)
        .limit(50);

    final seenRooms = <String>{};
    final latestByRoom = <MessageModel>[];
    for (final row in rows) {
      final msg = MessageModel.fromJson(row);
      if (seenRooms.add(msg.roomId)) {
        latestByRoom.add(msg);
      }
    }
    return latestByRoom;
  }

  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String receiverId,
    required String content,
    String? textbookId,
  }) async {
    final client = _client;
    if (client == null) {
      throw Exception('Chưa cấu hình Supabase URL & Anon Key để chạy Chat Realtime.');
    }

    await client.from('messages').insert({
      'room_id': roomId,
      'sender_id': senderId,
      'receiver_id': receiverId,
      if (textbookId != null) 'textbook_id': textbookId,
      'content': content.trim(),
    });
  }
}
