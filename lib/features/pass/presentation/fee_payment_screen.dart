import 'package:flutter/material.dart';

import '../data/bus_pass_repository.dart';
import '../models/bus_pass.dart';

/// Records the semester fee as paid for a bus pass.
///
/// The student enters the amount they paid and how they paid it; on
/// confirm the pass is saved as paid and valid for one semester from
/// today. This records the payment on this device — it does not move money
/// and does not talk to the university, so the screen says so plainly.
class FeePaymentScreen extends StatefulWidget {
  const FeePaymentScreen({required this.pass, super.key});

  final BusPass pass;

  @override
  State<FeePaymentScreen> createState() => _FeePaymentScreenState();
}

class _FeePaymentScreenState extends State<FeePaymentScreen> {
  final BusPassRepository _repository = const BusPassRepository();
  late final TextEditingController _amountController;
  String _method = BusPass.paymentMethods.first;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.pass.feeAmountPkr.toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _confirmPayment() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter the fee amount in rupees.');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final paid = widget.pass.recordPayment(
      amount: amount,
      method: _method,
      paidAt: DateTime.now(),
    );
    await _repository.savePass(paid);
    if (!mounted) return;
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Fee recorded — your pass is active until ${paid.validUntilLabel}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay semester fee')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.pass.studentName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${widget.pass.routeName} • ${widget.pass.semesterLabel}',
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This records the payment on this phone so your pass '
                      'shows as active. It does not move money — pay the '
                      'university first, then record it here.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount paid (Rs.)',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(
                labelText: 'Paid via',
                border: OutlineInputBorder(),
              ),
              items: BusPass.paymentMethods
                  .map(
                    (method) => DropdownMenuItem<String>(
                      value: method,
                      child: Text(method),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _method = value);
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _confirmPayment,
              child: const Text('Record fee as paid'),
            ),
          ],
        ),
      ),
    );
  }
}
