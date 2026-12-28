
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/ledger/presentation/providers/correction_provider.dart';

class CorrectTransactionScreen extends ConsumerStatefulWidget {
  final LedgerTransaction transaction;
  final String ownerUid;

  const CorrectTransactionScreen({
    super.key,
    required this.transaction,
    required this.ownerUid,
  });

  @override
  ConsumerState<CorrectTransactionScreen> createState() =>
      _CorrectTransactionScreenState();
}

class _CorrectTransactionScreenState
    extends ConsumerState<CorrectTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _reasonController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final amount = widget.transaction.amountPaisa;
    final rupees = amount ~/ 100;
    final paisa = (amount % 100).toString().padLeft(2, '0');

    _amountController = TextEditingController(
      text: '$rupees.$paisa',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  int? _parseAmount(String value) {
    final input = value.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(input)) {
      return null;
    }

    final parts = input.split('.');
    final rupees = int.tryParse(parts[0]);

    if (rupees == null) return null;

    final paisa = parts.length == 2
        ? int.parse(parts[1].padRight(2, '0'))
        : 0;

    return rupees * 100 + paisa;
  }

  Future<void> _saveCorrection() async {
    if (!_formKey.currentState!.validate()) return;

    final newAmountPaisa = _parseAmount(_amountController.text);

    if (newAmountPaisa == null || newAmountPaisa <= 0) return;

    setState(() => _isSaving = true);

    try {
      final repository = ref.read(correctionRepositoryProvider);

      await repository.correctTransaction(
        transactionId: widget.transaction.id,
        ownerUid: widget.ownerUid,
        newAmountPaisa: newAmountPaisa,
        reason: _reasonController.text.trim(),
        correctedBy: widget.ownerUid,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction corrected successfully.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Correction failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _formatAmount(int amountPaisa) {
    final rupees = amountPaisa ~/ 100;
    final paisa = (amountPaisa % 100).toString().padLeft(2, '0');
    return 'Rs. $rupees.$paisa';
  }

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Correct Transaction'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Original Transaction',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        transaction.type == TransactionType.creditGiven
                            ? 'Credit Given'
                            : 'Payment Received',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatAmount(transaction.amountPaisa),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (transaction.description != null &&
                          transaction.description!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Description: ${transaction.description}'),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Corrected Amount (Rs.)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter corrected amount',
                  prefixText: 'Rs. ',
                ),
                validator: (value) {
                  final amount = _parseAmount(value ?? '');

                  if (amount == null || amount <= 0) {
                    return 'Enter a valid amount greater than zero.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              const Text(
                'Reason for Correction',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Explain why this transaction is being corrected',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Correction reason is required.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveCorrection,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Correction',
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

