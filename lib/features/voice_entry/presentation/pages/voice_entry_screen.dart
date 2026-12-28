import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/sync/presentation/providers/connectivity_provider.dart';

import '../../data/services/ai_transaction_parser.dart';
import '../../data/services/voice_recorder_service.dart';
import '../../domain/customer_matcher.dart';

enum _Stage { idle, recording, processing, review, saving, saved }

const _newCustomer = '__new__';

class VoiceEntryScreen extends ConsumerStatefulWidget {
  const VoiceEntryScreen({super.key});

  @override
  ConsumerState<VoiceEntryScreen> createState() => _VoiceEntryScreenState();
}

class _VoiceEntryScreenState extends ConsumerState<VoiceEntryScreen> {
  final _recorder = VoiceRecorderService();
  late final _parser = AiTransactionParser();
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  _Stage _stage = _Stage.idle;
  bool _busy = false;
  Timer? _limit;
  Uint8List? _audio; // Kept so a failed request can be retried.
  VoiceParseResult? _result;
  List<Customer> _customers = [];
  String? _customerId;
  TransactionType? _type;
  String? _error;

  @override
  void dispose() {
    _limit?.cancel();
    _recorder.dispose();
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (_busy) return;
    _busy = true;
    setState(() {
      _error = null;
      _audio = null;
      _stage = _Stage.idle;
    });
    try {
      final online = await ref
          .read(connectivityServiceProvider)
          .hasNetworkConnection();
      if (!online) {
        throw const VoiceException(
          'Voice entry needs internet. You can still add the entry manually.',
        );
      }
      await _recorder.start();
      if (!mounted) return;
      setState(() => _stage = _Stage.recording);
      _limit = Timer(const Duration(seconds: 30), _stopRecording);
    } catch (e) {
      _fail(e, _Stage.idle);
    } finally {
      _busy = false;
    }
  }

  Future<void> _stopRecording() async {
    if (_stage != _Stage.recording) return;
    _limit?.cancel();
    setState(() => _stage = _Stage.processing);
    try {
      _audio = await _recorder.stop();
      await _understand();
    } catch (e) {
      _fail(e, _Stage.idle);
    }
  }

  Future<void> _understand() async {
    setState(() {
      _stage = _Stage.processing;
      _error = null;
    });
    try {
      final result = await _parser.parse(_audio!);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw const VoiceException('Please sign in again.');
      final customers = await ref
          .read(customerRepositoryProvider)
          .getCustomers(user.uid);
      if (!mounted) return;

      final matches = matchCustomers(result.nameVariants, customers);
      final suggested = [...matches.exact, ...matches.similar];
      setState(() {
        _result = result;
        _customers = [
          ...suggested,
          ...customers.where((c) => !suggested.contains(c)),
        ];
        // Choose automatically only when there is one exact, clearly heard match.
        _customerId = result.nameClear && matches.exact.length == 1
            ? matches.exact.first.id
            : (suggested.isEmpty ? _newCustomer : null);
        _name.text = result.customerName;
        _amount.text = result.amountPaisa == null
            ? ''
            : (result.amountPaisa! / 100).toStringAsFixed(2);
        _note.text = result.description;
        _type = result.type;
        _stage = _Stage.review;
      });
    } catch (e) {
      _fail(e, _Stage.idle);
    }
  }

  Future<void> _save() async {
    if (_stage != _Stage.review) return;
    final user = FirebaseAuth.instance.currentUser;
    final paisa = rupeesToPaisa(_amount.text);
    final newName = _name.text.trim();
    final isNew = _customerId == _newCustomer;

    String? problem;
    if (user == null) {
      problem = 'Please sign in again.';
    } else if (_customerId == null) {
      problem = 'Choose the customer.';
    } else if (isNew && newName.isEmpty) {
      problem = 'Enter the customer name.';
    } else if (isNew &&
        _customers.any(
              (c) => normalizeName(c.name) == normalizeName(newName),
        )) {
      problem = 'This customer already exists. Choose the name from the list.';
    } else if (paisa == null) {
      problem = 'Enter a valid amount, for example 500.';
    } else if (_type == null) {
      problem = 'Choose Credit given or Payment received.';
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _stage = _Stage.saving;
      _error = null;
    });
    try {
      final now = DateTime.now();
      var customerId = _customerId!;

      if (isNew) {
        final customer = Customer(
          id: const Uuid().v4(),
          ownerUid: user!.uid,
          name: newName,
          createdAt: now,
          updatedAt: now,
        );
        await ref.read(customerRepositoryProvider).addCustomer(customer);
        customerId = customer.id;
        // If saving the transaction fails, a retry must reuse this customer.
        _customers = [customer, ..._customers];
        _customerId = customer.id;
      }

      // Same repository as manual entry: saved locally, then synced to Firebase.
      await ref
          .read(ledgerRepositoryProvider)
          .addTransaction(
        LedgerTransaction(
          id: const Uuid().v4(),
          ownerUid: user!.uid,
          customerId: customerId,
          type: _type!,
          amountPaisa: paisa!,
          description: _note.text.trim().isEmpty ? null : _note.text.trim(),
          occurredAt: now,
          createdAt: now,
          createdBy: user.uid,
        ),
      );
      if (mounted) setState(() => _stage = _Stage.saved);
    } catch (e) {
      _fail(e, _Stage.review);
    }
  }

  void _fail(Object error, _Stage stage) {
    debugPrint('Voice entry error: $error');
    if (!mounted) return;
    final text = error.toString().toLowerCase();
    setState(() {
      _stage = stage;
      _error = switch (error) {
        _ when text.contains('host lookup') ||
            text.contains('socketexception') =>
        'No internet connection. Check your network and tap "Send again".',
        _ when text.contains('overloaded') =>
        'The AI service is busy. Wait a moment and tap "Send again".',
        TimeoutException _ =>
        'The internet is too slow. Tap "Send again" or add manually.',
        _ when text.contains('app check') || text.contains('app-check') =>
        'Firebase App Check blocked the request. Register the debug token.',
        _ when stage == _Stage.review =>
        'Could not save. Check the customer history before trying again.',
        _ => 'Something went wrong. Please try again.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final recording = _stage == _Stage.recording;
    final reviewing = _stage == _Stage.review || _stage == _Stage.saving;

    return PopScope(
      canPop: _stage != _Stage.saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Voice entry'), centerTitle: true),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_stage == _Stage.idle || recording) ...[
                  const SizedBox(height: 32),
                  Center(
                    child: IconButton.filled(
                      iconSize: 56,
                      padding: const EdgeInsets.all(28),
                      tooltip: recording ? 'Stop recording' : 'Start recording',
                      style: IconButton.styleFrom(
                        backgroundColor: recording ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(recording ? Icons.stop : Icons.mic),
                      onPressed: recording ? _stopRecording : _startRecording,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    recording ? 'Listening… tap to finish' : 'Tap and speak in any language.\nاردو یا انگلش میں بولیں',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_stage == _Stage.processing) ...[
                  const SizedBox(height: 32),
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: 12),
                  const Text('Understanding…', textAlign: TextAlign.center),
                ],
                if (reviewing) ..._reviewFields(),
                if (_stage == _Stage.saved) ...[
                  const Icon(Icons.check_circle, color: Colors.green, size: 72),
                  const Text('Transaction saved', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _startRecording,
                    child: const Text('Record another'),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (_stage == _Stage.idle && _audio != null)
                  TextButton(
                    onPressed: _understand,
                    child: const Text('Send again'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _reviewFields() {
    final result = _result!;
    final saving = _stage == _Stage.saving;
    const gap = SizedBox(height: 16);

    return [
      Text('You said: "${result.transcript}"'),
      if (!result.nameClear ||
          result.amountPaisa == null ||
          result.type == null) ...[
        gap,
        const Text(
          'Some details were unclear. Please fill in or check them.',
          style: TextStyle(color: Colors.deepOrange),
        ),
      ],
      gap,
      DropdownButtonFormField<String>(
        initialValue: _customerId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Customer',
          border: OutlineInputBorder(),
        ),
        items: [
          const DropdownMenuItem(
            value: _newCustomer,
            child: Text('+ New customer'),
          ),
          for (final c in _customers)
            DropdownMenuItem(
              value: c.id,
              child: Text(
                c.phone?.isNotEmpty == true ? '${c.name} (${c.phone})' : c.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: saving
            ? null
            : (value) => setState(() => _customerId = value),
      ),
      if (_customerId == _newCustomer) ...[
        gap,
        TextField(
          controller: _name,
          enabled: !saving,
          decoration: const InputDecoration(
            labelText: 'New customer name',
            border: OutlineInputBorder(),
          ),
        ),
      ],
      gap,
      TextField(
        controller: _amount,
        enabled: !saving,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Amount',
          prefixText: 'Rs. ',
          border: OutlineInputBorder(),
        ),
      ),
      gap,
      SegmentedButton<TransactionType>(
        emptySelectionAllowed: true,
        segments: const [
          ButtonSegment(
            value: TransactionType.creditGiven,
            label: Text('Credit given'),
          ),
          ButtonSegment(
            value: TransactionType.paymentReceived,
            label: Text('Payment received'),
          ),
        ],
        selected: {if (_type != null) _type!},
        onSelectionChanged: saving
            ? null
            : (values) => setState(() => _type = values.firstOrNull),
      ),
      gap,
      TextField(
        controller: _note,
        enabled: !saving,
        decoration: const InputDecoration(
          labelText: 'Description (optional)',
          border: OutlineInputBorder(),
        ),
      ),
      gap,
      FilledButton(
        onPressed: saving ? null : _save,
        child: Text(saving ? 'Saving…' : 'Confirm and save'),
      ),
      TextButton(
        onPressed: saving ? null : _startRecording,
        child: const Text('Speak again'),
      ),
    ];
  }
}