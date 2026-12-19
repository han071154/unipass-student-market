class OrderModel {
  final String id;
  final String textbookId;
  final String buyerId;
  final String sellerId;
  final int amount;
  final int platformFee;
  final int sellerPayout;
  final String paymentMethod;
  final String paymentStatus;
  final String payoutStatus;
  final String? payoutTxCode;
  final String? checkoutUrl;
  final String? qrCode;
  final String orderStatus;
  final String? meetupLocation;
  final DateTime? createdAt;
  final String? textbookTitle;
  final String? textbookImage;
  final String? sellerName;
  final String? sellerBankName;
  final String? sellerBankAccountNumber;
  final String? buyerName;

  OrderModel({
    required this.id,
    required this.textbookId,
    required this.buyerId,
    required this.sellerId,
    required this.amount,
    this.platformFee = 0,
    this.sellerPayout = 0,
    required this.paymentMethod,
    required this.paymentStatus,
    this.payoutStatus = 'none',
    this.payoutTxCode,
    this.checkoutUrl,
    this.qrCode,
    required this.orderStatus,
    this.meetupLocation,
    this.createdAt,
    this.textbookTitle,
    this.textbookImage,
    this.sellerName,
    this.sellerBankName,
    this.sellerBankAccountNumber,
    this.buyerName,
  });

  bool get sellerHasBank =>
      sellerBankName != null &&
      sellerBankName!.isNotEmpty &&
      sellerBankAccountNumber != null &&
      sellerBankAccountNumber!.isNotEmpty;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final textbook = json['textbook'] as Map<String, dynamic>?;
    final seller = json['seller'] as Map<String, dynamic>?;
    final buyer = json['buyer'] as Map<String, dynamic>?;
    final images = textbook?['image_urls'] as List?;

    return OrderModel(
      id: json['id']?.toString() ?? '',
      textbookId: json['textbook_id']?.toString() ?? '',
      buyerId: json['buyer_id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      platformFee: (json['platform_fee'] as num?)?.toInt() ?? 0,
      sellerPayout: (json['seller_payout'] as num?)?.toInt() ?? 0,
      paymentMethod: json['payment_method']?.toString() ?? 'cod',
      paymentStatus: json['payment_status']?.toString() ?? 'pending',
      payoutStatus: json['payout_status']?.toString() ?? 'none',
      payoutTxCode: json['payout_tx_code']?.toString(),
      checkoutUrl: json['checkout_url']?.toString(),
      qrCode: json['qr_code']?.toString(),
      orderStatus: json['order_status']?.toString() ?? 'pending_payment',
      meetupLocation: json['meetup_location']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      textbookTitle: textbook?['title']?.toString(),
      textbookImage:
          (images != null && images.isNotEmpty) ? images.first.toString() : null,
      sellerName: seller?['full_name']?.toString(),
      sellerBankName: seller?['bank_name']?.toString(),
      sellerBankAccountNumber: seller?['bank_account_number']?.toString(),
      buyerName: buyer?['full_name']?.toString(),
    );
  }
}
