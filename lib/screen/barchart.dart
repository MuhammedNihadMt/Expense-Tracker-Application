import 'package:expense/models/transaction.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class MangoPieChart extends StatefulWidget {
  final List<Transaction> transaction;

  const MangoPieChart({super.key, required this.transaction});

  @override
  State<MangoPieChart> createState() => _MangoPieChartState();
}

class _MangoPieChartState extends State<MangoPieChart> {
  String selectedType = "Income"; // default selection

  @override
  Widget build(BuildContext context) {
    final incomeList =
        widget.transaction.where((t) => t.type == "Income").toList();
    final expenseList =
        widget.transaction.where((t) => t.type == "Expense").toList();

    final income = incomeList.fold<double>(0, (s, t) => s + t.amount);
    final expense = expenseList.fold<double>(0, (s, t) => s + t.amount);
    final total = income + expense;

    final selectedList =
        selectedType == "Income" ? incomeList : expenseList;

    final grouped = _groupByTitle(selectedList);

    return SingleChildScrollView(
      child: Container(
        constraints: BoxConstraints(minHeight: 150),
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            /// TITLE
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Income vs Expense",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
      
            const SizedBox(height: 20),
      
            /// PIE CHART
            SizedBox(
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      centerSpaceRadius: 60,
                      sectionsSpace: 3,
      
                      /// 👉 CLICK HANDLER
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (response != null &&
                              response.touchedSection != null) {
                            final index = response
                                .touchedSection!.touchedSectionIndex;
      
                            setState(() {
                              selectedType =
                                  index == 0 ? "Income" : "Expense";
                            });
                          }
                        },
                      ),
      
                      sections: [
                        _section(
                          value: income,
                          color: Colors.green,
                          isSelected: selectedType == "Income",
                        ),
                        _section(
                          value: expense,
                          color: Colors.red,
                          isSelected: selectedType == "Expense",
                        ),
                      ],
                    ),
                  ),
      
                  /// CENTER TEXT
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Total",
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text("₹${total.toStringAsFixed(0)}",
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            ),
      
            const SizedBox(height: 20),
      
            /// SELECTED TITLE
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                selectedType,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selectedType == "Income"
                      ? Colors.green
                      : Colors.red,
                ),
              ),
            ),
      
            const SizedBox(height: 8),
      
            /// LIST BASED ON CLICK
            if (grouped.isEmpty)
              const Text("No data")
            else
              ...grouped.entries.map((e) => _typeTile(
                    e.key,
                    e.value,
                    selectedType == "Income"
                        ? Colors.green
                        : Colors.red,
                  )),
          ],
        ),
      ),
    );
  }

  /// GROUP BY TITLE
  Map<String, double> _groupByTitle(List<Transaction> list) {
    final Map<String, double> data = {};
    for (var t in list) {
      final key = t.title; // your type name
      data[key] = (data[key] ?? 0) + t.amount;
    }
    return data;
  }

  /// PIE SECTION WITH SELECTION EFFECT
  PieChartSectionData _section({
    required double value,
    required Color color,
    required bool isSelected,
  }) {
    return PieChartSectionData(
      value: value,
      color: color,
      radius: isSelected ? 60 : 50, // 🔥 highlight effect
      title: value == 0 ? "" : "₹${value.toStringAsFixed(0)}",
      titleStyle: const TextStyle(
        fontSize: 10,
        color: Colors.white,
      ),
    );
  }

  /// TYPE TILE
  Widget _typeTile(String title, double amount, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 4, backgroundColor: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title),
          ),
          Text(
            "₹${amount.toStringAsFixed(0)}",
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}