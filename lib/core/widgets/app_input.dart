import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

/// সব ফর্মের ঘরের একই নকশা: সাদা, গোল কোণ, কমলা ফোকাস।
InputDecoration appInput({
  required String label,
  IconData? icon,
  Widget? suffix,
  String? hint,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: AppColors.darkOrange),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.card,
    labelStyle: const TextStyle(color: AppColors.secondaryText),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: _border(const Color(0xFFE6DACB)),
    focusedBorder: _border(AppColors.primary, 2),
    errorBorder: _border(AppColors.warning),
    focusedErrorBorder: _border(AppColors.warning, 2),
  );
}

/// বড় কমলা বাটন।
Widget appPrimaryButton({
  required String label,
  required VoidCallback? onPressed,
}) {
  return SizedBox(
    height: 54,
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0x66E98225),
        disabledForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    ),
  );
}

/// সাদা কার্ডের ভেতরে ফর্মের অংশ।
class AppFormCard extends StatelessWidget {
  const AppFormCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E4D3)),
      ),
      child: child,
    );
  }
}
