import 'package:expense/models/transaction.dart';
import 'package:expense/screen/pdf_generator.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';

class ExpenseDashboard extends StatefulWidget {
  const ExpenseDashboard({super.key});

  @override
  State<ExpenseDashboard> createState() => _ExpenseDashboardState();
}

class _ExpenseDashboardState extends State<ExpenseDashboard> {
  Color getTextColor(Color bgColor) {
    double brightness =
        (bgColor.red * 0.299 + bgColor.green * 0.587 + bgColor.blue * 0.114) /
        255;

    return brightness > 0.6 ? Colors.black : Colors.white;
  }

  int selectedTab = 1; // 0 = Week, 1 = Month, 2 = Year
  int typeIndex = 0; // 0 = Expenses, 1 = Income

  int chartType = 0; // 0 = Pie, 1 = Bar

  final List<String> types = ["Expenses", "Income"];
  Box<Transaction>? box; // Nullable per-user box
  String? userKey;
  DateTime? selectedDate; // Nullable variable to store selected date
  DateTime? startDate;
  DateTime? endDate;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userKey = user.uid;
      openUserBox(userKey!);
    }

    // Listen for auth changes
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        userKey = user.uid;
        openUserBox(userKey!);
      }
    });
  }

  /// Open Hive box per user
  Future<void> openUserBox(String uid) async {
    box = await Hive.openBox<Transaction>('transactions_$uid');
    if (mounted) setState(() {});
  }

  List<Transaction> getTransactions() {
    if (box == null) return [];

    final all = box!.values.toList();

    /// ✅ PRIORITY: Date Range Filter (override everything)
    if (startDate != null && endDate != null) {
      return all.where((t) {
        final txnDate = DateTime(t.date.year, t.date.month, t.date.day);

        final start = DateTime(
          startDate!.year,
          startDate!.month,
          startDate!.day,
        );

        final end = DateTime(endDate!.year, endDate!.month, endDate!.day);

        final isCorrectType =
            (typeIndex == 0 && t.type == "Expense") ||
            (typeIndex == 1 && t.type == "Income");

        return isCorrectType &&
            (txnDate.isAtSameMomentAs(start) || txnDate.isAfter(start)) &&
            (txnDate.isAtSameMomentAs(end) || txnDate.isBefore(end));
      }).toList();
    }

    /// 🔹 Normal filters (only when no range selected)
    final now = DateTime.now();
    List<Transaction> filtered;

    if (selectedTab == 0) {
      final weekAgo = now.subtract(const Duration(days: 7));
      filtered = all.where((t) => t.date.isAfter(weekAgo)).toList();
    } else if (selectedTab == 1) {
      filtered = all
          .where((t) => t.date.month == now.month && t.date.year == now.year)
          .toList();
    } else {
      filtered = all.where((t) => t.date.year == now.year).toList();
    }

    /// 🔹 Type filter
    if (typeIndex == 0) {
      filtered = filtered.where((t) => t.type == "Expense").toList();
    } else {
      filtered = filtered.where((t) => t.type == "Income").toList();
    }

    return filtered;
  }

  /// 🔹 Group transactions by category
  Map<String, double> groupData(List<Transaction> txns) {
    final Map<String, double> map = {};
    for (var t in txns) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  /// 🔹 Merge smaller categories into "Others"
  Map<String, double> mergeSmallCategories(
    Map<String, double> grouped,
    double total,
    int topCount,
  ) {
    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)); // Descending
    final Map<String, double> result = {};
    double othersTotal = 0;

    for (int i = 0; i < sorted.length; i++) {
      if (i < topCount) {
        result[sorted[i].key] = sorted[i].value;
      } else {
        othersTotal += sorted[i].value;
      }
    }

    if (othersTotal > 0) {
      result["Others"] = othersTotal;
    }

    return result;
  }

  MapEntry<String, double>? getTopCategory(Map<String, double> grouped) {
    if (grouped.isEmpty) return null;

    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.first;
  }

  String? getSpendingInsight() {
    if (box == null) return null;

    final all = box!.values.toList();
    final now = DateTime.now();

    // 🔹 Current month
    final current = all
        .where(
          (t) =>
              t.type == "Expense" &&
              t.date.month == now.month &&
              t.date.year == now.year,
        )
        .toList();

    // 🔹 Previous month
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevYear = now.month == 1 ? now.year - 1 : now.year;

    final previous = all
        .where(
          (t) =>
              t.type == "Expense" &&
              t.date.month == prevMonth &&
              t.date.year == prevYear,
        )
        .toList();

    final currentGrouped = groupData(current);
    final previousGrouped = groupData(previous);

    if (currentGrouped.isEmpty) return null;

    // 🔥 Find top current category
    final topCurrent = getTopCategory(currentGrouped);

    if (topCurrent == null) return null;

    final prevAmount = previousGrouped[topCurrent.key] ?? 0;

    if (topCurrent.value > prevAmount) {
      return "You spent more on ${topCurrent.key} this month";
    } else if (topCurrent.value < prevAmount) {
      return "You reduced spending on ${topCurrent.key}";
    } else {
      return "Your spending on ${topCurrent.key} is same as last month";
    }
  }

  /// 🔹 Generate distinct colors for pie chart
  List<Color> generateColors(int count) {
    Random random = Random();
    return List<Color>.generate(
      count,
      (index) => Color.fromARGB(
        255,
        random.nextInt(200) + 50,
        random.nextInt(200) + 50,
        random.nextInt(200) + 50,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (box == null) {
      // Show loader until Hive box is ready
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ValueListenableBuilder(
      valueListenable: box!.listenable(),
      builder: (context, Box<Transaction> box, _) {
        final txns = getTransactions();
        final grouped = groupData(txns);
        final total = grouped.values.fold(0.0, (a, b) => a + b);
        final topCategory = getTopCategory(grouped);
        final insight = getSpendingInsight();

        // Show top 4 categories, rest into "Others"
        final merged = mergeSmallCategories(grouped, total, 4);
        final entries = merged.entries.toList();
        final colors = generateColors(entries.length);

        return Scaffold(
          backgroundColor: const Color.fromARGB(255, 228, 228, 235),
          appBar: AppBar(
            automaticallyImplyLeading: false,
            centerTitle: true,
            backgroundColor: Colors.deepPurple,
            elevation: 5,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      typeIndex = (typeIndex - 1) % types.length;
                      if (typeIndex < 0) typeIndex += types.length;
                    });
                  },
                  child: const Icon(Icons.arrow_left, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Text(
                  types[typeIndex],
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      typeIndex = (typeIndex + 1) % types.length;
                    });
                  },
                  child: const Icon(Icons.arrow_right, color: Colors.white),
                ),
              ],
            ),

            actions: [
              IconButton(
                icon: const Icon(
                  Icons.calendar_today,
                  color: Colors.white,
                  size: 28,
                ),
                onPressed: () async {
                  final today = DateTime.now();

                  final pickedRange = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: today, // no future dates
                    initialDateRange: startDate != null && endDate != null
                        ? DateTimeRange(start: startDate!, end: endDate!)
                        : null,
                  );

                  if (pickedRange != null) {
                    setState(() {
                      startDate = pickedRange.start;
                      endDate = pickedRange.end;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "From: ${startDate!.toLocal()} \nTo: ${endDate!.toLocal()}",
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  /// Tabs
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: ["Week", "Month", "Year"].asMap().entries.map((
                        e,
                      ) {
                        int index = e.key;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => selectedTab = index),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selectedTab == index
                                    ? Colors.amber
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  e.value,
                                  style: TextStyle(
                                    color: selectedTab == index
                                        ? Colors.black
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text("Pie"),
                        selected: chartType == 0,
                        onSelected: (_) {
                          setState(() => chartType = 0);
                        },
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text("Graph"),
                        selected: chartType == 1,
                        onSelected: (_) {
                          setState(() => chartType = 1);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  /// Chart
                  Container(
                    height: 320,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).cardColor, // supports dark/light mode
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: total == 0
                        ? const Center(child: Text("No data"))
                        : chartType == 0
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  centerSpaceRadius: 90,
                                  sectionsSpace: 4,
                                  sections: List.generate(entries.length, (i) {
                                    final e = entries[i];
                                    final percent = (e.value / total) * 100;

                                    return PieChartSectionData(
                                      value: e.value,
                                      color: colors[i],
                                      title: "${percent.toStringAsFixed(0)}%",
                                      radius: 50,
                                      titleStyle: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: getTextColor(colors[i]),
                                        shadows: [
                                          Shadow(
                                            blurRadius: 800, //  fixed (was 800)
                                            color: Colors.black54,
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ),
                              ),

                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    typeIndex == 0
                                        ? "Total Expense"
                                        : "Total Income",
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    "₹${total.toStringAsFixed(0)}",
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,

                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                horizontalInterval: total / 5,
                                getDrawingHorizontalLine: (value) {
                                  return FlLine(
                                    color: Colors.grey.withOpacity(0.2),
                                    strokeWidth: 1,
                                  );
                                },
                              ),

                              borderData: FlBorderData(show: false),

                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize:
                                        40, // 👈 fixes shrinking issue
                                    interval: total / 5,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        "₹${value.toInt()}",
                                        style: const TextStyle(fontSize: 10),
                                      );
                                    },
                                  ),
                                ),

                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      if (value.toInt() >= entries.length)
                                        return const SizedBox();

                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          entries[value.toInt()].key,
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),

                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),

                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (group) => Colors.black,
                                  getTooltipItem:
                                      (group, groupIndex, rod, rodIndex) {
                                        return BarTooltipItem(
                                          "₹${rod.toY.toStringAsFixed(0)}",
                                          const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        );
                                      },
                                ),
                              ),

                              barGroups: List.generate(entries.length, (i) {
                                final e = entries[i];

                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: e.value,
                                      color: colors[i],
                                      width: 18,
                                      borderRadius: BorderRadius.circular(
                                        6,
                                      ), // 👈 smooth bars
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                  ),

                  const SizedBox(height: 20),

                  if (insight != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 15),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lightbulb, color: Colors.deepOrange),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              insight,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (topCategory != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 15),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.deepPurple, Colors.purpleAccent],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.trending_up,
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Top Spending",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  topCategory.key,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            "₹${topCategory.value.toStringAsFixed(0)}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              final txns = getTransactions();
                              generatePdf(txns, types[typeIndex], "Weekly");
                            },
                            child: const Text("Weekly PDF"),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              final txns = getTransactions();
                              generatePdf(txns, types[typeIndex], "Monthly");
                            },
                            child: const Text("Monthly PDF"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              final txns = getTransactions();
                              generatePdf(txns, types[typeIndex], "Yearly");
                            },
                            child: const Text("Yearly PDF"),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// ✅ FIXED LIST
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final e = entries[index];
                      final percent = e.value / (total == 0 ? 1 : total);
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: colors[index],
                                  child: const Icon(
                                    Icons.category,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    "${e.key} - ${(percent * 100).toStringAsFixed(1)}%",
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                Text(
                                  "₹${e.value.toStringAsFixed(0)}",
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: percent,
                              backgroundColor: Colors.grey[800],
                              color: colors[index],
                            ),
                          ],
                        ),
                      );
                    },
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
