import 'dart:io';

import 'package:flutter/material.dart';

/// প্রোফাইল ছবি থাকলে ছবি, না থাকলে নামের প্রথম অক্ষর।
class PartyAvatar extends StatelessWidget {
  const PartyAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.radius = 28,
    this.background = const Color(0xFFFBD5E6),
    this.foreground = const Color(0xFFE2126D),
  });

  final String name;
  final String? photoPath;
  final double radius;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final letters = name.trim().isEmpty
        ? '?'
        : name.trim().characters.take(2).toString().toUpperCase();
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: Text(letters,
          style: TextStyle(
              color: foreground,
              fontSize: radius * 0.6,
              fontWeight: FontWeight.w600)),
    );
    final path = photoPath;
    if (path == null) return fallback;
    return ClipOval(
      child: Image.file(
        File(path),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
