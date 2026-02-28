class Receipt {
  final int id;
  final String? receiptId; // formatted as RCPxxx
  final int? reportId;
  final String imagePath;
  final String? merchant;
  final double? amount;
  final String currency;
  final String? date;
  final String category;
  final String? description;
  final String paymentMethod;
  final String status; // Pending, Approved, Reimbursed
  final String? itemsJson;
  final String? ocrEngine;
  final double ocrConfidence;
  final String? ocrRawText;
  final DateTime createdAt;
  final bool edited;
  final bool needsApproval;
  final String? dailyLimitWarning;

  Receipt({
    required this.id,
    this.receiptId,
    this.reportId,
    required this.imagePath,
    this.merchant,
    this.amount,
    this.currency = 'AED',
    this.date,
    this.category = 'Other',
    this.description,
    this.paymentMethod = 'Cash',
    this.status = 'Pending',
    this.itemsJson,
    this.ocrEngine,
    this.ocrConfidence = 0.0,
    this.ocrRawText,
    required this.createdAt,
    this.edited = false,
    this.needsApproval = false,
    this.dailyLimitWarning,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      id: json['id'],
      receiptId: json['receipt_id'],
      reportId: json['report_id'],
      imagePath: json['image_path'] ?? '',
      merchant: json['merchant'],
      amount: json['amount']?.toDouble(),
      currency: json['currency'] ?? 'AED',
      date: json['date'],
      category: json['category'] ?? 'Other',
      description: json['description'],
      paymentMethod: json['payment_method'] ?? 'Cash',
      status: json['status'] ?? 'Pending',
      itemsJson: json['items_json'],
      ocrEngine: json['ocr_engine'],
      ocrConfidence: (json['ocr_confidence'] ?? 0.0).toDouble(),
      ocrRawText: json['ocr_raw_text'],
      createdAt: DateTime.parse(json['created_at']),
      edited: json['edited'] ?? false,
      needsApproval: json['needs_approval'] ?? false,
      dailyLimitWarning: json['daily_limit_warning'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'merchant': merchant,
      'amount': amount,
      'currency': currency,
      'date': date,
      'category': category,
      'description': description,
      'payment_method': paymentMethod,
      'status': status,
      'report_id': reportId,
    };
  }
}
