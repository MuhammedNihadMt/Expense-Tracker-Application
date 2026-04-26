import 'dart:async';
import 'package:expense/models/chat_message.dart';
import 'package:expense/models/transaction.dart';
import 'package:expense/screen/add_transaction_screen.dart';
import 'package:expense/screen/ai_service.dart';
import 'package:expense/screen/pref_keys.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:expense/widgets/summary_card.dart';
import 'package:expense/widgets/textfieldcustom.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/transaction_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  String _sortType = "Newest";

  List<Transaction> sortTransactions(List<Transaction> list) {
    final sorted = List<Transaction>.from(list);

    switch (_sortType) {
      case "Newest":
        sorted.sort((a, b) => b.date.compareTo(a.date));
        break;

      case "Oldest":
        sorted.sort((a, b) => a.date.compareTo(b.date));
        break;

      case "Highest":
        sorted.sort((a, b) => b.amount.compareTo(a.amount));
        break;

      case "Lowest":
        sorted.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }

    return sorted;
  }

  List<ChatMessage> messages = [];
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      messages.add(ChatMessage(text: text, isUser: true));
      messages.add(ChatMessage(text: "Typing...", isUser: false));
    });

    _chatController.clear();

    try {
      String reply = await AIService.sendMessage(text);

      setState(() {
        messages.removeLast();

        messages.add(
          ChatMessage(
            text: reply.isNotEmpty ? reply : "No response from AI",
            isUser: false,
          ),
        );
      });
    } catch (e) {
      setState(() {
        messages.removeLast();
        messages.add(ChatMessage(text: "Something went wrong", isUser: false));
      });
    }

    await Future.delayed(const Duration(milliseconds: 100));

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  void setDefaultCurrency() async {
    final pref = await SharedPreferences.getInstance();

    if (!pref.containsKey("baseCurrency")) {
      await pref.setString("baseCurrency", "INR");
    }
  }

  void openCurrencyConverter() {
    String fromCurrency = "INR";
    String toCurrency = "USD";
    TextEditingController amountController = TextEditingController();

    double result = 0;

    Map<String, double> rates = {
      "INR": 1,
      "USD": 92.60,
      "EUR": 108.93,
      "GBP": 125.24,
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            void convert() {
              double amount = double.tryParse(amountController.text) ?? 0;

              double inInr = amount * rates[fromCurrency]!; // convert to INR
              double converted = inInr / rates[toCurrency]!; // INR → target

              setState(() {
                result = converted; // ✅ IMPORTANT
              });
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Currency Converter",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Amount"),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DropdownButton(
                        value: fromCurrency,
                        items: rates.keys.map((e) {
                          return DropdownMenuItem(value: e, child: Text(e));
                        }).toList(),
                        onChanged: (v) {
                          setState(() => fromCurrency = v!);
                        },
                      ),

                      const Icon(Icons.swap_horiz),

                      DropdownButton(
                        value: toCurrency,
                        items: rates.keys.map((e) {
                          return DropdownMenuItem(value: e, child: Text(e));
                        }).toList(),
                        onChanged: (v) {
                          setState(() => toCurrency = v!);
                        },
                      ),
                    ],
                  ),

                  ElevatedButton(
                    onPressed: convert,
                    child: const Text("Convert"),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    "Result: ${result.toStringAsFixed(2)} $toCurrency",
                    style: const TextStyle(fontSize: 18),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void openChatBox() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              const Text(
                "AI Assistant",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];

                    return Align(
                      alignment: msg.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(12),

                        // ✅ YOUR ORIGINAL CHAT DESIGN
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? Colors.deepPurple
                              : Colors.grey[200],
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: msg.isUser
                                ? const Radius.circular(16)
                                : const Radius.circular(0),
                            bottomRight: msg.isUser
                                ? const Radius.circular(0)
                                : const Radius.circular(16),
                          ),
                        ),

                        child: Text(
                          msg.text,
                          style: TextStyle(
                            color: msg.isUser ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        decoration: InputDecoration(
                          hintText: "Ask something...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.deepPurple),
                      onPressed: () {
                        sendMessage(_chatController.text);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void openCalculator() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        String input = '';
        String result = '0';

        void calculate() {
          try {
            final expression = input.replaceAll('×', '*').replaceAll('÷', '/');
            final res = _evaluateExpression(expression);
            result = res.toString();
          } catch (e) {
            result = 'Error';
          }
        }

        return StatefulBuilder(
          builder: (context, setState) {
            void onButtonClick(String value) {
              setState(() {
                if (value == 'C') {
                  input = '';
                  result = '0';
                } else if (value == '=') {
                  calculate();
                } else {
                  input += value;
                }
              });
            }

            Widget button(String text) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: ElevatedButton(
                    onPressed: () => onButtonClick(text),
                    child: Text(text, style: const TextStyle(fontSize: 18)),
                  ),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Display
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          input,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          result,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Buttons
                  Row(
                    children: [
                      button('7'),
                      button('8'),
                      button('9'),
                      button('÷'),
                    ],
                  ),
                  Row(
                    children: [
                      button('4'),
                      button('5'),
                      button('6'),
                      button('×'),
                    ],
                  ),
                  Row(
                    children: [
                      button('1'),
                      button('2'),
                      button('3'),
                      button('-'),
                    ],
                  ),
                  Row(
                    children: [
                      button('0'),
                      button('.'),
                      button('='),
                      button('+'),
                    ],
                  ),
                  Row(children: [button('C')]),
                ],
              ),
            );
          },
        );
      },
    );
  }

  double convertToINR(double amount, String currency) {
    Map<String, double> rates = {"INR": 1, "USD": 83, "EUR": 90, "GBP": 105};

    return amount * (rates[currency] ?? 1);
  }

  double _evaluateExpression(String expression) {
    final exp = expression.replaceAll(' ', '');
    final tokens = RegExp(
      r'(\d+\.?\d*|[\+\-\*/])',
    ).allMatches(exp).map((e) => e.group(0)!).toList();

    double result = double.parse(tokens[0]);

    for (int i = 1; i < tokens.length; i += 2) {
      String op = tokens[i];
      double next = double.parse(tokens[i + 1]);

      if (op == '+') result += next;
      if (op == '-') result -= next;
      if (op == '*') result *= next;
      if (op == '/') result /= next;
    }

    return result;
  }

  ValueNotifier<DateTime?> selectedDateNotifier = ValueNotifier(null);
  final _searchController = TextEditingController();
  Box<Transaction>? box;

  String username = 'User';
  String? userKey;

  Timer? reminderTimer;
  List<String> notifications = [];

  bool _isCheckingBudget = false;
  bool _budgetNotificationDismissed = false;

  bool dailyReminder = false;
  bool transactionAlert = true;
  bool budgetAlert = true;

  Future<void> _loadSwitchValues() async {
    final pref = await SharedPreferences.getInstance();

    setState(() {
      dailyReminder = pref.getBool("dailyReminder") ?? false;
      transactionAlert = pref.getBool("transactionAlert") ?? true;
      budgetAlert = pref.getBool("budgetAlert") ?? true;
    });
  }

  void _initReminder() async {
    if (!mounted) return;
    final pref = await SharedPreferences.getInstance();
    bool enabled = pref.getBool("dailyReminder") ?? false;

    if (enabled) {
      startReminderTimer();
    } else {
      stopReminderTimer(); // 🔥 ADD THIS
    }
  }

  Future<void> loadNotifications() async {
    final pref = await SharedPreferences.getInstance();

    final list = pref.getStringList(PrefKeys.notificationsList) ?? <String>[];

    if (!mounted) return;

    setState(() {
      notifications = list;
    });
  }

  void startReminderTimer() async {
    final pref = await SharedPreferences.getInstance();

    final enabled = pref.getBool("dailyReminder") ?? false;
    if (!enabled) return;

    reminderTimer?.cancel();

    reminderTimer = Timer.periodic(const Duration(hours: 1), (timer) async {
      final pref = await SharedPreferences.getInstance();

      final isOn = pref.getBool("dailyReminder") ?? false;
      if (!isOn) {
        timer.cancel();
        return;
      }

      final now = DateTime.now();
      final key = "${now.year}-${now.month}-${now.day}-${now.hour}";

      final last = pref.getString("lastReminderTime");

      if (last != key) {
        await pref.setString("lastReminderTime", key);
        addNotification(
          "⏰ Reminder: Record your transactions and manage your budget better 📊",
        );
      }
    });
  }

  void stopReminderTimer() {
    reminderTimer?.cancel();
    reminderTimer = null;
  }

  Future<void> addNotification(String message) async {
    final pref = await SharedPreferences.getInstance();

    final list = pref.getStringList(PrefKeys.notificationsList) ?? [];

    list.insert(0, message);

    await pref.setStringList(PrefKeys.notificationsList, list);

    if (!mounted) return;

    setState(() {
      notifications = List<String>.from(list);
    });
  }

  Future<void> addTransaction(Transaction txn) async {
    if (userKey == null || box == null) {
      debugPrint("❌ SAVE FAILED: userKey=$userKey box=$box");
      return;
    }

    await box!.add(txn);
    debugPrint("✅ Transaction saved successfully");

    final pref = await SharedPreferences.getInstance();
    bool transactionAlert = pref.getBool('transactionAlert') ?? true;

    if (transactionAlert) {
      String message;

      if (txn.type == "Expense") {
        message = "💸 Expense added: ₹${txn.amount}";
      } else if (txn.type == "Income") {
        message = "💰 Income added: ₹${txn.amount}";
      } else if (txn.type == "Saving") {
        message = "🏦 You saved ₹${txn.amount}! Keep going 💪";
      } else {
        message = "📌 Transaction added: ₹${txn.amount}";
      }

      await addNotification(message);
    }
  }

  void clearBudgetNotification() {
    setState(() {
      notifications.remove("Budget exceeded! You crossed limit 🚨");
    });
  }

  // 🔔 OPEN NOTIFICATIONS
  void openNotifications() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return ListView(
              children: [
                // 🧹 CLEAR ALL BUTTON
                ListTile(
                  leading: const Icon(Icons.clear, color: Colors.red),
                  title: const Text("Clear all notifications"),
                  onTap: () async {
                    final pref = await SharedPreferences.getInstance();

                    await pref.remove(PrefKeys.notificationsList);

                    setState(() {
                      notifications.clear();
                      _budgetNotificationDismissed = true; // 👈 ADD THIS HERE
                    });

                    setModalState(() {}); // refresh bottom sheet UI
                    await Future.delayed(const Duration(milliseconds: 200));
                    Navigator.pop(context); // close sheet

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Notifications cleared")),
                    );
                  },
                ),

                const Divider(),

                // 🔔 LIST
                if (notifications.isEmpty)
                  const ListTile(title: Text("No notifications"))
                else
                  ...notifications.map((msg) {
                    return ListTile(
                      leading: const Icon(Icons.warning, color: Colors.red),
                      title: Text(msg),

                      // ✅ ADDED: tap to remove single notification
                      onTap: () {
                        setState(() {
                          notifications.remove(msg);
                        });

                        setModalState(() {}); // refresh bottom sheet UI

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Notification removed")),
                        );
                      },
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }

  // 🚨 CHECK BUDGET
  Future<void> checkBudgetExceeded(double totalExpense) async {
    if (_isCheckingBudget) return;
    _isCheckingBudget = true;

    try {
      final pref = await SharedPreferences.getInstance();
      final user = FirebaseAuth.instance.currentUser;

      bool isEnabled = pref.getBool('budgetAlert') ?? true;
      double budget = pref.getDouble('budget_${user?.uid}') ?? 0;

      print("Budget: $budget | Expense: $totalExpense");

      // 🚨 OVER BUDGET
      if (isEnabled &&
          budget > 0 &&
          totalExpense > budget &&
          !_budgetNotificationDismissed) {
        if (!notifications.contains("Budget exceeded! You crossed limit 🚨")) {
          setState(() {
            notifications.add("Budget exceeded! You crossed limit 🚨");
          });
        }
      }

      // ✅ BACK TO NORMAL (AUTO RESET)
      if (budget > 0 && totalExpense <= budget) {
        if (mounted) {
          setState(() {
            notifications.remove("Budget exceeded! You crossed limit 🚨");
            _budgetNotificationDismissed = false;
          });
        }
      }
    } finally {
      _isCheckingBudget = false;
    }
  }

  // 💰 SET BUDGET
  void setBudgetDialog() {
    TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Set Monthly Budget"),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: "Enter budget amount"),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final pref = await SharedPreferences.getInstance();

                double budget = double.tryParse(controller.text) ?? 0;

                await pref.setDouble('monthlyBudget', budget);

                Navigator.pop(context);

                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text("Budget Saved ✅")));
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();

    // SharedPreferences.getInstance().then((pref) async {
    //   await pref.remove("notifications");   // 🧹 REMOVE OLD WRONG TYPE DATA (run once)
    //   await pref.remove("notifications_enabled");
    // });

    loadNotifications();
    _loadSwitchValues();
    setDefaultCurrency();

    // Start reminder ONCE
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initReminder();
    });

    // Firebase auth listener
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        userKey = user.uid;
        await openUserBox(userKey!);

        if (!mounted) return;
        loadData();
      }
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userKey = user.uid;
      openUserBox(userKey!);
      loadData();
    }
  }

  /// Open Hive box per user
  Future<void> openUserBox(String uid) async {
    box = await Hive.openBox<Transaction>('transactions_$uid');
    if (mounted) setState(() {});
  }

  /// Load username for current user
  Future<void> loadData() async {
    final pref = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      final uid = user.uid;
      final name = pref.getString('username_$uid') ?? 'User';
      if (mounted) {
        setState(() {
          username = name;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          username = 'User';
        });
      }
    }
  }

  // AUTO REFRESH WHEN SCREEN REOPENS
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    loadData();
  }

  @override
  void dispose() {
    selectedDateNotifier.dispose();
    _searchController.dispose();
    reminderTimer?.cancel();
    reminderTimer = null;
    super.dispose();
  }

  List<Transaction> filterTransactions(List<Transaction> transactions) {
    final search = _searchController.text.trim();
    var filtered = transactions;

    // Filter by date
    if (selectedDateNotifier.value != null) {
      final date = selectedDateNotifier.value!;
      filtered = filtered.where((t) {
        return t.date.year == date.year &&
            t.date.month == date.month &&
            t.date.day == date.day;
      }).toList();
    }

    // Filter by search
    if (search.isNotEmpty) {
      final numQuery = double.tryParse(search);

      filtered = filtered.where((t) {
        final titleMatch = t.title.toLowerCase().contains(search.toLowerCase());
        final amountMatch = numQuery != null && t.amount == numQuery;

        return titleMatch || amountMatch;
      }).toList();
    }

    return filtered;
  }

  Future<void> openAddTransactionScreen() async {
    if (box == null || userKey == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please wait... loading data")),
      );
      return;
    }

    final newTxn = await Navigator.push<Transaction>(
      context,
      MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
    );

    if (newTxn != null) {
      await addTransaction(newTxn);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('EEEE, d MMM').format(DateTime.now());

    if (box == null) {
      // Show loader until Hive box is ready
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),

      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 5,
        backgroundColor: Colors.deepPurple,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              name: 'Hi $username',
              fontWeight: FontWeight.bold,
              size: 20,
              color: Colors.white,
            ),
            AppText(name: today, color: Colors.white70, size: 14),
          ],
        ),

        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.notifications, color: Colors.white),
                if (notifications.isNotEmpty)
                  Positioned(
                    right: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: openNotifications,
          ),

          IconButton(
            icon: const Icon(Icons.add_circle, size: 28, color: Colors.white),
            onPressed: openAddTransactionScreen,
          ),
          IconButton(
            icon: const Icon(Icons.calculate, size: 28, color: Colors.white),
            onPressed: openCalculator,
          ),

          IconButton(
            icon: const Icon(Icons.currency_exchange, color: Colors.white),
            onPressed: openCurrencyConverter,
          ),

          IconButton(
            icon: const Icon(
              Icons.calendar_today,
              size: 28,
              color: Colors.white,
            ),
            onPressed: () async {
              final today = DateTime.now();

              final date = await showDatePicker(
                context: context,
                initialDate:
                    (selectedDateNotifier.value != null &&
                        selectedDateNotifier.value!.isAfter(today))
                    ? today
                    : selectedDateNotifier.value ?? today,
                firstDate: DateTime(2000),
                lastDate: today,
              );

              if (date != null) {
                selectedDateNotifier.value = date;
              }
            },
          ),

          if (selectedDateNotifier.value != null)
            IconButton(
              icon: const Icon(Icons.clear, size: 28, color: Colors.white),
              onPressed: () => selectedDateNotifier.value = null,
            ),

          const SizedBox(width: 8),
        ],
      ),

      body: ValueListenableBuilder(
        valueListenable: box!.listenable(),
        builder: (context, Box<Transaction> box, _) {
          final allTransactions = box.values.toList();

          // 🔥 REAL-TIME BUDGET CHECK
          double totalExpense = allTransactions
              .where((t) => t.type == "Expense")
              .fold(0.0, (sum, t) => sum + t.amount);

          WidgetsBinding.instance.addPostFrameCallback((_) {
            checkBudgetExceeded(totalExpense);
          });

          return ValueListenableBuilder<DateTime?>(
            valueListenable: selectedDateNotifier,
            builder: (context, _, _) {
              final filtered = sortTransactions(
                filterTransactions(allTransactions),
              );

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Textfieldcustom(
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.deepPurple,
                      ),
                      name: 'Search transactions',
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      inputFormatters: [
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          // ❌ Prevent leading space
                          if (newValue.text.startsWith(' ')) {
                            return oldValue;
                          }

                          return newValue;
                        }),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Sort by",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),

                        DropdownButton<String>(
                          value: _sortType,
                          items: const [
                            DropdownMenuItem(
                              value: "Newest",
                              child: Text("Newest"),
                            ),
                            DropdownMenuItem(
                              value: "Oldest",
                              child: Text("Oldest"),
                            ),
                            DropdownMenuItem(
                              value: "Highest",
                              child: Text("Highest"),
                            ),
                            DropdownMenuItem(
                              value: "Lowest",
                              child: Text("Lowest"),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _sortType = value!;
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  SummaryCard(transactions: allTransactions),

                  const SizedBox(height: 12),

                  Expanded(
                    child: TransactionList(
                      transactions: filtered,
                      box: box, // pass the per-user box
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
