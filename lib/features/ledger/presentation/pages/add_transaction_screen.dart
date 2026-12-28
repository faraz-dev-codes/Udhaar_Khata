
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String ownerUid;

  const AddTransactionScreen({
    super.key,
    required this.customerId,
    required this.ownerUid,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  TransactionType _selectedType = TransactionType.creditGiven;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final amountText = _amountController.text.trim();
    final amountParts = amountText.split('.');

    final rupees = int.parse(amountParts[0]);
    final paisa = amountParts.length > 1
        ? int.parse(amountParts[1].padRight(2, '0'))
        : 0;

    final amountPaisa = rupees * 100 + paisa;

    if (amountPaisa <= 0) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final now = DateTime.now();

      final transaction = LedgerTransaction(
        id: const Uuid().v4(),
        ownerUid: widget.ownerUid,
        customerId: widget.customerId,
        type: _selectedType,
        amountPaisa: amountPaisa,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        occurredAt: now,
        createdAt: now,
        createdBy: widget.ownerUid,
      );

      final repository = ref.read(ledgerRepositoryProvider);

      await repository.addTransaction(transaction);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction saved successfully!'),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving transaction: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCredit =
        _selectedType == TransactionType.creditGiven;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Transaction Type',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.creditGiven,
                    label: Text('Credit Given'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: TransactionType.paymentReceived,
                    label: Text('Payment Received'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (selection) {
                  setState(() {
                    _selectedType = selection.first;
                  });
                },
              ),

              const SizedBox(height: 28),

              Text(
                isCredit
                    ? 'Amount Given (Rs.)'
                    : 'Amount Received (Rs.)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 10),

              TextFormField(
                controller: _amountController,
                keyboardType:
                const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  prefixText: 'Rs. ',
                  hintText: 'Enter amount',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an amount';
                  }

                  final parsed = double.tryParse(value.trim());

                  if (parsed == null || !parsed.isFinite || parsed <= 0) {
                    return 'Enter a valid amount greater than zero';
                  }

                  if (!RegExp(r'^\d+(\.\d{1,2})?$')
                      .hasMatch(value.trim())) {
                    return 'Use up to 2 decimal places';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 22),

              const Text(
                'Description (Optional)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 10),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Enter transaction details...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveTransaction,
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : const Text(
                    'Save Transaction',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

