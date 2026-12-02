/// One row of the product table on the policy design screen — either the
/// main contract or a rider attached to it.
class DesignProductRow {
  final String category;
  final String productName;
  final String type;
  final String insurancePeriod;
  final String paymentPeriod;
  final double insuredAmount;
  final double premium;

  const DesignProductRow({
    this.category = 'Main Contract',
    this.productName = '',
    this.type = '',
    this.insurancePeriod = '',
    this.paymentPeriod = '',
    this.insuredAmount = 0,
    this.premium = 0,
  });

  Map<String, Object?> toJson() => {
    'category': category,
    'productName': productName,
    'type': type,
    'insurancePeriod': insurancePeriod,
    'paymentPeriod': paymentPeriod,
    'insuredAmount': insuredAmount,
    'premium': premium,
  };

  factory DesignProductRow.fromJson(Map<String, Object?> json) =>
      DesignProductRow(
        category: json['category'] as String? ?? 'Main Contract',
        productName: json['productName'] as String? ?? '',
        type: json['type'] as String? ?? '',
        insurancePeriod: json['insurancePeriod'] as String? ?? '',
        paymentPeriod: json['paymentPeriod'] as String? ?? '',
        insuredAmount: (json['insuredAmount'] as num?)?.toDouble() ?? 0,
        premium: (json['premium'] as num?)?.toDouble() ?? 0,
      );
}
