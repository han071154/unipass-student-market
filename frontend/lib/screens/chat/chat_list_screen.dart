import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/message_model.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_realtime_service.dart';
import '../../services/textbook_service.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _chatService = ChatRealtimeService();
  final _bookService = TextbookService();
  late Future<List<MessageModel>> _future;

  @override
  void initState() {
    super.initState();
    final userId = context.read<AuthProvider>().user?.id ?? '';
    _future = _chatService.fetchRecentConversations(userId);
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Tin nhắn')),
      body: FutureBuilder<List<MessageModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data ?? [];
          if (rooms.isEmpty) {
            return const Center(
              child: Text('Chưa có cuộc trò chuyện nào.'),
            );
          }

          return ListView.separated(
            itemCount: rooms.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final msg = rooms[index];
              final peerId =
                  msg.senderId == userId ? msg.receiverId : msg.senderId;

              return FutureBuilder<TextbookModel?>(
                future: msg.textbookId != null
                    ? _bookService
                        .fetchTextbookDetail(msg.textbookId!)
                        .catchError((_) => TextbookModel(
                              id: msg.textbookId!,
                              sellerId: '',
                              title: 'Sản phẩm',
                              price: 0,
                            ))
                    : Future.value(null),
                builder: (context, bookSnap) {
                  final book = bookSnap.data;
                  final thumb = (book != null && book.imageUrls.isNotEmpty)
                      ? book.imageUrls.first
                      : null;

                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 48,
                        height: 48,
                        color: Colors.grey.shade200,
                        child: thumb != null
                            ? CachedNetworkImage(
                                imageUrl: thumb,
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.menu_book_outlined),
                      ),
                    ),
                    title: Text(
                      book?.title ?? 'Sinh viên (${peerId.substring(0, 6)}...)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      msg.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatRoomScreen(
                            roomId: msg.roomId,
                            peerId: peerId,
                            peerName:
                                book?.seller?.fullName ?? 'Sinh viên',
                            textbook: book,
                            textbookId: msg.textbookId,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
