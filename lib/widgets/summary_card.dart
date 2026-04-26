import 'package:expense/widgets/summary_details_screen.dart';
import 'package:flutter/material.dart';
import '../models/transaction.dart';

class SummaryCard extends StatelessWidget {
  final List<Transaction> transactions;
  const SummaryCard({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    final income = transactions
        .where((e) => e.type == 'Income')
        .fold<double>(0, (sum, t) => sum + t.amount);

    final expense = transactions
        .where((e) => e.type == 'Expense')
        .fold<double>(0, (sum, t) => sum + t.amount);

    // ✅ NEW: Saving calculation added
    final saving = transactions
        .where((e) => e.type == 'Saving')
        .fold<double>(0, (sum, t) => sum + t.amount);

    final balance = income - expense;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SummaryDetailScreen(transactions: transactions),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: balance >= 0
                ? [Colors.green.shade400, Colors.deepPurple]
                : [Colors.red.shade400, Colors.red.shade700],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Total Balance",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 8),

            Text(
              "₹$balance",
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 20),

            // ✅ UPDATED: Added Saving card here
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMiniCard(
                  title: "Income",
                  value: income,
                  icon: Icons.arrow_upward,
                  color: Colors.white,
                ),
                _buildMiniCard(
                  title: "Expense",
                  value: expense,
                  icon: Icons.arrow_downward,
                  color: Colors.white,
                ),
                _buildMiniCard(
                  title: "Saving",
                  value: saving,
                  icon: Icons.savings,
                  color: Colors.white,
                ),
              ],
            ),

            const SizedBox(height: 10),

            const Center(
              child: Text(
                "Tap to see analysis",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniCard({
    required String title,
    required double value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              "₹$value",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}