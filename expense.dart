import 'package:cloud_firestore/cloud_firestore.dart';

const expenseCategories = ['Food', 'Transport', 'Bills', 'Shopping', 'Other'];

class Expense {
  final String? id;
  final String title;
  final double amount;
  final String category;
  final bool isRecurring;
  final String note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.isRecurring,
    this.note = '',
    this.createdAt,
    this.updatedAt,
  });

  // Object -> Map (sent to Firestore).
  // Timestamps are added by the repository using the server time.
  Map<String, dynamic> toMap() => {
        'title': title.trim(),
        'titleLower': title.trim().toLowerCase(),
        'amount': amount,
        'category': category,
        'isRecurring': isRecurring,
        'note': note.trim(),
      };

  // Map (from Firestore) -> Object
  factory Expense.fromMap(Map<String, dynamic> map, String id) => Expense(
        id: id,
        title: map['title'] ?? '',
        amount: (map['amount'] ?? 0).toDouble(),
        category: map['category'] ?? 'Other',
        isRecurring: map['isRecurring'] ?? false,
        note: map['note'] ?? '',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      );
}
