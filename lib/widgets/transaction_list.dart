import 'package:expense/models/transaction.dart';
import 'package:expense/screen/add_transaction_screen.dart';
import 'package:expense/screen/details_screen.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

class TransactionList extends StatelessWidget {
  final List<Transaction> transactions;
  final Box<Transaction> box; // Pass the per-user box from parent

  const TransactionList({
    super.key,
    required this.transactions,
    required this.box,
  });

  /// Confirm before deleting a transaction
  Future<void> confirmAndDelete(BuildContext context, Transaction txn) async {
    final confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText(name: "Delete Transaction"),
        content: const AppText(
          name: "Are you sure you want to delete this transaction?",
          fontWeight: FontWeight.w400,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText(name: 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText(name: 'Delete', color: Colors.red),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await txn.delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: AppText(name: "Transaction deleted", color: Colors.white),
        ),
      );
    }
  }

  /// Edit a transaction
  Future<void> updateTransaction(BuildContext context, Transaction txn) async {
    final updated = await Navigator.push<Transaction>(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: txn),
      ),
    );

    if (updated != null) {
      txn
        ..title = updated.title
        ..amount = updated.amount
        ..date = updated.date
        ..type = updated.type;

      await txn.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Center(child: AppText(name: "No Transactions yet"));
    }

    return ListView.builder(
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final txn = transactions[index];

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailsScreen(transaction: txn),
              ),
            );
          },
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: txn.type == "Income"
                    ? Colors.green
                    : txn.type == "Saving"
                    ? Colors.orange
                    : Colors.red,
                child: Icon(
                  txn.type == "Income"
                      ? Icons.arrow_upward
                      : txn.type == "Saving"
                      ? Icons.savings
                      : Icons.arrow_downward,
                  color: Colors.white,
                ),
              ),
              title: AppText(name: txn.title, fontWeight: FontWeight.bold),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat.yMMMd().format(txn.date),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(
                    name:
                        '${txn.type == "Income"
                            ? '+ '
                            : txn.type == "Saving"
                            ? '+ '
                            : '- '}₹${txn.amount.toStringAsFixed(2)}',
                    fontWeight: FontWeight.bold,

                    // 🔥 UPDATED COLOR LOGIC
                    color: txn.type == "Income"
                        ? Colors.green
                        : txn.type == "Saving"
                        ? Colors
                              .orange // ✅ SAVING COLOR
                        : Colors.red,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (value) {
                      if (value == 'edit') {
                        updateTransaction(context, txn);
                      } else if (value == 'delete') {
                        confirmAndDelete(context, txn);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, color: Colors.blue),
                            SizedBox(width: 8),
                            AppText(name: 'Edit'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            AppText(name: "Delete"),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
