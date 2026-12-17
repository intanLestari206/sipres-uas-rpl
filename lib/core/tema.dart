import 'package:flutter/material.dart';

const kNavy = Color(0xFF1A3A63);
const kAmber = Color(0xFFF5A83A);
const kBg = Color(0xFFF4F6FA);
const kHijau = Color(0xFF2E8B57);
const kMerah = Color(0xFFC0392B);

String jam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void snack(BuildContext c, String pesan) => ScaffoldMessenger.of(c)
    .showSnackBar(SnackBar(content: Text(pesan), behavior: SnackBarBehavior.floating));
