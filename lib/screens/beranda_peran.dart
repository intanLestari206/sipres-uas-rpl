import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import 'admin/admin_shell.dart';
import 'dosen/dosen_shell.dart';
import 'mahasiswa/mahasiswa_shell.dart';

/// Halaman utama sesuai peran pengguna.
Widget halamanUntuk(Pengguna p) {
  if (p is Mahasiswa) return const MahasiswaShell();
  if (p is Dosen) return const DosenShell();
  return const AdminShell();
}
