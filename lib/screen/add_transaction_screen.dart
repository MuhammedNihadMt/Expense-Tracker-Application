import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense/models/transaction.dart' as Txn;
import 'package:expense/widgets/apptext.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddTransactionScreen extends StatefulWidget {
  final Txn.Transaction? transaction;
  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  String? selectedGoal;
  List<dynamic> goalsList = [];

  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController(); // ✅ NEW

  List<String> incomeCategories = ['Salary', 'Bonus', 'Investment', 'Other'];
  List<String> expenseCategories = [
    'Food',
    'Petrol',
    'Diesel',
    'Shopping',
    'Other',
  ];
  List<String> savingCategories = ['Goal', 'Travel', 'Emergency', 'Other'];

  String selectedCategory = 'Salary';
  final List<String> items = ['Income', 'Expense', 'Saving'];
  String selectedValue = 'Income';
  DateTime _selectedDate = DateTime.now();

  List<String> get currentCategories {
    if (selectedValue == 'Income') return incomeCategories;
    if (selectedValue == 'Expense') return expenseCategories;
    return savingCategories;
  }

  void validateCategory() {
    if (!currentCategories.contains(selectedCategory)) {
      selectedCategory = currentCategories[0];
    }
  }

  @override
  void initState() {
    super.initState();

    loadGoals();

    if (widget.transaction != null) {
      _titleController.text = widget.transaction!.title;
      _amountController.text = widget.transaction!.amount.toString();
      selectedValue = widget.transaction!.type;
      _selectedDate = widget.transaction!.date;
      selectedCategory = widget.transaction!.category;
      _noteController.text = widget.transaction!.note ?? ""; // ✅ LOAD NOTE

      selectedGoal = widget.transaction!.goalName;

      validateCategory();
    }
  }

  Future<void> loadGoals() async {
    final pref = await SharedPreferences.getInstance();
    List<String> goals = pref.getStringList("goals") ?? [];

    goalsList = goals.map((g) => jsonDecode(g)).toList();

    // ✅ only set default if empty
    if (selectedGoal == null && goalsList.isNotEmpty) {
      selectedGoal = goalsList.first["name"];
    }

    setState(() {});
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(today) ? today : _selectedDate,
      firstDate: DateTime(2000),
      lastDate: today,
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // 🔥 FIRESTORE SAVE FUNCTION
  Future<void> saveToFirestore(Txn.Transaction txn) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .collection("transactions")
        .add({
          "title": txn.title,
          "amount": txn.amount,
          "type": txn.type,
          "category": txn.category,
          "note": txn.note,
          "date": Timestamp.fromDate(txn.date),
          "createdAt": FieldValue.serverTimestamp(),
        });
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      final txn = Txn.Transaction(
        date: _selectedDate,
        title: _titleController.text.trim(),
        amount: double.tryParse(_amountController.text) ?? 0,
        type: selectedValue,
        category: selectedCategory,
        note: _noteController.text.trim(),
        currency: '',
        goalName: (selectedValue == "Saving" && selectedCategory == "Goal")
            ? selectedGoal ?? ""
            : "",
      );

      await saveToFirestore(txn);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Transaction Saved")));

      Navigator.of(context).pop(txn);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose(); // ✅ DISPOSE
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    validateCategory();

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        elevation: 5,
        title: Text(
          widget.transaction == null ? "Add Transaction" : "Edit Transaction",
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // TITLE
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: "Title",
                  prefixIcon: const Icon(Icons.title),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z @&]')),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (newValue.text.startsWith(' ')) {
                      return oldValue;
                    }
                    return newValue;
                  }),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Enter a title";
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // AMOUNT
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: "Amount",
                  prefixIcon: const Icon(Icons.currency_rupee),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Enter an amount";
                  }
                  final number = double.tryParse(value);
                  if (number == null) return "Enter valid number";
                  if (number <= 0) return "Amount must be greater than 0";
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // DATE
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Date: ${DateFormat.yMMMd().format(_selectedDate)}",
                    style: const TextStyle(fontSize: 16),
                  ),
                  TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today),
                    label: const Text("Pick Date"),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // TYPE
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AppText(name: 'Type', size: 16),
                  SizedBox(
                    width: 110,
                    child: DropdownButton<String>(
                      value: selectedValue,
                      isExpanded: true,
                      items: items
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Center(child: Text(e)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        selectedValue = value!;
                        validateCategory();
                      }),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // CATEGORY
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AppText(name: 'Category', size: 16),
                  SizedBox(
                    width: 110,
                    child: DropdownButton<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      items: currentCategories
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Center(child: Text(e)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => selectedCategory = value!),
                    ),
                  ),
                ],
              ),

              // const SizedBox(height: 4),

              if (selectedValue == "Saving" && selectedCategory == "Goal")
                Column(
                  children: [
                    const SizedBox(height: 16),

                    if (goalsList.isEmpty)
                      const Text(
                        "⚠️ No goals found. Please create a goal first.",
                        style: TextStyle(color: Colors.red),
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const AppText(name: 'Select Goal', size: 16),
                          SizedBox(
                            width: 110,
                            child: DropdownButton<String>(
                              value: selectedGoal,
                              isExpanded: true,
                              items: goalsList.map<DropdownMenuItem<String>>((
                                g,
                              ) {
                                return DropdownMenuItem<String>(
                                  value: g["name"],
                                  child: Center(child: Text(g["name"])),
                                );
                              }).toList(),
                              selectedItemBuilder: (context) {
                                return goalsList.map<Widget>((g) {
                                  return Center(child: Text(g["name"]));
                                }).toList();
                              },
                              onChanged: (value) {
                                setState(() {
                                  selectedGoal = value!;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

              // ✅ NOTES FIELD
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Notes",
                  hintText: "Write something...",
                  prefixIcon: const Icon(Icons.note_alt_outlined),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // BUTTON
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const AppText(
                    name: 'Save Transaction',
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
