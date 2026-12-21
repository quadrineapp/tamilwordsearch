import 'package:flutter/material.dart';

const kInk = Color(0xFF33205C);

/// Bright colours, used for theme cards and found words.
const kCandy = [
  Color(0xFFFF4D6D),
  Color(0xFF2F9BFF),
  Color(0xFF22B573),
  Color(0xFFFF8A00),
  Color(0xFF9B5DE5),
  Color(0xFF00B5C9),
  Color(0xFFF23CA6),
  Color(0xFFE8A200),
  Color(0xFF5563DE),
  Color(0xFF6FBF1F),
];

Color shade(Color c, [double amount = 0.25]) =>
    Color.lerp(c, Colors.black, amount)!;

Color tint(Color c, [double amount = 0.4]) =>
    Color.lerp(c, Colors.white, amount)!;
