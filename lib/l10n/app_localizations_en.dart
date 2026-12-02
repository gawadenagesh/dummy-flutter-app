// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tasksTitle => 'Tasks (SQLite)';

  @override
  String get policyFormTooltip => 'Insurance Policy Form';

  @override
  String get designFormTooltip => 'Policy Design / Quotation';

  @override
  String get languageMenuTooltip => 'Change language';

  @override
  String get newTaskLabel => 'New task';

  @override
  String get addButton => 'Add';

  @override
  String get noTasksMessage => 'No tasks yet. Add one above.';

  @override
  String get companyName => 'Dummy Insurance Co.';

  @override
  String get portalSubtitle => 'Policy Enrollment Portal';

  @override
  String get footerContact =>
      'Dummy Insurance Co. · 123 Demo Street, Sample City · support@dummyinsurance.example · +1 (555) 010-0000';

  @override
  String footerDisclaimer(int year) {
    return '© $year Dummy Insurance Co. — For demo purposes only. Not a real insurer.';
  }

  @override
  String get voiceIdleStatus =>
      'Tap the mic and describe the policy holder and insured person.';

  @override
  String get voiceRecordingStatus => 'Recording… tap again to stop.';

  @override
  String get voiceRecordedStatus =>
      'Recording captured. Play it back, then transcribe or re-record.';

  @override
  String get voiceTranscribingStatus => 'Transcribing audio…';

  @override
  String get voiceTranscribedStatus =>
      'Transcript ready. Review and edit it below, then fill the form.';

  @override
  String get voiceExtractingStatus => 'Extracting form fields…';

  @override
  String get voiceDoneStatus =>
      'Fields updated from voice input. Please review them below.';

  @override
  String get voiceErrorFallback => 'Something went wrong.';

  @override
  String get recordedAudioLabel => 'Recorded audio';

  @override
  String get reRecordButton => 'Re-record';

  @override
  String get transcribeButton => 'Transcribe';

  @override
  String get transcriptFieldLabel => 'Transcript';

  @override
  String get reviewTranscriptHint =>
      'Review and edit the transcript, then fill the form.';

  @override
  String get extractFieldsButton => 'Fill Form';

  @override
  String get emptyTranscriptSnackbar =>
      'The transcript is empty. Add some text before filling the form.';

  @override
  String get voiceFilledSnackbar =>
      'Form filled from voice input. Please review before saving.';

  @override
  String startRecordingError(String error) {
    return 'Could not start recording: $error';
  }

  @override
  String stopRecordingError(String error) {
    return 'Could not stop recording: $error';
  }

  @override
  String get policyHolderSectionTitle => 'Policy Holder Details';

  @override
  String get insuredPersonSectionTitle => 'Insured Person Details';

  @override
  String get policyNumberLabel => 'Policy Number';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get emailLabel => 'Email';

  @override
  String get phoneNumberLabel => 'Phone Number';

  @override
  String get addressLabel => 'Address';

  @override
  String get dateOfBirthLabel => 'Date of Birth (YYYY-MM-DD)';

  @override
  String get relationshipLabel => 'Relationship to Policy Holder';

  @override
  String get genderLabel => 'Gender';

  @override
  String get saveButton => 'Save Policy Details';

  @override
  String get policySavedSnackbar => 'Policy details saved.';

  @override
  String get savedRecordsSectionTitle => 'Saved Records';

  @override
  String recordTitle(String name, String number) {
    return '$name — Policy #$number';
  }

  @override
  String insuredSubtitle(String name, String relationship) {
    return 'Insured: $name ($relationship)';
  }

  @override
  String get requiredValidation => 'Required';

  @override
  String get invalidEmailValidation => 'Enter a valid email';

  @override
  String get relationshipSelf => 'Self';

  @override
  String get relationshipSpouse => 'Spouse';

  @override
  String get relationshipChild => 'Child';

  @override
  String get relationshipParent => 'Parent';

  @override
  String get relationshipOther => 'Other';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderOther => 'Other';

  @override
  String get designPortalSubtitle => 'Proposal Plan Designer';

  @override
  String get designPageInstructions =>
      'You can design multiple proposal plans for one insured person. Each plan supports up to 5 products.';

  @override
  String get proposalPlan1Tab => 'Proposal Plan 1';

  @override
  String get addPlanButton => '+ Add Plan';

  @override
  String get addPlanUnsupportedSnackbar =>
      'Multiple proposal plans aren\'t supported in this demo yet.';

  @override
  String get policyholderSectionTitle => 'Policyholder';

  @override
  String get furiganaLabel => 'Furigana';

  @override
  String get individualOption => 'Individual';

  @override
  String get corporateOption => 'Corporate';

  @override
  String get employerLabel => 'Employer';

  @override
  String get copyToInsuredButton => 'Copy to insured person';

  @override
  String get occupationCodeLabel => 'Occupation Code';

  @override
  String get searchButton => 'Search';

  @override
  String get occupationCodeSearchUnavailable =>
      'Occupation code lookup isn\'t available in this demo.';

  @override
  String get ageLabel => 'Age';

  @override
  String ageValue(int age) {
    return '$age yrs';
  }

  @override
  String get ageUnknown => '—';

  @override
  String get productsSectionTitle => 'Products';

  @override
  String get addProductButton => '+ Add Product';

  @override
  String get maxProductsSnackbar => 'A plan supports up to 5 products.';

  @override
  String get removeMainContractSnackbar =>
      'The main contract row can\'t be removed.';

  @override
  String get productCategoryLabel => 'Category';

  @override
  String get categoryMainContract => 'Main Contract';

  @override
  String get categoryRider => 'Rider';

  @override
  String get productNameLabel => 'Product Name';

  @override
  String get productTypeLabel => 'Type';

  @override
  String get insurancePeriodLabel => 'Insurance Period';

  @override
  String get paymentPeriodLabel => 'Payment Period';

  @override
  String get insuredAmountLabel => 'Insured Amount';

  @override
  String get premiumLabel => 'Premium';

  @override
  String get removeProductTooltip => 'Remove product';

  @override
  String get contractDetailsSectionTitle => 'Contract Details';

  @override
  String get contractDateLabel => 'Contract Scheduled Date';

  @override
  String get contractAgeLabel => 'Contract Age';

  @override
  String get optionsSectionTitle => 'Riders & Payment Options';

  @override
  String get businessInsuranceRiderLabel => 'Business Insurance Rider';

  @override
  String get annuityRiderLabel => 'Annuity Payment Rider';

  @override
  String get annuityRiderNone => 'None';

  @override
  String get cciHandlingLabel => 'CCI Handling';

  @override
  String get paymentMethodLabel => 'Payment Method';

  @override
  String get paymentMethodBankTransfer => 'Bank Transfer';

  @override
  String get paymentMethodCreditCard => 'Credit Card';

  @override
  String get paymentMethodPayroll => 'Payroll Deduction';

  @override
  String get prepaymentMethodLabel => 'Prepayment Method';

  @override
  String get prepaymentMethodAnnual => 'Annual';

  @override
  String get prepaymentMethodSemiAnnual => 'Semi-Annual';

  @override
  String get existingContractCheckTitle => 'Existing Contract Check';

  @override
  String get existingContractCheckButton => 'Check Existing Contract';

  @override
  String get existingContractNotRun => 'Not yet run';

  @override
  String existingContractResult(int count) {
    return '$count match(es) found (demo check)';
  }

  @override
  String get calculatePremiumButton => 'Calculate Premium';

  @override
  String get calculatePremiumNote => 'Demo rates — not an actual quote.';

  @override
  String get calculatePremiumSnackbar =>
      'Premiums recalculated using demo rates.';

  @override
  String get printDesignButton => 'Print Design Document';

  @override
  String get printUnavailableSnackbar =>
      'Design document printing isn\'t available in this demo.';

  @override
  String get nextButton => 'Next';

  @override
  String get nextUnavailableSnackbar =>
      'The application flow isn\'t implemented in this demo.';

  @override
  String get saveDesignButton => 'Save Design';

  @override
  String get designSavedSnackbar => 'Design saved.';

  @override
  String get totalPremiumLabel => 'Total Premium';

  @override
  String productCountLabel(int count) {
    return '$count product(s)';
  }

  @override
  String get savedDesignsSectionTitle => 'Saved Designs';

  @override
  String designRecordTitle(String name, int count) {
    return '$name — $count product(s)';
  }

  @override
  String designRecordSubtitle(String name, String amount) {
    return 'Insured: $name · Total Premium: $amount';
  }
}
