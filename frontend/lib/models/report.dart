import 'receipt.dart';

class Report {
  final int id;
  final String title;
  final String status;
  final double totalAmount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Receipt> receipts;

  Report({
    required this.id,
    required this.title,
    this.status = 'draft',
    this.totalAmount = 0.0,
    required this.createdAt,
    required this.updatedAt,
    this.receipts = const [],
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'],
      title: json['title'] ?? '',
      status: json['status'] ?? 'draft',
      totalAmount: (json['total_amount'] ?? 0.0).toDouble(),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      receipts: (json['receipts'] as List<dynamic>?)
              ?.map((r) => Receipt.fromJson(r))
              .toList() ??
          [],
    );
  }
}
