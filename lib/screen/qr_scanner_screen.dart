import 'package:expense/screen/qr_transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool isScanned = false;

  void onDetect(BarcodeCapture capture) {
    if (isScanned) return;

    final barcode = capture.barcodes.first;
    final value = barcode.rawValue;

    if (value == null) return;

    setState(() => isScanned = true);

    if (value.startsWith("expense_user:")) {
      final uid = value.replaceFirst("expense_user:", "");

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TransactionsScreen
          (uid: uid),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan QR")),
      body: MobileScanner(
        onDetect: onDetect,
      ),
    );
  }
}