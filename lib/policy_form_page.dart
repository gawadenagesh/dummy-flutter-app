import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'audio_recorder_service.dart';
import 'l10n/app_localizations.dart';
import 'policy_extraction_service.dart';
import 'policy_record.dart';
import 'policy_repository.dart';
import 'portal_chrome.dart';
import 'whisper_transcription_service.dart';

// Canonical values stored in SQLite and sent to the extraction API; display
// labels are localized separately via [_relationshipLabel]/[_genderLabel].
const _relationships = ['Self', 'Spouse', 'Child', 'Parent', 'Other'];
const _genders = ['Male', 'Female', 'Other'];

String _relationshipLabel(AppLocalizations loc, String value) {
  switch (value) {
    case 'Self':
      return loc.relationshipSelf;
    case 'Spouse':
      return loc.relationshipSpouse;
    case 'Child':
      return loc.relationshipChild;
    case 'Parent':
      return loc.relationshipParent;
    default:
      return loc.relationshipOther;
  }
}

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

/// Screen for capturing policy holder and insured person details, persisted
/// to SQLite via [PolicyRepository].
class PolicyFormPage extends StatefulWidget {
  const PolicyFormPage({super.key, this.repository});

  final PolicyRepository? repository;

  @override
  State<PolicyFormPage> createState() => _PolicyFormPageState();
}

class _PolicyFormPageState extends State<PolicyFormPage> {
  late final PolicyRepository _repo = widget.repository ?? PolicyRepository();
  final _formKey = GlobalKey<FormState>();

  final _policyNumberCtrl = TextEditingController();
  final _holderNameCtrl = TextEditingController();
  final _holderEmailCtrl = TextEditingController();
  final _holderPhoneCtrl = TextEditingController();
  final _holderAddressCtrl = TextEditingController();
  final _holderDobCtrl = TextEditingController();
  final _insuredNameCtrl = TextEditingController();
  final _insuredDobCtrl = TextEditingController();

  String _relationship = _relationships.first;
  String _gender = _genders.first;
  List<PolicyRecord> _records = [];
  bool _loading = true;
  bool _saving = false;

  final _audioRecorder = AudioRecorderService();
  final _transcriptionService = WhisperTranscriptionService();
  final _extractionService = PolicyExtractionService();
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
    _policyNumberCtrl.dispose();
    _holderNameCtrl.dispose();
    _holderEmailCtrl.dispose();
    _holderPhoneCtrl.dispose();
    _holderAddressCtrl.dispose();
    _holderDobCtrl.dispose();
    _insuredNameCtrl.dispose();
    _insuredDobCtrl.dispose();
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
      _policyNumberCtrl.text =
          asString('policyNumber') ?? _policyNumberCtrl.text;
      _holderNameCtrl.text = asString('holderName') ?? _holderNameCtrl.text;
      _holderEmailCtrl.text = asString('holderEmail') ?? _holderEmailCtrl.text;
      _holderPhoneCtrl.text = asString('holderPhone') ?? _holderPhoneCtrl.text;
      _holderAddressCtrl.text =
          asString('holderAddress') ?? _holderAddressCtrl.text;
      _holderDobCtrl.text = asString('holderDob') ?? _holderDobCtrl.text;
      _insuredNameCtrl.text = asString('insuredName') ?? _insuredNameCtrl.text;
      _insuredDobCtrl.text = asString('insuredDob') ?? _insuredDobCtrl.text;

      final relationship = asString('insuredRelationship');
      if (relationship != null && _relationships.contains(relationship)) {
        _relationship = relationship;
      }
      final gender = asString('insuredGender');
      if (gender != null && _genders.contains(gender)) {
        _gender = gender;
      }
    });
  }

  Future<void> _pickDob(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null) return;
    controller.text = _formatDate(picked);
  }

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await _repo.add(
        PolicyRecord(
          policyNumber: _policyNumberCtrl.text.trim(),
          holderName: _holderNameCtrl.text.trim(),
          holderEmail: _holderEmailCtrl.text.trim(),
          holderPhone: _holderPhoneCtrl.text.trim(),
          holderAddress: _holderAddressCtrl.text.trim(),
          holderDob: _holderDobCtrl.text.trim(),
          insuredName: _insuredNameCtrl.text.trim(),
          insuredRelationship: _relationship,
          insuredDob: _insuredDobCtrl.text.trim(),
          insuredGender: _gender,
        ),
      );
      _formKey.currentState!.reset();
      _policyNumberCtrl.clear();
      _holderNameCtrl.clear();
      _holderEmailCtrl.clear();
      _holderPhoneCtrl.clear();
      _holderAddressCtrl.clear();
      _holderDobCtrl.clear();
      _insuredNameCtrl.clear();
      _insuredDobCtrl.clear();
      setState(() {
        _relationship = _relationships.first;
        _gender = _genders.first;
      });
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.policySavedSnackbar),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteRecord(PolicyRecord record) async {
    await _repo.delete(record.id!);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: portalHeader(context, subtitle: loc.portalSubtitle),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildVoiceCaptureCard(context, loc),
                  const SizedBox(height: 24),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(loc.policyHolderSectionTitle),
                        const SizedBox(height: 12),
                        responsiveFormRow([
                          TextFormField(
                            controller: _policyNumberCtrl,
                            decoration: InputDecoration(
                              labelText: loc.policyNumberLabel,
                              border: const OutlineInputBorder(),
                            ),
                            validator: _requiredValidator,
                          ),
                          TextFormField(
                            controller: _holderNameCtrl,
                            decoration: InputDecoration(
                              labelText: loc.fullNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                            validator: _requiredValidator,
                          ),
                        ]),
                        const SizedBox(height: 12),
                        responsiveFormRow([
                          TextFormField(
                            controller: _holderEmailCtrl,
                            decoration: InputDecoration(
                              labelText: loc.emailLabel,
                              border: const OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: _emailValidator,
                          ),
                          TextFormField(
                            controller: _holderPhoneCtrl,
                            decoration: InputDecoration(
                              labelText: loc.phoneNumberLabel,
                              border: const OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.phone,
                            validator: _requiredValidator,
                          ),
                        ]),
                        const SizedBox(height: 12),
                        responsiveFormRow([
                          TextFormField(
                            controller: _holderAddressCtrl,
                            decoration: InputDecoration(
                              labelText: loc.addressLabel,
                              border: const OutlineInputBorder(),
                            ),
                            maxLines: 2,
                            validator: _requiredValidator,
                          ),
                          TextFormField(
                            controller: _holderDobCtrl,
                            decoration: InputDecoration(
                              labelText: loc.dateOfBirthLabel,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.calendar_today_outlined),
                                onPressed: () => _pickDob(_holderDobCtrl),
                              ),
                            ),
                            validator: _requiredValidator,
                          ),
                        ]),
                        const SizedBox(height: 24),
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
                          DropdownButtonFormField<String>(
                            initialValue: _relationship,
                            decoration: InputDecoration(
                              labelText: loc.relationshipLabel,
                              border: const OutlineInputBorder(),
                            ),
                            items: _relationships
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(_relationshipLabel(loc, r)),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _relationship = v!),
                          ),
                        ]),
                        const SizedBox(height: 12),
                        responsiveFormRow([
                          TextFormField(
                            controller: _insuredDobCtrl,
                            decoration: InputDecoration(
                              labelText: loc.dateOfBirthLabel,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.calendar_today_outlined),
                                onPressed: () => _pickDob(_insuredDobCtrl),
                              ),
                            ),
                            validator: _requiredValidator,
                          ),
                          DropdownButtonFormField<String>(
                            initialValue: _gender,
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
                            onChanged: (v) => setState(() => _gender = v!),
                          ),
                        ]),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(loc.saveButton),
                        ),
                      ],
                    ),
                  ),
                  if (_records.isNotEmpty) ...[
                    const SizedBox(height: 32),
                    _sectionTitle(loc.savedRecordsSectionTitle),
                    const SizedBox(height: 12),
                    ..._records.map(
                      (r) => Card(
                        child: ListTile(
                          title: Text(
                            loc.recordTitle(r.holderName, r.policyNumber),
                          ),
                          subtitle: Text(
                            loc.insuredSubtitle(
                              r.insuredName,
                              _relationshipLabel(loc, r.insuredRelationship),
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
      bottomNavigationBar: portalFooter(context),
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

  Widget _sectionTitle(String text) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold),
  );

  String? _requiredValidator(String? value) =>
      (value == null || value.trim().isEmpty)
      ? AppLocalizations.of(context)!.requiredValidation
      : null;

  String? _emailValidator(String? value) {
    final loc = AppLocalizations.of(context)!;
    if (value == null || value.trim().isEmpty) return loc.requiredValidation;
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return emailRegex.hasMatch(value.trim())
        ? null
        : loc.invalidEmailValidation;
  }
}
