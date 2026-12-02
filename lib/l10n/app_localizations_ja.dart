// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get tasksTitle => 'タスク (SQLite)';

  @override
  String get policyFormTooltip => '保険申込フォーム';

  @override
  String get designFormTooltip => '設計書作成';

  @override
  String get languageMenuTooltip => '言語を変更';

  @override
  String get newTaskLabel => '新しいタスク';

  @override
  String get addButton => '追加';

  @override
  String get noTasksMessage => 'タスクはまだありません。上に追加してください。';

  @override
  String get companyName => 'ダミー保険会社';

  @override
  String get portalSubtitle => '保険契約ポータル';

  @override
  String get footerContact =>
      'ダミー保険会社 ・ 123 Demo Street, Sample City ・ support@dummyinsurance.example ・ +1 (555) 010-0000';

  @override
  String footerDisclaimer(int year) {
    return '© $year ダミー保険会社 — これはデモ目的のみです。実際の保険会社ではありません。';
  }

  @override
  String get voiceIdleStatus => 'マイクをタップして、契約者と被保険者の情報をお話しください。';

  @override
  String get voiceRecordingStatus => '録音中… もう一度タップすると停止します。';

  @override
  String get voiceRecordedStatus => '録音が完了しました。再生して確認し、文字起こしするか再録音してください。';

  @override
  String get voiceTranscribingStatus => '音声を文字起こし中…';

  @override
  String get voiceTranscribedStatus =>
      '文字起こしが完了しました。内容を確認・編集してからフォームに入力してください。';

  @override
  String get voiceExtractingStatus => 'フォーム項目を抽出中…';

  @override
  String get voiceDoneStatus => '音声入力でフォームが更新されました。保存前にご確認ください。';

  @override
  String get voiceErrorFallback => '問題が発生しました。';

  @override
  String get recordedAudioLabel => '録音された音声';

  @override
  String get reRecordButton => '再録音';

  @override
  String get transcribeButton => '文字起こし';

  @override
  String get transcriptFieldLabel => '文字起こし内容';

  @override
  String get reviewTranscriptHint => '内容を確認・編集してから、フォームに入力してください。';

  @override
  String get extractFieldsButton => 'フォームに入力';

  @override
  String get emptyTranscriptSnackbar => '文字起こし内容が空です。フォームに入力する前にテキストを入力してください。';

  @override
  String get voiceFilledSnackbar => '音声入力でフォームが入力されました。保存前にご確認ください。';

  @override
  String startRecordingError(String error) {
    return '録音を開始できませんでした: $error';
  }

  @override
  String stopRecordingError(String error) {
    return '録音を停止できませんでした: $error';
  }

  @override
  String get policyHolderSectionTitle => '契約者情報';

  @override
  String get insuredPersonSectionTitle => '被保険者情報';

  @override
  String get policyNumberLabel => '契約番号';

  @override
  String get fullNameLabel => '氏名';

  @override
  String get emailLabel => 'メールアドレス';

  @override
  String get phoneNumberLabel => '電話番号';

  @override
  String get addressLabel => '住所';

  @override
  String get dateOfBirthLabel => '生年月日 (YYYY-MM-DD)';

  @override
  String get relationshipLabel => '契約者との関係';

  @override
  String get genderLabel => '性別';

  @override
  String get saveButton => '契約内容を保存';

  @override
  String get policySavedSnackbar => '契約内容を保存しました。';

  @override
  String get savedRecordsSectionTitle => '保存済みの契約';

  @override
  String recordTitle(String name, String number) {
    return '$name — 契約番号 #$number';
  }

  @override
  String insuredSubtitle(String name, String relationship) {
    return '被保険者: $name（$relationship）';
  }

  @override
  String get requiredValidation => '必須項目です';

  @override
  String get invalidEmailValidation => '有効なメールアドレスを入力してください';

  @override
  String get relationshipSelf => '本人';

  @override
  String get relationshipSpouse => '配偶者';

  @override
  String get relationshipChild => '子';

  @override
  String get relationshipParent => '親';

  @override
  String get relationshipOther => 'その他';

  @override
  String get genderMale => '男性';

  @override
  String get genderFemale => '女性';

  @override
  String get genderOther => 'その他';

  @override
  String get designPortalSubtitle => '設計書作成ツール';

  @override
  String get designPageInstructions =>
      '一人の被保険者様に対して複数のご提案プランを設計できます。1つのプランにつき5商品まで同時設計が可能です。';

  @override
  String get proposalPlan1Tab => 'ご提案プラン1';

  @override
  String get addPlanButton => '+ プランを追加';

  @override
  String get addPlanUnsupportedSnackbar => 'このデモでは複数プランの設計には対応していません。';

  @override
  String get policyholderSectionTitle => '契約者様';

  @override
  String get furiganaLabel => 'フリガナ';

  @override
  String get individualOption => '個人';

  @override
  String get corporateOption => '法人';

  @override
  String get employerLabel => '勤務先';

  @override
  String get copyToInsuredButton => '被保険者様にコピー';

  @override
  String get occupationCodeLabel => '職業コード';

  @override
  String get searchButton => '検索';

  @override
  String get occupationCodeSearchUnavailable => 'このデモでは職業コード検索は利用できません。';

  @override
  String get ageLabel => '年齢';

  @override
  String ageValue(int age) {
    return '$age歳';
  }

  @override
  String get ageUnknown => '—';

  @override
  String get productsSectionTitle => '商品';

  @override
  String get addProductButton => '+ 商品を追加';

  @override
  String get maxProductsSnackbar => '1つのプランにつき5商品まで設計できます。';

  @override
  String get removeMainContractSnackbar => '主契約の行は削除できません。';

  @override
  String get productCategoryLabel => '区分';

  @override
  String get categoryMainContract => '主契約';

  @override
  String get categoryRider => '特約';

  @override
  String get productNameLabel => '商品名';

  @override
  String get productTypeLabel => '型';

  @override
  String get insurancePeriodLabel => '保険期間';

  @override
  String get paymentPeriodLabel => '払込期間';

  @override
  String get insuredAmountLabel => '保険金額';

  @override
  String get premiumLabel => '保険料';

  @override
  String get removeProductTooltip => '商品を削除';

  @override
  String get contractDetailsSectionTitle => '契約内容';

  @override
  String get contractDateLabel => '契約予定日';

  @override
  String get contractAgeLabel => '契約年齢';

  @override
  String get optionsSectionTitle => '特約・払込方法';

  @override
  String get businessInsuranceRiderLabel => '事業保険特約';

  @override
  String get annuityRiderLabel => '年金払特約';

  @override
  String get annuityRiderNone => 'なし';

  @override
  String get cciHandlingLabel => 'CCI扱';

  @override
  String get paymentMethodLabel => '払方';

  @override
  String get paymentMethodBankTransfer => '口座振替';

  @override
  String get paymentMethodCreditCard => 'クレジットカード';

  @override
  String get paymentMethodPayroll => '給与天引き';

  @override
  String get prepaymentMethodLabel => '前納方法';

  @override
  String get prepaymentMethodAnnual => '年払';

  @override
  String get prepaymentMethodSemiAnnual => '半年払';

  @override
  String get existingContractCheckTitle => '既契約チェック結果';

  @override
  String get existingContractCheckButton => '既契約チェック';

  @override
  String get existingContractNotRun => '未実施';

  @override
  String existingContractResult(int count) {
    return '$count件 一致（デモチェック）';
  }

  @override
  String get calculatePremiumButton => '保険料計算';

  @override
  String get calculatePremiumNote => 'デモ用の料率です。実際の見積もりではありません。';

  @override
  String get calculatePremiumSnackbar => 'デモ用の料率で保険料を再計算しました。';

  @override
  String get printDesignButton => '設計書印刷';

  @override
  String get printUnavailableSnackbar => 'このデモでは設計書の印刷は利用できません。';

  @override
  String get nextButton => '次へ';

  @override
  String get nextUnavailableSnackbar => 'このデモでは申込手続きは実装されていません。';

  @override
  String get saveDesignButton => '設計内容保存';

  @override
  String get designSavedSnackbar => '設計内容を保存しました。';

  @override
  String get totalPremiumLabel => '合計保険料';

  @override
  String productCountLabel(int count) {
    return '$count件';
  }

  @override
  String get savedDesignsSectionTitle => '保存済みの設計';

  @override
  String designRecordTitle(String name, int count) {
    return '$name — $count件';
  }

  @override
  String designRecordSubtitle(String name, String amount) {
    return '被保険者: $name ・ 合計保険料: $amount';
  }
}
