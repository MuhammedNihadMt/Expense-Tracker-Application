import 'package:expense/widgets/apptext.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String filter = "All";

  List<Transaction> applyFilter(List<Transaction> list) {
    final now = DateTime.now();

    if (filter == "Today") {
      return list
          .where(
            (t) =>
                t.date.day == now.day &&
                t.date.month == now.month &&
                t.date.year == now.year,
          )
          .toList();
    } else if (filter == "Month") {
      return list
          .where((t) => t.date.month == now.month && t.date.year == now.year)
          .toList();
    }
    return list;
  }

  /// 🔥 SHOW DETAILS BOTTOM SHEET
  void showDetails(BuildContext context, List<Transaction> list, String type) {
    final filtered = list.where((t) => t.type == type).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            children: [
              Text(
                "$type Transactions",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),

              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text("No data"))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final t = filtered[index];

                          return Card(
                            child: ListTile(
                              title: Text(t.title),
                              subtitle: Text(
                                "${t.category} • ${DateFormat.yMMMd().format(t.date)}",
                              ),
                              trailing: Text(
                                "₹${t.amount.toStringAsFixed(2)}",
                                style: TextStyle(
                                  color: type == "Income"
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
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
    );
  }

  void showBalanceDetails(BuildContext context, List<Transaction> list) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        double income = 0;
        double expense = 0;

        for (var t in list) {
          if (t.type == "Income") {
            income += t.amount;
          } else {
            expense += t.amount;
          }
        }

        double balance = income - expense;

        return Container(
          padding: const EdgeInsets.all(16),
          height: MediaQuery.of(context).size.height * 0.4,
          child: Column(
            children: [
              const Text(
                "Balance Summary",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              ListTile(
                title: const Text("Total Income"),
                trailing: Text(
                  "₹${income.toStringAsFixed(2)}",
                  style: const TextStyle(color: Colors.green),
                ),
              ),

              ListTile(
                title: const Text("Total Expense"),
                trailing: Text(
                  "₹${expense.toStringAsFixed(2)}",
                  style: const TextStyle(color: Colors.red),
                ),
              ),

              const Divider(),

              ListTile(
                title: const Text("Balance"),
                trailing: Text(
                  "₹${balance.toStringAsFixed(2)}",
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<Transaction>(
      'transactions_${FirebaseAuth.instance.currentUser!.uid}',
    );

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
          name: 'Reports & Analytics',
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
        valueListenable: box.listenable(),
        builder: (context, Box<Transaction> box, _) {
          final all = box.values.toList();
          final transactions = applyFilter(all);

          double income = 0;
          double expense = 0;

          for (var t in transactions) {
            if (t.type == "Income") {
              income += t.amount;
            } else {
              expense += t.amount;
            }
          }

          double balance = income - expense;
          // double total = income + expense;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  /// FILTER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: ["All", "Today", "Month"].map((e) {
                      return ChoiceChip(
                        label: Text(e),
                        selected: filter == e,
                        onSelected: (_) => setState(() => filter = e),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 15),

                  /// 🔥 CLICKABLE CARDS
                  buildCard(
                    "Income",
                    income,
                    Colors.green,
                    () => showDetails(context, transactions, "Income"),
                  ),

                  buildCard(
                    "Expense",
                    expense,
                    Colors.red,
                    () => showDetails(context, transactions, "Expense"),
                  ),

                  buildCard(
                    "Balance",
                    balance,
                    Colors.blue,
                    () => showBalanceDetails(context, transactions),
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    height: 300,
                    child: income == 0 && expense == 0
                        ? const Center(child: Text("No data for chart"))
                        : BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: (income > expense ? income : expense) * 1.2,
                              gridData: FlGridData(
                                show: false,
                              ), // ✅ remove grid lines
                              barTouchData: BarTouchData(enabled: true),
                              titlesData: FlTitlesData(
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: false,
                                  ), // top removed
                                ),

                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      switch (value.toInt()) {
                                        case 0:
                                          return const Text("Income");
                                        case 1:
                                          return const Text("Expense");
                                        case 2:
                                          return const Text("Balance");
                                        default:
                                          return const Text("");
                                      }
                                    },
                                  ),
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              barGroups: [
                                BarChartGroupData(
                                  x: 0,
                                  barRods: [
                                    BarChartRodData(
                                      toY: income,
                                      color: Colors.green,
                                      width: 25,
                                    ),
                                  ],
                                ),
                                BarChartGroupData(
                                  x: 1,
                                  barRods: [
                                    BarChartRodData(
                                      toY: expense,
                                      color: Colors.red,
                                      width: 25,
                                    ),
                                  ],
                                ),
                                BarChartGroupData(
                                  x: 2,
                                  barRods: [
                                    BarChartRodData(
                                      toY: balance,
                                      color: Colors.blue,
                                      width: 25,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 🔥 CARD WITH ON TAP
  Widget buildCard(
    String title,
    double amount,
    Color color,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: ListTile(
          title: Text(title),
          trailing: Text(
            "₹ ${amount.toStringAsFixed(2)}",
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
