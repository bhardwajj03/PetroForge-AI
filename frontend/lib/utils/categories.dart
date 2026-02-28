import 'package:flutter/material.dart';

class Categories {
  static const List<String> all = [
    'Meals & Entertainment',
    'Transportation',
    'Travel',
    'Accommodation',
    'Office Supplies',
    'Communication',
    'Other',
  ];

  static Color colorFor(String category) {
    switch (category) {
      case 'Meals & Entertainment':
        return Colors.orange;
      case 'Transportation':
        return Colors.blue;
      case 'Travel':
        return Colors.teal;
      case 'Accommodation':
        return Colors.indigo;
      case 'Office Supplies':
        return Colors.purple;
      case 'Communication':
        return Colors.cyan;
      case 'Other':
        return Colors.brown;
      default:
        return Colors.blueGrey;
    }
  }

  static IconData iconFor(String category) {
    switch (category) {
      case 'Meals & Entertainment':
        return Icons.restaurant;
      case 'Transportation':
        return Icons.directions_car;
      case 'Travel':
        return Icons.flight;
      case 'Accommodation':
        return Icons.hotel;
      case 'Office Supplies':
        return Icons.business_center;
      case 'Communication':
        return Icons.phone;
      case 'Other':
        return Icons.category;
      default:
        return Icons.receipt_long;
    }
  }
}

class PaymentMethods {
  static const List<String> all = [
    'Cash',
    'Visa',
    'Mastercard',
    'Amex',
    'Direct Debit',
    'Apple Pay',
  ];
}

class ReceiptStatuses {
  static const List<String> all = [
    'Pending',
    'Approved',
    'Reimbursed',
  ];

  static Color colorFor(String status) {
    switch (status) {
      case 'Pending':
        return Colors.orange;
      case 'Approved':
        return Colors.green;
      case 'Reimbursed':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }
}
