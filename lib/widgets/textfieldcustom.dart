import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Textfieldcustom extends StatelessWidget {
  final String? title;
  final String? name;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool? obscureText;
  final Icon? suffixIcon;
  final Icon? prefixIcon;
  final bool? filled;
  final Color? fillColor;
  final String? Function(String?)? validator;
  final Function(String)? onChanged;

    final List<TextInputFormatter>? inputFormatters;

  const Textfieldcustom({
    super.key,
    this.title,
    this.name,
    this.controller,
    this.keyboardType,
    this.obscureText,
    this.prefixIcon,
    this.suffixIcon,
    this.fillColor,
    this.filled,
    this.validator,
    this.onChanged,
      this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText ?? false,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: title,
        hintText: name,
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
        filled: filled,
        fillColor: fillColor ?? Colors.grey.shade200,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}