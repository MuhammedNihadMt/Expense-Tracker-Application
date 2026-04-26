import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/transaction.dart';

class SummaryDetailScreen extends StatefulWidget {
  final List<Transaction> transactions;

  const SummaryDetailScreen({super.key, required this.transactions});

  @override
  State<SummaryDetailScreen> createState() => _SummaryDetailScreenState();
}

class _SummaryDetailScreenState extends State<SummaryDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final income = widget.transactions
        .where((e) => e.type == 'Income')
        .fold<double>(0, (sum, t) => sum + t.amount);

    final expense = widget.transactions
        .where((e) => e.type == 'Expense')
        .fold<double>(0, (sum, t) => sum + t.amount);

    final saving = widget.transactions
        .where((e) => e.type == 'Saving')
        .fold<double>(0, (sum, t) => sum + t.amount);

    final balance = income - expense;

    final spots = <FlSpot>[
      FlSpot(0, income),
      FlSpot(1, expense),
      FlSpot(2, balance),
      FlSpot(3, saving),
    ];

    final maxValue = [income, expense, saving, balance]
        .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      appBar: AppBar(
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const AppText(
          name: 'Summary Details',
          color: Colors.white,
          size: 20,
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🟦 BEAUTIFUL OVERVIEW CARD
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Overview",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  _overviewRow("Income", income, Colors.green),
                  const SizedBox(height: 8),

                  _overviewRow("Expense", expense, Colors.red),
                  const SizedBox(height: 8),

                  _overviewRow("Saving", saving, Colors.orange),
                  const SizedBox(height: 8),

                  const Divider(),

                  _overviewRow(
                    "Balance",
                    balance,
                    balance >= 0 ? Colors.blue : Colors.red,
                    isBold: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Income vs Expense vs Balance vs Saving",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // 📊 CHART BOX
            Container(
              padding: const EdgeInsets.all(12),
              height: 320,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxValue + (maxValue * 0.2),

                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),

                  titlesData: FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),

                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        interval: maxValue / 5,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          return LineTooltipItem(
                            "₹${spot.y.toStringAsFixed(0)}",
                            const TextStyle(color: Colors.white),
                          );
                        }).toList();
                      },
                    ),
                  ),

                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      dotData: FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🟢 OVERVIEW ROW WIDGET
  Widget _overviewRow(
    String title,
    double value,
    Color color, {
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        ),

        Text(
          "₹${value.toStringAsFixed(0)}",
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}