import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/textbook_provider.dart';
import '../../widgets/book_card.dart';
import '../market/book_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favBooks = context.watch<TextbookProvider>().favoriteItems;

    return Scaffold(
      appBar: AppBar(title: const Text('Tin đã lưu')),
      body: favBooks.isEmpty
          ? const Center(
              child: Text('Bạn chưa lưu sản phẩm yêu thích nào.'),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: favBooks.length,
              itemBuilder: (context, index) {
                final book = favBooks[index];
                return BookCard(
                  textbook: book,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BookDetailScreen(textbook: book),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
