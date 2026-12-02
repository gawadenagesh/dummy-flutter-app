class PolicyRecord {
  final int? id;
  final String policyNumber;
  final String holderName;
  final String holderEmail;
  final String holderPhone;
  final String holderAddress;
  final String holderDob;
  final String insuredName;
  final String insuredRelationship;
  final String insuredDob;
  final String insuredGender;

  const PolicyRecord({
    this.id,
    required this.policyNumber,
    required this.holderName,
    required this.holderEmail,
    required this.holderPhone,
    required this.holderAddress,
    required this.holderDob,
    required this.insuredName,
    required this.insuredRelationship,
    required this.insuredDob,
    required this.insuredGender,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'policy_number': policyNumber,
        'holder_name': holderName,
        'holder_email': holderEmail,
        'holder_phone': holderPhone,
        'holder_address': holderAddress,
        'holder_dob': holderDob,
        'insured_name': insuredName,
        'insured_relationship': insuredRelationship,
        'insured_dob': insuredDob,
        'insured_gender': insuredGender,
      };

  factory PolicyRecord.fromMap(Map<String, Object?> map) => PolicyRecord(
        id: map['id'] as int?,
        policyNumber: map['policy_number'] as String,
        holderName: map['holder_name'] as String,
        holderEmail: map['holder_email'] as String,
        holderPhone: map['holder_phone'] as String,
        holderAddress: map['holder_address'] as String,
        holderDob: map['holder_dob'] as String,
        insuredName: map['insured_name'] as String,
        insuredRelationship: map['insured_relationship'] as String,
        insuredDob: map['insured_dob'] as String,
        insuredGender: map['insured_gender'] as String,
      );
}
