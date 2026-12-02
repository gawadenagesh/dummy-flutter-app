import 'dart:convert';

import 'design_product_row.dart';

/// A saved proposal plan from the policy design screen.
class DesignRecord {
  final int? id;
  final String contractorName;
  final String contractorFurigana;
  final String contractorType;
  final String employer;
  final String insuredName;
  final String insuredFurigana;
  final String insuredGender;
  final String insuredDob;
  final String occupationCode;
  final String contractDate;
  final bool businessInsuranceRider;
  final String annuityRider;
  final bool cciHandling;
  final String paymentMethod;
  final String prepaymentMethod;
  final List<DesignProductRow> products;

  const DesignRecord({
    this.id,
    required this.contractorName,
    required this.contractorFurigana,
    required this.contractorType,
    required this.employer,
    required this.insuredName,
    required this.insuredFurigana,
    required this.insuredGender,
    required this.insuredDob,
    required this.occupationCode,
    required this.contractDate,
    required this.businessInsuranceRider,
    required this.annuityRider,
    required this.cciHandling,
    required this.paymentMethod,
    required this.prepaymentMethod,
    required this.products,
  });

  double get totalPremium => products.fold(0.0, (sum, p) => sum + p.premium);

  Map<String, Object?> toMap() => {
    'id': id,
    'contractor_name': contractorName,
    'contractor_furigana': contractorFurigana,
    'contractor_type': contractorType,
    'employer': employer,
    'insured_name': insuredName,
    'insured_furigana': insuredFurigana,
    'insured_gender': insuredGender,
    'insured_dob': insuredDob,
    'occupation_code': occupationCode,
    'contract_date': contractDate,
    'business_insurance_rider': businessInsuranceRider ? 1 : 0,
    'annuity_rider': annuityRider,
    'cci_handling': cciHandling ? 1 : 0,
    'payment_method': paymentMethod,
    'prepayment_method': prepaymentMethod,
    'products_json': jsonEncode(products.map((p) => p.toJson()).toList()),
  };

  factory DesignRecord.fromMap(Map<String, Object?> map) => DesignRecord(
    id: map['id'] as int?,
    contractorName: map['contractor_name'] as String,
    contractorFurigana: map['contractor_furigana'] as String,
    contractorType: map['contractor_type'] as String,
    employer: map['employer'] as String,
    insuredName: map['insured_name'] as String,
    insuredFurigana: map['insured_furigana'] as String,
    insuredGender: map['insured_gender'] as String,
    insuredDob: map['insured_dob'] as String,
    occupationCode: map['occupation_code'] as String,
    contractDate: map['contract_date'] as String,
    businessInsuranceRider: (map['business_insurance_rider'] as int) == 1,
    annuityRider: map['annuity_rider'] as String,
    cciHandling: (map['cci_handling'] as int) == 1,
    paymentMethod: map['payment_method'] as String,
    prepaymentMethod: map['prepayment_method'] as String,
    products: (jsonDecode(map['products_json'] as String) as List)
        .map(
          (e) => DesignProductRow.fromJson((e as Map).cast<String, Object?>()),
        )
        .toList(),
  );
}
