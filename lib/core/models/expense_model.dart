class ExpenseModel {
  String name;
  double amount;
  ExpenseModel({
    required this.name,
    required this.amount,
  });
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'amount': amount,
    };
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(name: map['name'], amount: map['amount'].toDouble());
  }
}
