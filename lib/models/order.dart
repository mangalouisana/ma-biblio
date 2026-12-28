import 'cart_item.dart';

class Order {
  final int id;
  final List<CartItem> items;
  final double totalAmount;
  final String status; // 'pending' | 'paid' | 'shipped'
  final String? paymentIntentId;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.status,
    this.paymentIntentId,
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawDate = json['created_at'] ?? json['createdAt'];
    return Order(
      id: (json['id'] as num?)?.toInt() ?? 0,
      items: const [],
      totalAmount:
          (json['total_amount'] ?? json['totalAmount'] as num?)?.toDouble() ??
          0.0,
      status: (json['status'] ?? 'pending').toString(),
      paymentIntentId: (json['payment_intent_id'] ?? json['paymentIntentId'])
          ?.toString(),
      createdAt: rawDate != null
          ? DateTime.tryParse(rawDate.toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
