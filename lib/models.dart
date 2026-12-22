enum Category {
  ps5Controller('PS5 controller'),
  ps4Controller('PS4 controller'),
  xboxController('Xbox controller'),
  otherController('Other controller'),
  console('Console'),
  other('Something else');

  const Category(this.label);
  final String label;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _encodeDate(DateTime d) =>
    dateOnly(d).toIso8601String().substring(0, 10);

/// A part or other cost that belongs to one trade.
class Expense {
  const Expense({required this.id, required this.name, required this.cents});

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
    id: j['id'] as String,
    name: j['name'] as String,
    cents: j['cents'] as int,
  );

  final String id;
  final String name;
  final int cents;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'cents': cents};
}

class Sale {
  Sale({required this.cents, required DateTime soldOn})
    : soldOn = dateOnly(soldOn);

  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
    cents: j['cents'] as int,
    soldOn: DateTime.parse(j['soldOn'] as String),
  );

  final int cents;

  final DateTime soldOn;

  Map<String, dynamic> toJson() => {
    'cents': cents,
    'soldOn': _encodeDate(soldOn),
  };
}

/// One item from buying it to selling it.
class Trade {
  Trade({
    required this.id,
    required this.name,
    required this.category,
    required this.buyCents,
    required DateTime boughtOn,
    this.note = '',
    this.expenses = const [],
    this.sale,
  }) : boughtOn = dateOnly(boughtOn);

  factory Trade.fromJson(Map<String, dynamic> j) => Trade(
    id: j['id'] as String,
    name: j['name'] as String,
    category: Category.values.asNameMap()[j['category']] ?? Category.other,
    buyCents: j['buyCents'] as int,
    boughtOn: DateTime.parse(j['boughtOn'] as String),
    note: j['note'] as String? ?? '',
    expenses: [
      for (final e in j['expenses'] as List)
        Expense.fromJson(e as Map<String, dynamic>),
    ],
    sale: j['sale'] == null
        ? null
        : Sale.fromJson(j['sale'] as Map<String, dynamic>),
  );

  final String id;
  final String name;
  final Category category;
  final int buyCents;
  final DateTime boughtOn;
  final String note;
  final List<Expense> expenses;
  final Sale? sale;

  bool get isSold => sale != null;
  int get partsCents => expenses.fold(0, (sum, e) => sum + e.cents);

  /// What was paid for the item plus its parts.
  int get costCents => buyCents + partsCents;

  int? get profitCents => sale == null ? null : sale!.cents - costCents;

  int? get daysToSell => sale == null
      ? null
      : DateTime.utc(sale!.soldOn.year, sale!.soldOn.month, sale!.soldOn.day)
            .difference(
              DateTime.utc(boughtOn.year, boughtOn.month, boughtOn.day),
            )
            .inDays;

  Trade copyWith({
    String? name,
    Category? category,
    int? buyCents,
    DateTime? boughtOn,
    String? note,
    List<Expense>? expenses,
    Sale? Function()? sale,
  }) => Trade(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    buyCents: buyCents ?? this.buyCents,
    boughtOn: boughtOn ?? this.boughtOn,
    note: note ?? this.note,
    expenses: expenses ?? this.expenses,
    sale: sale == null ? this.sale : sale(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    'buyCents': buyCents,
    'boughtOn': _encodeDate(boughtOn),
    'note': note,
    'expenses': [for (final e in expenses) e.toJson()],
    'sale': sale?.toJson(),
  };
}
