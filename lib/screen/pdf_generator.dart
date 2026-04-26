import 'dart:io';
import 'package:expense/models/transaction.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> generatePdf(
  List<Transaction> txns,
  String type,
  String period,
) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              "$type Report ($period)",
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              headers: ["Date", "Category", "Amount", "Type"],
              data: txns
                  .map(
                    (t) => [
                      "${t.date.day}/${t.date.month}/${t.date.year}",
                      t.category,
                      "₹${t.amount.toStringAsFixed(0)}",
                      t.type,
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              "Total: ₹${txns.fold(0.0, (a, b) => a + b.amount).toStringAsFixed(0)}",
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ],
        );
      },
    ),
  );

  // 🔹 Request storage permission (Android)
  if (Platform.isAndroid) {
    var status = await Permission.storage.request();
    if (!status.isGranted) return;
  }

  // 🔹 Get downloads directory
  Directory dir;
  if (Platform.isAndroid) {
    dir = (await getExternalStorageDirectories(
      type: StorageDirectory.downloads,
    ))!.first;
  } else if (Platform.isIOS) {
    dir = await getApplicationDocumentsDirectory();
  } else {
    throw Exception("Unsupported platform");
  }

  final filePath =
      "${dir.path}/$type-$period-${DateTime.now().millisecondsSinceEpoch}.pdf";
  final file = File(filePath);

  // 🔹 Save PDF
  await file.writeAsBytes(await pdf.save());

  print("PDF saved at: $filePath");
}
