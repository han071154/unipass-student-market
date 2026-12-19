import 'user_model.dart';

class TextbookModel {
  final String id;
  final String sellerId;
  final String title;
  final String? author;
  final String? subject;
  final String? faculty;
  final String? university;
  final String? area;
  final String category;
  final String listingType; // 'sell' | 'exchange'
  final String? exchangeTarget;
  final int conditionPercent;
  final String conditionLabel;
  final int price;
  final int? originalPrice;
  final String? description;
  final List<String> imageUrls;
  final String status;
  final String? rejectReason;
  final String? campusLocation;
  final DateTime? createdAt;
  final UserModel? seller;

  TextbookModel({
    required this.id,
    required this.sellerId,
    required this.title,
    this.author,
    this.subject,
    this.faculty,
    this.university,
    this.area,
    this.category = 'textbook',
    this.listingType = 'sell',
    this.exchangeTarget,
    this.conditionPercent = 85,
    this.conditionLabel = 'Khá tốt',
    required this.price,
    this.originalPrice,
    this.description,
    this.imageUrls = const [],
    this.status = 'available',
    this.rejectReason,
    this.campusLocation,
    this.createdAt,
    this.seller,
  });

  bool get isExchange => listingType == 'exchange';

  String get displayUniversity {
    if (seller?.accountType == 'general') {
      if (area != null && area!.isNotEmpty) return area!;
      if (seller?.area != null && seller!.area!.isNotEmpty) return seller!.area!;
    }
    if (university != null && university!.isNotEmpty) return university!;
    if (area != null && area!.isNotEmpty) return area!;
    return seller?.displayLocation ?? 'Chưa rõ khu vực';
  }

  factory TextbookModel.fromJson(Map<String, dynamic> json) {
    final rawImages = json['image_urls'];
    final images = rawImages is List
        ? rawImages.map((e) => e.toString()).toList()
        : <String>[];

    return TextbookModel(
      id: json['id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      author: json['author']?.toString(),
      subject: json['subject']?.toString(),
      faculty: json['faculty']?.toString(),
      university: json['university']?.toString(),
      area: json['area']?.toString(),
      category: json['category']?.toString() ?? 'textbook',
      listingType: json['listing_type']?.toString() ?? 'sell',
      exchangeTarget: json['exchange_target']?.toString(),
      conditionPercent: (json['condition_percent'] as num?)?.toInt() ?? 85,
      conditionLabel: json['condition_label']?.toString() ?? 'Khá tốt',
      price: (json['price'] as num?)?.toInt() ?? 0,
      originalPrice: (json['original_price'] as num?)?.toInt(),
      description: json['description']?.toString(),
      imageUrls: images,
      status: json['status']?.toString() ?? 'available',
      rejectReason: json['reject_reason']?.toString(),
      campusLocation: json['campus_location']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      seller: json['seller'] is Map<String, dynamic>
          ? UserModel.fromJson(json['seller'] as Map<String, dynamic>)
          : null,
    );
  }
}
