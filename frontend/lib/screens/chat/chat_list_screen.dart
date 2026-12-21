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
  final VoidCallback? onGoMarket;
  const ChatListScreen({super.key, this.onGoMarket});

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
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: Color(0xFFD1FAE5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 46,
                        color: Color(0xFF047857),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Chưa có cuộc trò chuyện nào',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Hãy mở một sản phẩm bất kỳ và bấm Nhắn tin để trao đổi với người bán.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF52635C), fontSize: 13),
                    ),
                    if (widget.onGoMarket != null) ...[
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(160, 44),
                        ),
                        onPressed: widget.onGoMarket,
                        child: const Text('Đi tới Chợ'),
                      ),
                    ],
                  ],
                ),
              ),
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
