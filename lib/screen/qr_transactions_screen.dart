import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TransactionsScreen extends StatelessWidget {
  final String uid;

  const TransactionsScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("User Transactions")),

      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .collection("transactions")
            .orderBy("date", descending: true) // ✅ FIXED (safe ordering)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No transactions found"));
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = Map<String, dynamic>.from(docs[index].data());

              final date = data["date"];

              return Card(
                margin: const EdgeInsets.all(10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // ✅ DATE (SAFE)
                      Text(
                        "Date: ${date != null
                            ? DateFormat.yMMMd().format((date as Timestamp).toDate())
                            : ""}",
                      ),

                      const SizedBox(height: 5),

                      // TITLE
                      Text(
                        "Title: ${data["title"] ?? ""}",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // AMOUNT
                      Text("Amount: ₹${data["amount"] ?? 0}"),

                      // CATEGORY
                      Text("Category: ${data["category"] ?? ""}"),

                      // TYPE
                      Text("Type: ${data["type"] ?? ""}"),

                      // NOTE
                      Text("Note: ${data["note"] ?? ""}"),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}