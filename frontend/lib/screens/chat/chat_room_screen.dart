import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/message_model.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/chat_realtime_service.dart';
import '../../services/textbook_service.dart';
import '../../widgets/chat_bubble.dart';

class ChatRoomScreen extends StatefulWidget {
  final String roomId;
  final String peerId;
  final String peerName;
  final TextbookModel? textbook;
  final String? textbookId;

  const ChatRoomScreen({
    super.key,
    required this.roomId,
    required this.peerId,
    required this.peerName,
    this.textbook,
    this.textbookId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _chatService = ChatRealtimeService();
  final _bookService = TextbookService();
  final _msgCtrl = TextEditingController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;

    try {
      await _chatService.sendMessage(
        roomId: widget.roomId,
        senderId: userId,
        receiverId: widget.peerId,
        content: trimmed,
        textbookId: widget.textbook?.id ?? widget.textbookId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không gửi được tin nhắn: $e')),
        );
      }
    }
  }

  Future<void> _confirmSoldToPeer() async {
    final bookId = widget.textbook?.id ?? widget.textbookId;
    if (bookId == null) return;
    try {
      await _bookService.updateTextbook(bookId, status: 'sold');
      await _sendText('Mình đã xác nhận bán món này cho bạn nhé!');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã đánh dấu sản phẩm Đã bán!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật trạng thái: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id ?? '';
    final book = widget.textbook;
    final currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final isSeller = book != null && book.sellerId == userId;

    return Scaffold(
      appBar: AppBar(title: Text(widget.peerName)),
      body: Column(
        children: [
          // Ghim thẻ sản phẩm ở trên cùng phòng chat
          if (book != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 44,
                      height: 44,
                      color: Colors.white,
                      child: book.imageUrls.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: book.imageUrls.first,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.menu_book_outlined),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          book.isExchange
                              ? 'Trao đổi'
                              : currencyFmt.format(book.price),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _chatService.subscribeRoomMessages(widget.roomId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? [];
                if (messages.isEmpty) {
                  return const Center(
                    child: Text('Hãy bắt đầu trao đổi về giáo trình nhé!'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (_, index) {
                    final m = messages[index];
                    return ChatBubble(
                      message: m,
                      isMe: m.senderId == userId,
                    );
                  },
                );
              },
            ),
          ),
          // Các nút hành động nhanh
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.schedule, size: 16),
                  label: const Text('Hẹn gặp giao dịch'),
                  onPressed: () => _sendText(
                    'Mình hẹn gặp giao dịch trực tiếp tại khuôn viên trường nhé!',
                  ),
                ),
                if (isSeller) ...[
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Xác nhận bán cho người này'),
                    onPressed: _confirmSoldToPeer,
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                      ),
                      onSubmitted: (val) {
                        _msgCtrl.clear();
                        _sendText(val);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () {
                      final val = _msgCtrl.text;
                      _msgCtrl.clear();
                      _sendText(val);
                    },
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
