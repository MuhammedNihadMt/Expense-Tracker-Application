import 'package:expense/models/transaction.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

class IncomeBudgetScreen extends StatefulWidget {
  const IncomeBudgetScreen({super.key});

  @override
  State<IncomeBudgetScreen> createState() => _IncomeBudgetScreenState();
}

class _IncomeBudgetScreenState extends State<IncomeBudgetScreen> {
  Box<Transaction>? box;
  double budget = 0;

  String selectedType = "Income";

  final TextEditingController _budgetController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadBox();
    loadBudget();
  }

  Future<void> loadBox() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      box = await Hive.openBox<Transaction>('transactions_${user.uid}');
      setState(() {});
    }
  }

  Future<void> loadBudget() async {
    final pref = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      setState(() {
        budget = pref.getDouble('budget_${user.uid}') ?? 0;
      });
    }
  }

  Future<void> saveBudget(double value) async {
    final pref = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await pref.setDouble('budget_${user.uid}', value);
    }
  }

  void showBudgetDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Set Budget"),
        content: TextField(
          controller: _budgetController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "Enter amount",
            prefixIcon: Icon(Icons.currency_rupee),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final value = double.tryParse(_budgetController.text);
              if (value == null) return;

              await saveBudget(value);

              setState(() {
                budget = value;
              });

              _budgetController.clear();
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  double getTotalIncome(List<Transaction> list) =>
      list.where((t) => t.type == "Income").fold(0, (s, t) => s + t.amount);

  double getTotalExpense(List<Transaction> list) =>
      list.where((t) => t.type == "Expense").fold(0, (s, t) => s + t.amount);

  @override
  Widget build(BuildContext context) {
    if (box == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: const AppText(
          name: 'Income & Budget',
          color: Colors.white,
          size: 20,
        ),

        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: box!.listenable(),
        builder: (context, Box<Transaction> box, _) {
          final transactions = box.values.toList();

          final income = getTotalIncome(transactions);
          final expense = getTotalExpense(transactions);
          final remaining = budget - expense;

          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (budget > 0 && expense > budget) {
              final pref = await SharedPreferences.getInstance();
              final user = FirebaseAuth.instance.currentUser;

              // prevent duplicate alert
              bool alreadyShown =
                  pref.getBool('budget_notified_${user?.uid}') ?? false;

              if (!alreadyShown) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.white,
                    content: Text(
                      "🚨 Budget exceeded! Control your spending",
                      style: TextStyle(
                        color: Colors.black,
                      ), // ✅ text color change
                    ),
                  ),
                );

                await pref.setBool('budget_notified_${user?.uid}', true);
              }
            }
            if (budget > 0 && expense <= budget) {
              final pref = await SharedPreferences.getInstance();
              final user = FirebaseAuth.instance.currentUser;

              await pref.setBool('budget_notified_${user?.uid}', false);
            }
          });

          List<Transaction> filteredList;

          if (selectedType == "Income") {
            filteredList = transactions
                .where((t) => t.type == "Income")
                .toList();
          } else if (selectedType == "Expense") {
            filteredList = transactions
                .where((t) => t.type == "Expense")
                .toList();
          } else {
            filteredList = transactions;
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 🔥 BEAUTIFUL SUMMARY
                Row(
                  children: [
                    buildCard("Income", income, Colors.green, "Income"),
                    buildCard("Expense", expense, Colors.red, "Expense"),
                    buildCard("Balance", remaining, Colors.blue, "All"),
                  ],
                ),

                const SizedBox(height: 20),

                // 🔥 BUDGET BUTTON
                ElevatedButton.icon(
                  onPressed: showBudgetDialog,
                  icon: const Icon(Icons.account_balance_wallet),
                  label: const Text("Set Budget"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                  ),
                ),

                const SizedBox(height: 20),

                // 🔥 PROGRESS
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Budget Usage: ₹${expense.toStringAsFixed(0)} / ₹${budget.toStringAsFixed(0)}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: budget == 0 ? 0 : (expense / budget).clamp(0, 1),
                        minHeight: 12,
                        backgroundColor: Colors.grey[300],
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // 🔥 LIST
                Expanded(
                  child: filteredList.isEmpty
                      ? const Center(child: Text("No data available"))
                      : ListView.builder(
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            final txn = filteredList[index];

                            final isIncome = txn.type == "Income";

                            return Card(
                              color: Colors.white,
                              elevation: 4,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isIncome
                                      ? Colors.green.withOpacity(0.2)
                                      : Colors.red.withOpacity(0.2),
                                  child: Icon(
                                    isIncome
                                        ? Icons
                                              .arrow_upward // ✅ FIXED
                                        : Icons.arrow_downward, // ✅ FIXED
                                    color: isIncome ? Colors.green : Colors.red,
                                  ),
                                ),
                                title: Text(txn.title),
                                subtitle: Text(txn.category),
                                trailing: Text(
                                  "₹ ${txn.amount}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isIncome ? Colors.green : Colors.red,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // 🔥 MODERN CARD
  Widget buildCard(String title, double value, Color color, String type) {
    final isSelected = selectedType == type;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedType = type;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.all(5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                "₹ ${value.toStringAsFixed(0)}",
                style: TextStyle(
                  color: isSelected ? Colors.white : color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
