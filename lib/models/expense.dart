class Expense {
  final int? id;
  final String name;
  final double amount;
  final String note;
  final String date; // yyyy-MM-dd
  final int? labelId;

  Expense({
    this.id,
    required this.name,
    required this.amount,
    required this.note,
    required this.date,
    this.labelId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'amount': amount,
      'note': note,
      'date': date,
      'labelId': labelId,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String? ?? '',
      date: map['date'] as String,
      labelId: map['labelId'] as int?,
    );
  }
}