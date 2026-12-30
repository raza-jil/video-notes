import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../services/expense_repository.dart';
import '../utils/error_helper.dart';

class ExpenseFormScreen extends StatefulWidget {
  final Expense? expense; // null = add, not null = edit
  const ExpenseFormScreen({super.key, this.expense});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = ExpenseRepository();

  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _category;
  late bool _isRecurring;
  bool _saving = false;

  bool get _isEdit => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    // Pre-fill with current values when editing
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(text: e == null ? '' : e.amount.toString());
    _note = TextEditingController(text: e?.note ?? '');
    _category = e?.category ?? expenseCategories.first;
    _isRecurring = e?.isRecurring ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  // ---------- Validators ----------
  String? _validateTitle(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Title is required';
    if (t.length < 2) return 'Title must be at least 2 characters';
    if (t.length > 50) return 'Title must be at most 50 characters';
    return null;
  }

  String? _validateAmount(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Amount is required';
    final n = double.tryParse(t);
    if (n == null) return 'Enter numbers only';
    if (n <= 0) return 'Amount must be greater than 0';
    if (n > 1000000) return 'Amount cannot exceed 1,000,000';
    return null;
  }

  String? _validateNote(String? v) {
    if ((v?.trim().length ?? 0) > 200) {
      return 'Note must be at most 200 characters';
    }
    return null;
  }

  // ---------- Save ----------
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return; // stop if any error
    setState(() => _saving = true);
    try {
      final item = Expense(
        id: widget.expense?.id,
        title: _title.text,
        amount: double.parse(_amount.text.trim()),
        category: _category,
        isRecurring: _isRecurring,
        note: _note.text,
      );
      final result = _isEdit
          ? await _repo.updateExpense(item)
          : await _repo.addExpense(item);

      if (!mounted) return;
      final done = _isEdit ? 'Expense updated' : 'Expense added';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(result == SaveResult.synced
              ? done
              : '$done on this device. It will upload automatically when '
                  'the connection to Firebase is working.')));
      Navigator.pop(context); // back to the list
    } catch (e, st) {
      debugPrint('SAVE ERROR: $e\n$st'); // copy this from the Run/Debug console
      if (!mounted) return;
      await showFriendlyErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Expense' : 'Add Expense')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                    labelText: 'Title', border: OutlineInputBorder()),
                validator: _validateTitle,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Amount (Rs.)', border: OutlineInputBorder()),
                validator: _validateAmount,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                    labelText: 'Category', border: OutlineInputBorder()),
                items: expenseCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Recurring expense'),
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    border: OutlineInputBorder()),
                validator: _validateNote,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  // null = button is disabled while saving
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_isEdit ? 'Update' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
