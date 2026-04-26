import 'package:flutter/material.dart';

class AppText extends StatelessWidget {
  final String name;
  final double? size;
  final FontWeight? fontWeight;
  final Color? color;

  const AppText(
      {super.key, required this.name, this.size, this.fontWeight, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      style: TextStyle(
        fontSize: size ?? 14.0,
        fontWeight: fontWeight ?? FontWeight.w400,
        color: color ?? Colors.black,
      ),
    );
  }
}