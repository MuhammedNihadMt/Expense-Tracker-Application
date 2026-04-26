import 'dart:convert';
import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart'; // ✅ added
import '../models/transaction.dart';

class GoalSavingsScreen extends StatefulWidget {
  const GoalSavingsScreen({super.key});

  @override
  State<GoalSavingsScreen> createState() => _GoalSavingsScreenState();
}

class _GoalSavingsScreenState extends State<GoalSavingsScreen> {
  Box<Transaction>? box;
  String? userKey;

  int touchedIndex = -1; // ✅ pie chart interaction

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userKey = user.uid;
      openBox(userKey!);
    }

    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        userKey = user.uid;
        openBox(userKey!);
      }
    });
  }

  Future<void> openBox(String uid) async {
    box = await Hive.openBox<Transaction>('transactions_$uid');
    if (mounted) setState(() {});
  }

  /// SAVE GOAL
  Future<void> saveGoal(String name, double amount) async {
    final pref = await SharedPreferences.getInstance();
    List<String> goals = pref.getStringList("goals") ?? [];

    goals.add(jsonEncode({"name": name, "target": amount}));

    await pref.setStringList("goals", goals);
  }

  /// GET GOALS
  Future<List<dynamic>> getGoals() async {
    final pref = await SharedPreferences.getInstance();
    List<String> goals = pref.getStringList("goals") ?? [];
    return goals.map((g) => jsonDecode(g)).toList();
  }

  /// ADD GOAL
  void openGoalDialog() {
    TextEditingController name = TextEditingController();
    TextEditingController amount = TextEditingController();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Set Saving Goal"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                keyboardType: TextInputType.text,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (newValue.text.startsWith(' ')) return oldValue;
                    return newValue;
                  }),
                ],
                decoration: const InputDecoration(hintText: "Goal name"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (newValue.text.startsWith(' ')) return oldValue;
                    return newValue;
                  }),
                ],
                decoration: const InputDecoration(hintText: "Target amount"),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                final goalName = name.text.trim();
                final goalAmount = double.tryParse(amount.text) ?? 0;

                if (goalName.isEmpty || goalAmount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Enter valid goal name and amount"),
                    ),
                  );
                  return;
                }

                await saveGoal(goalName, goalAmount);

                Navigator.pop(context);
                setState(() {});
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  /// DELETE GOAL
  Future<void> deleteGoal(int index) async {
    final pref = await SharedPreferences.getInstance();
    List<String> goals = pref.getStringList("goals") ?? [];

    goals.removeAt(index);
    await pref.setStringList("goals", goals);

    setState(() {});
  }

  /// PIE CHART DATA
  Map<String, double> getCategoryData(List<Transaction> txns) {
    Map<String, double> data = {};
    for (var t in txns) {
      if (t.type == "Saving") {
        data[t.category] = (data[t.category] ?? 0) + t.amount;
      }
    }
    return data;
  }

  /// 🎨 PIE CHART SECTIONS
  List<PieChartSectionData> buildSections(Map<String, double> data) {
    int i = 0;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
    ];

    return data.entries.map((e) {
      final isTouched = i == touchedIndex;

      final section = PieChartSectionData(
        color: colors[i % colors.length],
        value: e.value,
        title: isTouched ? "₹${e.value.toInt()}" : "",
        radius: isTouched ? 70 : 60,
        titleStyle: const TextStyle(color: Colors.white),
      );

      i++;
      return section;
    }).toList();
  }

  /// 🟦 LEGEND (NEW - shows color meaning)
  Widget buildLegend(Map<String, double> data) {
    int i = 0;

    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: data.entries.map((e) {
        final color = colors[i % colors.length];
        i++;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            /// 🔵 COLOR BOX
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),

            /// 📊 CATEGORY NAME
            Text("${e.key} (₹${e.value.toInt()})"),
          ],
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (box == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE4E4EB),
      appBar: AppBar(
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const AppText(
          name: 'Goals & Savings',
          color: Colors.white,
          size: 20,
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.edit, color: Colors.white),
                onPressed: openGoalDialog,
              ),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: box!.listenable(),
        builder: (context, Box<Transaction> box, _) {
          final allTxns = box.values.toList();
          final categoryData = getCategoryData(allTxns);

          return FutureBuilder(
            future: getGoals(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final goals = snapshot.data!;

              final goalNames = goals
                  .map((g) => (g["name"] ?? "").toString().toLowerCase())
                  .toSet();

              final savingsTxns = allTxns.where((t) {
                return t.type == "Saving" &&
                    t.category == "Goal" &&
                    goalNames.contains(t.goalName.toLowerCase());
              }).toList();

              final goalSavedAmount = goals.isNotEmpty
                  ? allTxns
                        .where(
                          (t) => t.type == "Saving" && t.category == "Goal",
                        )
                        .fold(0.0, (sum, t) => sum + t.amount)
                  : 0.0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    /// 🔥 PIE CHART
                    if (categoryData.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              "Savings Overview",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),

                            /// 📊 PIE CHART
                            SizedBox(
                              height: 200,
                              child: PieChart(
                                PieChartData(
                                  sections: buildSections(categoryData),
                                  pieTouchData: PieTouchData(
                                    touchCallback: (event, response) {
                                      setState(() {
                                        touchedIndex =
                                            response
                                                ?.touchedSection
                                                ?.touchedSectionIndex ??
                                            -1;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ),

                            /// ✅ LEGEND ADDED HERE
                            const SizedBox(height: 15),
                            buildLegend(categoryData),
                          ],
                        ),
                      ),

                    /// GOALS (UNCHANGED)
                    if (goals.isEmpty)
                      const Text("No goals yet. Add one using edit button"),

                    ...goals.asMap().entries.map((entry) {
                      int index = entry.key;
                      var goal = entry.value;

                      final goalName = goal["name"];
                      final target = goal["target"];

                      //  UPDATED: Calculate per-goal savings
                      double goalSavedAmount = allTxns
                          .where(
                            (t) =>
                                t.type == "Saving" &&
                                t.category == "Goal" &&
                                (t.goalName.toLowerCase() ==
                                    goalName.toLowerCase()),
                          ) // ✅ MATCH GOAL
                          .fold(0.0, (sum, t) => sum + t.amount);

                      //  UPDATED: Progress uses per-goal value
                      double progress = target == 0
                          ? 0
                          : (goalSavedAmount / target).clamp(0, 1);

                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.green.shade400, Colors.deepPurple],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.deepPurple.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.flag, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Text(
                                      goalName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                  ),
                                  onPressed: () => deleteGoal(index),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            //  UPDATED value
                            Text(
                              "₹$goalSavedAmount / ₹$target",
                              style: const TextStyle(color: Colors.white),
                            ),

                            const SizedBox(height: 12),

                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 10,
                                backgroundColor: Colors.white.withOpacity(0.3),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            Text(
                              "${(progress * 100).toStringAsFixed(1)}% completed",
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 20),

                    /// SAVINGS HISTORY (UNCHANGED)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Savings History",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (savingsTxns.isEmpty) const Text("No savings yet"),

                    ...savingsTxns.map((t) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(t.title),
                            Text(
                              "₹${t.amount}",
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
