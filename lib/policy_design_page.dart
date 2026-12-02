import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'audio_recorder_service.dart';
import 'design_product_row.dart';
import 'design_record.dart';
import 'design_repository.dart';
import 'l10n/app_localizations.dart';
import 'policy_extraction_service.dart';
import 'portal_chrome.dart';
import 'whisper_transcription_service.dart';

const _designInstructions = '''
You extract insurance plan design data from a spoken transcript. The
transcript may be in English, Japanese, or a mix of both.

Return ONLY a JSON object with exactly these keys (use null for anything not
mentioned in the transcript):
- contractorName (string or null): the policyholder's full name, in the same language/script it was spoken
- contractorFurigana (string or null): the policyholder's name reading, in katakana, if spoken
- contractorType (string or null): normalize to exactly one of "Individual", "Corporate"
- employer (string or null)
- insuredName (string or null): the insured person's full name, in the same language/script it was spoken
- insuredFurigana (string or null): the insured person's name reading, in katakana, if spoken
- insuredGender (string or null): normalize to exactly one of "Male", "Female", "Other"
- insuredDob (string or null): insured person's date of birth normalized to YYYY-MM-DD
- occupationCode (string or null)
- productName (string or null): the insurance product being proposed
- productType (string or null): the plan type (e.g. whole life, term, medical)
- insurancePeriod (string or null)
- paymentPeriod (string or null)
- insuredAmount (number or null): the insured amount in yen, digits only, no commas or currency symbol
- contractDate (string or null): the scheduled contract date normalized to YYYY-MM-DD

Do not include any text other than the JSON object.

Transcript:
''';

enum _VoiceStatus {
  idle,
  recording,
  recorded,
  transcribing,
  transcribed,
  extracting,
  done,
  error,
}

// Temporarily hidden from the form; the underlying data/save logic is left
// in place so these sections can be re-enabled later.
const _showProductsSection = false;
const _showContractDetailsSection = false;
const _showRiderOptionsSection = false;

const _contractorTypes = ['Individual', 'Corporate'];
const _genders = ['Male', 'Female', 'Other'];
const _categories = ['Main Contract', 'Rider'];
const _annuityOptions = ['None'];
const _paymentMethods = ['Bank Transfer', 'Credit Card', 'Payroll Deduction'];
const _prepaymentMethods = ['None', 'Annual', 'Semi-Annual'];

String _contractorTypeLabel(AppLocalizations loc, String value) =>
    value == 'Corporate' ? loc.corporateOption : loc.individualOption;

String _genderLabel(AppLocalizations loc, String value) {
  switch (value) {
    case 'Male':
      return loc.genderMale;
    case 'Female':
      return loc.genderFemale;
    default:
      return loc.genderOther;
  }
}

String _categoryLabel(AppLocalizations loc, String value) =>
    value == 'Rider' ? loc.categoryRider : loc.categoryMainContract;

String _noneableLabel(AppLocalizations loc, String value) =>
    value == 'None' ? loc.annuityRiderNone : value;

String _paymentMethodLabel(AppLocalizations loc, String value) {
  switch (value) {
    case 'Credit Card':
      return loc.paymentMethodCreditCard;
    case 'Payroll Deduction':
      return loc.paymentMethodPayroll;
    default:
      return loc.paymentMethodBankTransfer;
  }
}

String _prepaymentMethodLabel(AppLocalizations loc, String value) {
  switch (value) {
    case 'Annual':
      return loc.prepaymentMethodAnnual;
    case 'Semi-Annual':
      return loc.prepaymentMethodSemiAnnual;
    default:
      return loc.annuityRiderNone;
  }
}

/// Text controllers backing one row of the product table; kept separate from
/// [DesignProductRow] since that model is immutable and used for persistence.
class _ProductRowControllers {
  _ProductRowControllers({this.category = 'Main Contract'});

  String category;
  final productNameCtrl = TextEditingController();
  final typeCtrl = TextEditingController();
  final insurancePeriodCtrl = TextEditingController();
  final paymentPeriodCtrl = TextEditingController();
  final insuredAmountCtrl = TextEditingController();
  final premiumCtrl = TextEditingController();

  void dispose() {
    productNameCtrl.dispose();
    typeCtrl.dispose();
    insurancePeriodCtrl.dispose();
    paymentPeriodCtrl.dispose();
    insuredAmountCtrl.dispose();
    premiumCtrl.dispose();
  }

  void clear() {
    productNameCtrl.clear();
    typeCtrl.clear();
    insurancePeriodCtrl.clear();
    paymentPeriodCtrl.clear();
    insuredAmountCtrl.clear();
    premiumCtrl.clear();
  }

  DesignProductRow toRecord() => DesignProductRow(
    category: category,
    productName: productNameCtrl.text.trim(),
    type: typeCtrl.text.trim(),
    insurancePeriod: insurancePeriodCtrl.text.trim(),
    paymentPeriod: paymentPeriodCtrl.text.trim(),
    insuredAmount: double.tryParse(insuredAmountCtrl.text.trim()) ?? 0,
    premium: double.tryParse(premiumCtrl.text.trim()) ?? 0,
  );
}

/// Modernized, full-width recreation of the legacy proposal-plan design
/// screen, with voice capture wired in the same way as [PolicyFormPage].
class PolicyDesignPage extends StatefulWidget {
  const PolicyDesignPage({super.key, this.repository});

  final DesignRepository? repository;

  @override
  State<PolicyDesignPage> createState() => _PolicyDesignPageState();
}

class _PolicyDesignPageState extends State<PolicyDesignPage> {
  late final DesignRepository _repo = widget.repository ?? DesignRepository();
  final _formKey = GlobalKey<FormState>();

  final _contractorNameCtrl = TextEditingController();
  final _contractorFuriganaCtrl = TextEditingController();
  final _employerCtrl = TextEditingController();
  String _contractorType = _contractorTypes.first;

  final _insuredNameCtrl = TextEditingController();
  final _insuredFuriganaCtrl = TextEditingController();
  final _insuredDobCtrl = TextEditingController();
  final _occupationCodeCtrl = TextEditingController();
  String _insuredGender = _genders.first;

  final _contractDateCtrl = TextEditingController();

  bool _businessRider = false;
  String _annuityRider = _annuityOptions.first;
  bool _cciHandling = false;
  String _paymentMethod = _paymentMethods.first;
  String _prepaymentMethod = _prepaymentMethods.first;

  final List<_ProductRowControllers> _products = [_ProductRowControllers()];
  int? _existingContractMatches;

  List<DesignRecord> _records = [];
  bool _loading = true;
  bool _saving = false;

  final _audioRecorder = AudioRecorderService();
  final _transcriptionService = WhisperTranscriptionService();
  late final _extractionService = PolicyExtractionService(
    instructions: _designInstructions,
  );
  // Created lazily: constructing an AudioPlayer immediately talks to a
  // platform channel, which would fire (and fail) in widget tests that never
  // touch voice playback.
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;

  AudioPlayer get _player {
    final existing = _audioPlayer;
    if (existing != null) return existing;
    final player = AudioPlayer();
    _playerStateSub = player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
    return _audioPlayer = player;
  }

  _VoiceStatus _voiceStatus = _VoiceStatus.idle;
  Uint8List? _recordedAudio;
  String? _transcript;
  final _transcriptCtrl = TextEditingController();
  String? _voiceError;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final records = await _repo.getAll();
    setState(() {
      _records = records;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _contractorNameCtrl.dispose();
    _contractorFuriganaCtrl.dispose();
    _employerCtrl.dispose();
    _insuredNameCtrl.dispose();
    _insuredFuriganaCtrl.dispose();
    _insuredDobCtrl.dispose();
    _occupationCodeCtrl.dispose();
    _contractDateCtrl.dispose();
    for (final row in _products) {
      row.dispose();
    }
    _transcriptCtrl.dispose();
    _audioRecorder.dispose();
    _playerStateSub?.cancel();
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_voiceStatus == _VoiceStatus.recording) {
      await _stopRecording();
      return;
    }
    try {
      await _audioRecorder.start(
        rawPcm16Mono: _transcriptionService.provider == 'transcribe',
      );
      setState(() {
        _voiceStatus = _VoiceStatus.recording;
        _recordedAudio = null;
        _transcript = null;
        _voiceError = null;
      });
    } catch (e) {
      setState(() {
        _voiceStatus = _VoiceStatus.error;
        _voiceError = AppLocalizations.of(context)!
            .startRecordingError(e.toString());
      });
    }
  }

  Future<void> _stopRecording() async {
    try {
      final audioBytes = await _audioRecorder.stop();
      setState(() {
        _recordedAudio = audioBytes;
        _voiceStatus = _VoiceStatus.recorded;
      });
    } catch (e) {
      setState(() {
        _voiceStatus = _VoiceStatus.error;
        _voiceError = AppLocalizations.of(context)!
            .stopRecordingError(e.toString());
      });
    }
  }

  Future<void> _togglePlayback() async {
    final audio = _recordedAudio;
    if (audio == null) return;
    if (_isPlaying) {
      await _player.pause();
    } else {
      final playable = _transcriptionService.provider == 'transcribe'
          ? AudioRecorderService.wrapPcm16MonoAsWav(audio)
          : audio;
      await _player.play(BytesSource(playable, mimeType: 'audio/wav'));
    }
  }

  Future<void> _discardRecording() async {
    await _audioPlayer?.stop();
    setState(() {
      _recordedAudio = null;
      _transcript = null;
      _transcriptCtrl.clear();
      _voiceStatus = _VoiceStatus.idle;
      _voiceError = null;
    });
  }

  Future<void> _transcribe() async {
    final audio = _recordedAudio;
    if (audio == null) return;

    setState(() => _voiceStatus = _VoiceStatus.transcribing);
    try {
      final transcript = await _transcriptionService.transcribe(audio);
      if (!mounted) return;
      setState(() {
        _transcript = transcript;
        _transcriptCtrl.text = transcript;
        _voiceStatus = _VoiceStatus.transcribed;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceStatus = _VoiceStatus.error;
        _voiceError = '$e';
      });
    }
  }

  Future<void> _fillFromTranscript() async {
    final loc = AppLocalizations.of(context)!;
    final transcript = _transcriptCtrl.text.trim();
    if (transcript.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.emptyTranscriptSnackbar)));
      return;
    }

    setState(() => _voiceStatus = _VoiceStatus.extracting);
    try {
      final fields = await _extractionService.extractFields(transcript);
      _applyExtractedFields(fields);

      if (!mounted) return;
      setState(() => _voiceStatus = _VoiceStatus.done);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.voiceFilledSnackbar)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceStatus = _VoiceStatus.error;
        _voiceError = '$e';
      });
    }
  }

  void _applyExtractedFields(Map<String, dynamic> fields) {
    String? asString(String key) {
      final value = fields[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    setState(() {
      _contractorNameCtrl.text =
          asString('contractorName') ?? _contractorNameCtrl.text;
      _contractorFuriganaCtrl.text =
          asString('contractorFurigana') ?? _contractorFuriganaCtrl.text;
      _employerCtrl.text = asString('employer') ?? _employerCtrl.text;
      final contractorType = asString('contractorType');
      if (contractorType != null && _contractorTypes.contains(contractorType)) {
        _contractorType = contractorType;
      }

      _insuredNameCtrl.text = asString('insuredName') ?? _insuredNameCtrl.text;
      _insuredFuriganaCtrl.text =
          asString('insuredFurigana') ?? _insuredFuriganaCtrl.text;
      _insuredDobCtrl.text = asString('insuredDob') ?? _insuredDobCtrl.text;
      _occupationCodeCtrl.text =
          asString('occupationCode') ?? _occupationCodeCtrl.text;
      final gender = asString('insuredGender');
      if (gender != null && _genders.contains(gender)) {
        _insuredGender = gender;
      }

      _contractDateCtrl.text =
          asString('contractDate') ?? _contractDateCtrl.text;

      final main = _products.first;
      main.productNameCtrl.text =
          asString('productName') ?? main.productNameCtrl.text;
      main.typeCtrl.text = asString('productType') ?? main.typeCtrl.text;
      main.insurancePeriodCtrl.text =
          asString('insurancePeriod') ?? main.insurancePeriodCtrl.text;
      main.paymentPeriodCtrl.text =
          asString('paymentPeriod') ?? main.paymentPeriodCtrl.text;
      final insuredAmount = fields['insuredAmount'];
      if (insuredAmount is num) {
        main.insuredAmountCtrl.text = insuredAmount.toInt().toString();
      }
    });
  }

  Future<void> _pickDate(
    TextEditingController controller, {
    required DateTime initial,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(DateTime.now().year + 20),
    );
    if (picked == null) return;
    setState(() => controller.text = _formatDate(picked));
  }

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  int? _ageFromDob(String dobText, {DateTime? asOf}) {
    final dob = DateTime.tryParse(dobText.trim());
    if (dob == null) return null;
    final reference = asOf ?? DateTime.now();
    var age = reference.year - dob.year;
    final hadBirthdayByNow =
        reference.month > dob.month ||
        (reference.month == dob.month && reference.day >= dob.day);
    if (!hadBirthdayByNow) age--;
    return age < 0 ? null : age;
  }

  void _addProductRow() {
    final loc = AppLocalizations.of(context)!;
    if (_products.length >= 5) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.maxProductsSnackbar)));
      return;
    }
    setState(() => _products.add(_ProductRowControllers(category: 'Rider')));
  }

  void _removeProductRow(int index) {
    final loc = AppLocalizations.of(context)!;
    if (index == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.removeMainContractSnackbar)));
      return;
    }
    setState(() {
      _products[index].dispose();
      _products.removeAt(index);
    });
  }

  // Flat demo rates, not an actuarial calculation — there's no rating engine
  // behind this screen, so the button needs to visibly do *something* real
  // rather than silently doing nothing.
  void _calculatePremiums() {
    setState(() {
      for (final row in _products) {
        final amount = double.tryParse(row.insuredAmountCtrl.text.trim()) ?? 0;
        final rate = row.category == 'Rider' ? 0.008 : 0.015;
        row.premiumCtrl.text = (amount * rate).round().toString();
      }
    });
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(loc.calculatePremiumSnackbar)));
  }

  void _checkExistingContract() {
    setState(() => _existingContractMatches = 0);
  }

  void _copyContractorToInsured() {
    setState(() {
      _insuredNameCtrl.text = _contractorNameCtrl.text;
      _insuredFuriganaCtrl.text = _contractorFuriganaCtrl.text;
    });
  }

  void _showUnavailable(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  double get _totalPremium => _products.fold(
    0.0,
    (sum, row) => sum + (double.tryParse(row.premiumCtrl.text.trim()) ?? 0),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await _repo.add(
        DesignRecord(
          contractorName: _contractorNameCtrl.text.trim(),
          contractorFurigana: _contractorFuriganaCtrl.text.trim(),
          contractorType: _contractorType,
          employer: _employerCtrl.text.trim(),
          insuredName: _insuredNameCtrl.text.trim(),
          insuredFurigana: _insuredFuriganaCtrl.text.trim(),
          insuredGender: _insuredGender,
          insuredDob: _insuredDobCtrl.text.trim(),
          occupationCode: _occupationCodeCtrl.text.trim(),
          contractDate: _contractDateCtrl.text.trim(),
          businessInsuranceRider: _businessRider,
          annuityRider: _annuityRider,
          cciHandling: _cciHandling,
          paymentMethod: _paymentMethod,
          prepaymentMethod: _prepaymentMethod,
          products: _products.map((row) => row.toRecord()).toList(),
        ),
      );
      _resetForm();
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.designSavedSnackbar),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _contractorNameCtrl.clear();
    _contractorFuriganaCtrl.clear();
    _employerCtrl.clear();
    _insuredNameCtrl.clear();
    _insuredFuriganaCtrl.clear();
    _insuredDobCtrl.clear();
    _occupationCodeCtrl.clear();
    _contractDateCtrl.clear();
    for (final row in _products.skip(1)) {
      row.dispose();
    }
    setState(() {
      _contractorType = _contractorTypes.first;
      _insuredGender = _genders.first;
      _businessRider = false;
      _annuityRider = _annuityOptions.first;
      _cciHandling = false;
      _paymentMethod = _paymentMethods.first;
      _prepaymentMethod = _prepaymentMethods.first;
      _existingContractMatches = null;
      _products.removeRange(1, _products.length);
      _products.first.clear();
      _products.first.category = 'Main Contract';
    });
  }

  Future<void> _deleteRecord(DesignRecord record) async {
    await _repo.delete(record.id!);
    await _refresh();
  }

  String? _requiredValidator(String? value) =>
      (value == null || value.trim().isEmpty)
      ? AppLocalizations.of(context)!.requiredValidation
      : null;

  Widget _sectionTitle(String text) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: portalHeader(
        context,
        subtitle: loc.designPortalSubtitle,
        icon: Icons.design_services_outlined,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      loc.designPageInstructions,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    _buildPlanTabsRow(loc),
                    const SizedBox(height: 16),
                    _buildVoiceCaptureCard(context, loc),
                    const SizedBox(height: 24),
                    _buildContractorCard(loc),
                    const SizedBox(height: 24),
                    _buildInsuredCard(loc),
                    if (_showProductsSection) ...[
                      const SizedBox(height: 24),
                      _buildProductsCard(loc),
                    ],
                    if (_showContractDetailsSection) ...[
                      const SizedBox(height: 24),
                      _buildContractDetailsCard(loc),
                    ],
                    if (_showRiderOptionsSection) ...[
                      const SizedBox(height: 24),
                      _buildOptionsCard(loc),
                    ],
                    const SizedBox(height: 24),
                    _buildExistingContractCard(loc),
                    if (_showProductsSection) ...[
                      const SizedBox(height: 24),
                      _buildTotalsBar(loc),
                    ],
                    const SizedBox(height: 16),
                    _buildActionButtons(loc),
                    if (_records.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      _sectionTitle(loc.savedDesignsSectionTitle),
                      const SizedBox(height: 12),
                      ..._records.map(
                        (r) => Card(
                          child: ListTile(
                            title: Text(
                              loc.designRecordTitle(
                                r.contractorName,
                                r.products.length,
                              ),
                            ),
                            subtitle: Text(
                              loc.designRecordSubtitle(
                                r.insuredName,
                                r.totalPremium.toStringAsFixed(0),
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteRecord(r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      bottomNavigationBar: portalFooter(context),
    );
  }

  Widget _buildPlanTabsRow(AppLocalizations loc) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: Text(loc.proposalPlan1Tab),
          selected: true,
          onSelected: (_) {},
        ),
        OutlinedButton(
          onPressed: () => _showUnavailable(loc.addPlanUnsupportedSnackbar),
          child: Text(loc.addPlanButton),
        ),
      ],
    );
  }

  Widget _buildVoiceCaptureCard(BuildContext context, AppLocalizations loc) {
    final theme = Theme.of(context);
    final isRecording = _voiceStatus == _VoiceStatus.recording;
    final isTranscribing = _voiceStatus == _VoiceStatus.transcribing;
    final isExtracting = _voiceStatus == _VoiceStatus.extracting;
    final isBusy = isTranscribing || isExtracting;
    final hasTranscript = _transcript != null;
    final canRecord =
        !isBusy && _voiceStatus != _VoiceStatus.recorded && !hasTranscript;

    String statusText;
    switch (_voiceStatus) {
      case _VoiceStatus.idle:
        statusText = loc.voiceIdleStatus;
      case _VoiceStatus.recording:
        statusText = loc.voiceRecordingStatus;
      case _VoiceStatus.recorded:
        statusText = loc.voiceRecordedStatus;
      case _VoiceStatus.transcribing:
        statusText = loc.voiceTranscribingStatus;
      case _VoiceStatus.transcribed:
        statusText = loc.voiceTranscribedStatus;
      case _VoiceStatus.extracting:
        statusText = loc.voiceExtractingStatus;
      case _VoiceStatus.done:
        statusText = loc.voiceDoneStatus;
      case _VoiceStatus.error:
        statusText = _voiceError ?? loc.voiceErrorFallback;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton.filled(
                  onPressed: canRecord ? _toggleRecording : null,
                  style: IconButton.styleFrom(
                    backgroundColor: isRecording
                        ? theme.colorScheme.error
                        : null,
                  ),
                  icon: Icon(isRecording ? Icons.stop : Icons.mic),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    statusText,
                    style: _voiceStatus == _VoiceStatus.error
                        ? TextStyle(color: theme.colorScheme.error)
                        : null,
                  ),
                ),
              ],
            ),
            if (_recordedAudio != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _togglePlayback,
                      icon: Icon(
                        _isPlaying ? Icons.pause_circle : Icons.play_circle,
                      ),
                    ),
                    Expanded(child: Text(loc.recordedAudioLabel)),
                    TextButton(
                      onPressed: isBusy ? null : _discardRecording,
                      child: Text(loc.reRecordButton),
                    ),
                    if (!hasTranscript) ...[
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: isBusy ? null : _transcribe,
                        child: isTranscribing
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(loc.transcribeButton),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (hasTranscript) ...[
              const SizedBox(height: 12),
              Text(loc.reviewTranscriptHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              TextField(
                controller: _transcriptCtrl,
                enabled: !isExtracting,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: loc.transcriptFieldLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: isExtracting ? null : _fillFromTranscript,
                  child: isExtracting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(loc.extractFieldsButton),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContractorCard(AppLocalizations loc) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(loc.policyholderSectionTitle),
            const SizedBox(height: 12),
            responsiveFormRow([
              TextFormField(
                controller: _contractorNameCtrl,
                decoration: InputDecoration(
                  labelText: loc.fullNameLabel,
                  border: const OutlineInputBorder(),
                ),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _contractorFuriganaCtrl,
                decoration: InputDecoration(
                  labelText: loc.furiganaLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            responsiveFormRow([
              SegmentedButton<String>(
                segments: _contractorTypes
                    .map(
                      (t) => ButtonSegment(
                        value: t,
                        label: Text(_contractorTypeLabel(loc, t)),
                      ),
                    )
                    .toList(),
                selected: {_contractorType},
                onSelectionChanged: (s) =>
                    setState(() => _contractorType = s.first),
              ),
              TextFormField(
                controller: _employerCtrl,
                decoration: InputDecoration(
                  labelText: loc.employerLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _copyContractorToInsured,
                icon: const Icon(Icons.copy_outlined),
                label: Text(loc.copyToInsuredButton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsuredCard(AppLocalizations loc) {
    final age = _ageFromDob(_insuredDobCtrl.text);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(loc.insuredPersonSectionTitle),
            const SizedBox(height: 12),
            responsiveFormRow([
              TextFormField(
                controller: _insuredNameCtrl,
                decoration: InputDecoration(
                  labelText: loc.fullNameLabel,
                  border: const OutlineInputBorder(),
                ),
                validator: _requiredValidator,
              ),
              TextFormField(
                controller: _insuredFuriganaCtrl,
                decoration: InputDecoration(
                  labelText: loc.furiganaLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            responsiveFormRow([
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _insuredGender,
                decoration: InputDecoration(
                  labelText: loc.genderLabel,
                  border: const OutlineInputBorder(),
                ),
                items: _genders
                    .map(
                      (g) => DropdownMenuItem(
                        value: g,
                        child: Text(_genderLabel(loc, g)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _insuredGender = v!),
              ),
              TextFormField(
                controller: _insuredDobCtrl,
                decoration: InputDecoration(
                  labelText: loc.dateOfBirthLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today_outlined),
                    onPressed: () => _pickDate(
                      _insuredDobCtrl,
                      initial: DateTime(DateTime.now().year - 30),
                    ),
                  ),
                ),
                validator: _requiredValidator,
                onChanged: (_) => setState(() {}),
              ),
            ]),
            const SizedBox(height: 12),
            responsiveFormRow([
              TextFormField(
                controller: _occupationCodeCtrl,
                decoration: InputDecoration(
                  labelText: loc.occupationCodeLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: TextButton(
                    onPressed: () =>
                        _showUnavailable(loc.occupationCodeSearchUnavailable),
                    child: Text(loc.searchButton),
                  ),
                ),
              ),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: loc.ageLabel,
                  border: const OutlineInputBorder(),
                ),
                child: Text(age != null ? loc.ageValue(age) : loc.ageUnknown),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsCard(AppLocalizations loc) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _sectionTitle(loc.productsSectionTitle)),
                TextButton.icon(
                  onPressed: _addProductRow,
                  icon: const Icon(Icons.add),
                  label: Text(loc.addProductButton),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _products.length; i++) ...[
              if (i > 0) const Divider(height: 32),
              _buildProductRow(loc, i),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductRow(AppLocalizations loc, int index) {
    final row = _products[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'No. ${index + 1}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Spacer(),
            IconButton(
              tooltip: loc.removeProductTooltip,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _removeProductRow(index),
            ),
          ],
        ),
        responsiveFormRow([
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: row.category,
            decoration: InputDecoration(
              labelText: loc.productCategoryLabel,
              border: const OutlineInputBorder(),
            ),
            items: _categories
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(_categoryLabel(loc, c)),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => row.category = v!),
          ),
          TextFormField(
            controller: row.productNameCtrl,
            decoration: InputDecoration(
              labelText: loc.productNameLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          TextFormField(
            controller: row.typeCtrl,
            decoration: InputDecoration(
              labelText: loc.productTypeLabel,
              border: const OutlineInputBorder(),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        responsiveFormRow([
          TextFormField(
            controller: row.insurancePeriodCtrl,
            decoration: InputDecoration(
              labelText: loc.insurancePeriodLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          TextFormField(
            controller: row.paymentPeriodCtrl,
            decoration: InputDecoration(
              labelText: loc.paymentPeriodLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          TextFormField(
            controller: row.insuredAmountCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: loc.insuredAmountLabel,
              border: const OutlineInputBorder(),
              suffixText: '¥',
            ),
          ),
          TextFormField(
            controller: row.premiumCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: loc.premiumLabel,
              border: const OutlineInputBorder(),
              suffixText: '¥',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ]),
      ],
    );
  }

  Widget _buildContractDetailsCard(AppLocalizations loc) {
    final contractDate = DateTime.tryParse(_contractDateCtrl.text.trim());
    final contractAge = _ageFromDob(_insuredDobCtrl.text, asOf: contractDate);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(loc.contractDetailsSectionTitle),
            const SizedBox(height: 12),
            responsiveFormRow([
              TextFormField(
                controller: _contractDateCtrl,
                decoration: InputDecoration(
                  labelText: loc.contractDateLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today_outlined),
                    onPressed: () =>
                        _pickDate(_contractDateCtrl, initial: DateTime.now()),
                  ),
                ),
                validator: _requiredValidator,
                onChanged: (_) => setState(() {}),
              ),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: loc.contractAgeLabel,
                  border: const OutlineInputBorder(),
                ),
                child: Text(
                  contractAge != null
                      ? loc.ageValue(contractAge)
                      : loc.ageUnknown,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsCard(AppLocalizations loc) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(loc.optionsSectionTitle),
            const SizedBox(height: 4),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _businessRider,
              onChanged: (v) => setState(() => _businessRider = v ?? false),
              title: Text(loc.businessInsuranceRiderLabel),
            ),
            responsiveFormRow([
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _annuityRider,
                decoration: InputDecoration(
                  labelText: loc.annuityRiderLabel,
                  border: const OutlineInputBorder(),
                ),
                items: _annuityOptions
                    .map(
                      (a) => DropdownMenuItem(
                        value: a,
                        child: Text(_noneableLabel(loc, a)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _annuityRider = v!),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _cciHandling,
                onChanged: (v) => setState(() => _cciHandling = v),
                title: Text(loc.cciHandlingLabel),
              ),
            ]),
            const SizedBox(height: 12),
            responsiveFormRow([
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _paymentMethod,
                decoration: InputDecoration(
                  labelText: loc.paymentMethodLabel,
                  border: const OutlineInputBorder(),
                ),
                items: _paymentMethods
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Text(_paymentMethodLabel(loc, m)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _paymentMethod = v!),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _prepaymentMethod,
                decoration: InputDecoration(
                  labelText: loc.prepaymentMethodLabel,
                  border: const OutlineInputBorder(),
                ),
                items: _prepaymentMethods
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Text(_prepaymentMethodLabel(loc, m)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _prepaymentMethod = v!),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildExistingContractCard(AppLocalizations loc) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(loc.existingContractCheckTitle),
                  const SizedBox(height: 8),
                  Text(
                    _existingContractMatches == null
                        ? loc.existingContractNotRun
                        : loc.existingContractResult(_existingContractMatches!),
                  ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: _checkExistingContract,
              child: Text(loc.existingContractCheckButton),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalsBar(AppLocalizations loc) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            loc.productCountLabel(_products.length),
            style: theme.textTheme.titleMedium,
          ),
          Text(
            '${loc.totalPremiumLabel}: ¥${_totalPremium.toStringAsFixed(0)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(AppLocalizations loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (_showProductsSection)
              OutlinedButton(
                onPressed: _calculatePremiums,
                child: Text(loc.calculatePremiumButton),
              ),
            OutlinedButton(
              onPressed: () => _showUnavailable(loc.printUnavailableSnackbar),
              child: Text(loc.printDesignButton),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(loc.saveDesignButton),
            ),
            FilledButton.tonal(
              onPressed: () => _showUnavailable(loc.nextUnavailableSnackbar),
              child: Text(loc.nextButton),
            ),
          ],
        ),
        if (_showProductsSection) ...[
          const SizedBox(height: 6),
          Text(
            loc.calculatePremiumNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
