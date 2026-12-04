class MonthlyStatPoint {
  const MonthlyStatPoint({
    required this.month,
    required this.inOrders,
    required this.outOrders,
    required this.inUnits,
    required this.outUnits,
    required this.inValue,
    required this.outValue,
  });

  factory MonthlyStatPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyStatPoint(
      month: json['month']?.toString() ?? '',
      inOrders: (json['inOrders'] as num?)?.toInt() ?? 0,
      outOrders: (json['outOrders'] as num?)?.toInt() ?? 0,
      inUnits: (json['inUnits'] as num?)?.toInt() ?? 0,
      outUnits: (json['outUnits'] as num?)?.toInt() ?? 0,
      inValue: (json['inValue'] as num?)?.toDouble() ?? 0,
      outValue: (json['outValue'] as num?)?.toDouble() ?? 0,
    );
  }

  final String month;
  final int inOrders;
  final int outOrders;
  final int inUnits;
  final int outUnits;
  final double inValue;
  final double outValue;

  String get shortLabel {
    final parts = month.split('-');
    if (parts.length != 2) return month;
    final m = int.tryParse(parts[1]);
    final y = parts[0].length >= 4 ? parts[0].substring(2) : parts[0];
    return m == null ? month : 'T$m/$y';
  }
}

class MonthlyStats {
  const MonthlyStats({required this.months, required this.items});

  factory MonthlyStats.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) =>
                    MonthlyStatPoint.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : const <MonthlyStatPoint>[];

    return MonthlyStats(
      months: (json['months'] as num?)?.toInt() ?? items.length,
      items: items,
    );
  }

  final int months;
  final List<MonthlyStatPoint> items;
}
