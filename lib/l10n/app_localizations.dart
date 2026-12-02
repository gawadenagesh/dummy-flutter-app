import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks (SQLite)'**
  String get tasksTitle;

  /// No description provided for @policyFormTooltip.
  ///
  /// In en, this message translates to:
  /// **'Insurance Policy Form'**
  String get policyFormTooltip;

  /// No description provided for @designFormTooltip.
  ///
  /// In en, this message translates to:
  /// **'Policy Design / Quotation'**
  String get designFormTooltip;

  /// No description provided for @languageMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get languageMenuTooltip;

  /// No description provided for @newTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTaskLabel;

  /// No description provided for @addButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addButton;

  /// No description provided for @noTasksMessage.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet. Add one above.'**
  String get noTasksMessage;

  /// No description provided for @companyName.
  ///
  /// In en, this message translates to:
  /// **'Dummy Insurance Co.'**
  String get companyName;

  /// No description provided for @portalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Policy Enrollment Portal'**
  String get portalSubtitle;

  /// No description provided for @footerContact.
  ///
  /// In en, this message translates to:
  /// **'Dummy Insurance Co. · 123 Demo Street, Sample City · support@dummyinsurance.example · +1 (555) 010-0000'**
  String get footerContact;

  /// No description provided for @footerDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'© {year} Dummy Insurance Co. — For demo purposes only. Not a real insurer.'**
  String footerDisclaimer(int year);

  /// No description provided for @voiceIdleStatus.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and describe the policy holder and insured person.'**
  String get voiceIdleStatus;

  /// No description provided for @voiceRecordingStatus.
  ///
  /// In en, this message translates to:
  /// **'Recording… tap again to stop.'**
  String get voiceRecordingStatus;

  /// No description provided for @voiceRecordedStatus.
  ///
  /// In en, this message translates to:
  /// **'Recording captured. Play it back, then transcribe or re-record.'**
  String get voiceRecordedStatus;

  /// No description provided for @voiceTranscribingStatus.
  ///
  /// In en, this message translates to:
  /// **'Transcribing audio…'**
  String get voiceTranscribingStatus;

  /// No description provided for @voiceTranscribedStatus.
  ///
  /// In en, this message translates to:
  /// **'Transcript ready. Review and edit it below, then fill the form.'**
  String get voiceTranscribedStatus;

  /// No description provided for @voiceExtractingStatus.
  ///
  /// In en, this message translates to:
  /// **'Extracting form fields…'**
  String get voiceExtractingStatus;

  /// No description provided for @voiceDoneStatus.
  ///
  /// In en, this message translates to:
  /// **'Fields updated from voice input. Please review them below.'**
  String get voiceDoneStatus;

  /// No description provided for @voiceErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get voiceErrorFallback;

  /// No description provided for @recordedAudioLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded audio'**
  String get recordedAudioLabel;

  /// No description provided for @reRecordButton.
  ///
  /// In en, this message translates to:
  /// **'Re-record'**
  String get reRecordButton;

  /// No description provided for @transcribeButton.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get transcribeButton;

  /// No description provided for @transcriptFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get transcriptFieldLabel;

  /// No description provided for @reviewTranscriptHint.
  ///
  /// In en, this message translates to:
  /// **'Review and edit the transcript, then fill the form.'**
  String get reviewTranscriptHint;

  /// No description provided for @extractFieldsButton.
  ///
  /// In en, this message translates to:
  /// **'Fill Form'**
  String get extractFieldsButton;

  /// No description provided for @emptyTranscriptSnackbar.
  ///
  /// In en, this message translates to:
  /// **'The transcript is empty. Add some text before filling the form.'**
  String get emptyTranscriptSnackbar;

  /// No description provided for @voiceFilledSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Form filled from voice input. Please review before saving.'**
  String get voiceFilledSnackbar;

  /// No description provided for @startRecordingError.
  ///
  /// In en, this message translates to:
  /// **'Could not start recording: {error}'**
  String startRecordingError(String error);

  /// No description provided for @stopRecordingError.
  ///
  /// In en, this message translates to:
  /// **'Could not stop recording: {error}'**
  String stopRecordingError(String error);

  /// No description provided for @policyHolderSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Policy Holder Details'**
  String get policyHolderSectionTitle;

  /// No description provided for @insuredPersonSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Insured Person Details'**
  String get insuredPersonSectionTitle;

  /// No description provided for @policyNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Policy Number'**
  String get policyNumberLabel;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumberLabel;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// No description provided for @dateOfBirthLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth (YYYY-MM-DD)'**
  String get dateOfBirthLabel;

  /// No description provided for @relationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Relationship to Policy Holder'**
  String get relationshipLabel;

  /// No description provided for @genderLabel.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get genderLabel;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save Policy Details'**
  String get saveButton;

  /// No description provided for @policySavedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Policy details saved.'**
  String get policySavedSnackbar;

  /// No description provided for @savedRecordsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved Records'**
  String get savedRecordsSectionTitle;

  /// No description provided for @recordTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} — Policy #{number}'**
  String recordTitle(String name, String number);

  /// No description provided for @insuredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Insured: {name} ({relationship})'**
  String insuredSubtitle(String name, String relationship);

  /// No description provided for @requiredValidation.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredValidation;

  /// No description provided for @invalidEmailValidation.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmailValidation;

  /// No description provided for @relationshipSelf.
  ///
  /// In en, this message translates to:
  /// **'Self'**
  String get relationshipSelf;

  /// No description provided for @relationshipSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relationshipSpouse;

  /// No description provided for @relationshipChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get relationshipChild;

  /// No description provided for @relationshipParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get relationshipParent;

  /// No description provided for @relationshipOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relationshipOther;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @designPortalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Proposal Plan Designer'**
  String get designPortalSubtitle;

  /// No description provided for @designPageInstructions.
  ///
  /// In en, this message translates to:
  /// **'You can design multiple proposal plans for one insured person. Each plan supports up to 5 products.'**
  String get designPageInstructions;

  /// No description provided for @proposalPlan1Tab.
  ///
  /// In en, this message translates to:
  /// **'Proposal Plan 1'**
  String get proposalPlan1Tab;

  /// No description provided for @addPlanButton.
  ///
  /// In en, this message translates to:
  /// **'+ Add Plan'**
  String get addPlanButton;

  /// No description provided for @addPlanUnsupportedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Multiple proposal plans aren\'t supported in this demo yet.'**
  String get addPlanUnsupportedSnackbar;

  /// No description provided for @policyholderSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Policyholder'**
  String get policyholderSectionTitle;

  /// No description provided for @furiganaLabel.
  ///
  /// In en, this message translates to:
  /// **'Furigana'**
  String get furiganaLabel;

  /// No description provided for @individualOption.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get individualOption;

  /// No description provided for @corporateOption.
  ///
  /// In en, this message translates to:
  /// **'Corporate'**
  String get corporateOption;

  /// No description provided for @employerLabel.
  ///
  /// In en, this message translates to:
  /// **'Employer'**
  String get employerLabel;

  /// No description provided for @copyToInsuredButton.
  ///
  /// In en, this message translates to:
  /// **'Copy to insured person'**
  String get copyToInsuredButton;

  /// No description provided for @occupationCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Occupation Code'**
  String get occupationCodeLabel;

  /// No description provided for @searchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchButton;

  /// No description provided for @occupationCodeSearchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Occupation code lookup isn\'t available in this demo.'**
  String get occupationCodeSearchUnavailable;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// No description provided for @ageValue.
  ///
  /// In en, this message translates to:
  /// **'{age} yrs'**
  String ageValue(int age);

  /// No description provided for @ageUnknown.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get ageUnknown;

  /// No description provided for @productsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get productsSectionTitle;

  /// No description provided for @addProductButton.
  ///
  /// In en, this message translates to:
  /// **'+ Add Product'**
  String get addProductButton;

  /// No description provided for @maxProductsSnackbar.
  ///
  /// In en, this message translates to:
  /// **'A plan supports up to 5 products.'**
  String get maxProductsSnackbar;

  /// No description provided for @removeMainContractSnackbar.
  ///
  /// In en, this message translates to:
  /// **'The main contract row can\'t be removed.'**
  String get removeMainContractSnackbar;

  /// No description provided for @productCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get productCategoryLabel;

  /// No description provided for @categoryMainContract.
  ///
  /// In en, this message translates to:
  /// **'Main Contract'**
  String get categoryMainContract;

  /// No description provided for @categoryRider.
  ///
  /// In en, this message translates to:
  /// **'Rider'**
  String get categoryRider;

  /// No description provided for @productNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Product Name'**
  String get productNameLabel;

  /// No description provided for @productTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get productTypeLabel;

  /// No description provided for @insurancePeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Insurance Period'**
  String get insurancePeriodLabel;

  /// No description provided for @paymentPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Period'**
  String get paymentPeriodLabel;

  /// No description provided for @insuredAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Insured Amount'**
  String get insuredAmountLabel;

  /// No description provided for @premiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premiumLabel;

  /// No description provided for @removeProductTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove product'**
  String get removeProductTooltip;

  /// No description provided for @contractDetailsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Contract Details'**
  String get contractDetailsSectionTitle;

  /// No description provided for @contractDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Contract Scheduled Date'**
  String get contractDateLabel;

  /// No description provided for @contractAgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Contract Age'**
  String get contractAgeLabel;

  /// No description provided for @optionsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Riders & Payment Options'**
  String get optionsSectionTitle;

  /// No description provided for @businessInsuranceRiderLabel.
  ///
  /// In en, this message translates to:
  /// **'Business Insurance Rider'**
  String get businessInsuranceRiderLabel;

  /// No description provided for @annuityRiderLabel.
  ///
  /// In en, this message translates to:
  /// **'Annuity Payment Rider'**
  String get annuityRiderLabel;

  /// No description provided for @annuityRiderNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get annuityRiderNone;

  /// No description provided for @cciHandlingLabel.
  ///
  /// In en, this message translates to:
  /// **'CCI Handling'**
  String get cciHandlingLabel;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get paymentMethodLabel;

  /// No description provided for @paymentMethodBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer'**
  String get paymentMethodBankTransfer;

  /// No description provided for @paymentMethodCreditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get paymentMethodCreditCard;

  /// No description provided for @paymentMethodPayroll.
  ///
  /// In en, this message translates to:
  /// **'Payroll Deduction'**
  String get paymentMethodPayroll;

  /// No description provided for @prepaymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Prepayment Method'**
  String get prepaymentMethodLabel;

  /// No description provided for @prepaymentMethodAnnual.
  ///
  /// In en, this message translates to:
  /// **'Annual'**
  String get prepaymentMethodAnnual;

  /// No description provided for @prepaymentMethodSemiAnnual.
  ///
  /// In en, this message translates to:
  /// **'Semi-Annual'**
  String get prepaymentMethodSemiAnnual;

  /// No description provided for @existingContractCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Contract Check'**
  String get existingContractCheckTitle;

  /// No description provided for @existingContractCheckButton.
  ///
  /// In en, this message translates to:
  /// **'Check Existing Contract'**
  String get existingContractCheckButton;

  /// No description provided for @existingContractNotRun.
  ///
  /// In en, this message translates to:
  /// **'Not yet run'**
  String get existingContractNotRun;

  /// No description provided for @existingContractResult.
  ///
  /// In en, this message translates to:
  /// **'{count} match(es) found (demo check)'**
  String existingContractResult(int count);

  /// No description provided for @calculatePremiumButton.
  ///
  /// In en, this message translates to:
  /// **'Calculate Premium'**
  String get calculatePremiumButton;

  /// No description provided for @calculatePremiumNote.
  ///
  /// In en, this message translates to:
  /// **'Demo rates — not an actual quote.'**
  String get calculatePremiumNote;

  /// No description provided for @calculatePremiumSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Premiums recalculated using demo rates.'**
  String get calculatePremiumSnackbar;

  /// No description provided for @printDesignButton.
  ///
  /// In en, this message translates to:
  /// **'Print Design Document'**
  String get printDesignButton;

  /// No description provided for @printUnavailableSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Design document printing isn\'t available in this demo.'**
  String get printUnavailableSnackbar;

  /// No description provided for @nextButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextButton;

  /// No description provided for @nextUnavailableSnackbar.
  ///
  /// In en, this message translates to:
  /// **'The application flow isn\'t implemented in this demo.'**
  String get nextUnavailableSnackbar;

  /// No description provided for @saveDesignButton.
  ///
  /// In en, this message translates to:
  /// **'Save Design'**
  String get saveDesignButton;

  /// No description provided for @designSavedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Design saved.'**
  String get designSavedSnackbar;

  /// No description provided for @totalPremiumLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Premium'**
  String get totalPremiumLabel;

  /// No description provided for @productCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} product(s)'**
  String productCountLabel(int count);

  /// No description provided for @savedDesignsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved Designs'**
  String get savedDesignsSectionTitle;

  /// No description provided for @designRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} — {count} product(s)'**
  String designRecordTitle(String name, int count);

  /// No description provided for @designRecordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Insured: {name} · Total Premium: {amount}'**
  String designRecordSubtitle(String name, String amount);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
