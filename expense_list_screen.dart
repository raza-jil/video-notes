import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../services/expense_repository.dart';
import '../utils/error_helper.dart';
import 'expense_form_screen.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  final _repo = ExpenseRepository();
  late final Stream<List<Expense>> _stream = _repo.watchExpenses();
  String _search = '';
  String _filter = 'All';
  Future<bool> _confirmDelete(Expense e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('"${e.title}" will be permanently deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _delete(Expense e) async {
    if (!await _confirmDelete(e)) return;
    try {
      final result = await _repo.deleteExpense(e.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result == SaveResult.synced
              ? 'Expense deleted'
              : 'Expense deleted on this device. It will sync when the '
                  'connection to Firebase is working.')));
    } catch (err) {
      if (!mounted) return;
      await showFriendlyErrorDialog(context, err);
    }
  }

  void _openForm([Expense? e]) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => ExpenseFormScreen(expense: e)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Expenses'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // ---- Banner: shown while changes are waiting to upload ----
          StreamBuilder<bool>(
            stream: _repo.watchPendingSync(),
            builder: (context, snap) {
              if (snap.data != true) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: Colors.amber.shade100,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: const Row(
                  children: [
                    SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 12),
                    Expanded(
                        child: Text(
                            'Syncing changes... waiting for connection to Firebase.')),
                  ],
                ),
              );
            },
          ),
          // ---- Search box ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by title',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) =>
                  setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          // ---- Category filter ----
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: ['All', ...expenseCategories]
                  .map((c) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: _filter == c,
                          onSelected: (_) => setState(() => _filter = c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          // ---- Real-time list ----
          Expanded(
            child: StreamBuilder<List<Expense>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(friendlyError(snapshot.error!),
                        textAlign: TextAlign.center),
                  ));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data ?? [];
                if (all.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No expenses found. Add your first expense.'),
                    ),
                  );
                }
                final items = all.where((e) {
                  final matchSearch = e.title.toLowerCase().contains(_search);
                  final matchFilter = _filter == 'All' || e.category == _filter;
                  return matchSearch && matchFilter;
                }).toList();

                if (items.isEmpty) {
                  return const Center(child: Text('No matching expenses.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final e = items[i];
                    return Card(
                      child: ListTile(
                        title: Text(e.title),
                        subtitle: Text(
                            '${e.category}${e.isRecurring ? ' • Recurring' : ''}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Rs. ${e.amount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            IconButton(
                              tooltip: 'Delete',
                              icon:
                                  const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _delete(e),
                            ),
                          ],
                        ),
                        onTap: () => _openForm(e), // opens edit screen
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
