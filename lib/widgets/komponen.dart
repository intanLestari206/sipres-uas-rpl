import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/db.dart';
import '../screens/login_page.dart';

class Kartu extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Kartu({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))
          ],
        ),
        child: child,
      );
}

class HeaderBiru extends StatelessWidget {
  final String kecil;
  final String judul;
  final String? sub;
  final bool tombolKeluar;
  final bool tombolKembali;
  const HeaderBiru({
    super.key,
    required this.kecil,
    required this.judul,
    this.sub,
    this.tombolKeluar = false,
    this.tombolKembali = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: kNavy,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 14, 12, 22),
      child: Row(children: [
        if (tombolKembali)
          IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back, color: Colors.white)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(kecil, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            Text(judul,
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            if (sub != null)
              Text(sub!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        if (tombolKeluar)
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              Db.i.logout();
              Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
            },
          ),
      ]),
    );
  }
}

class Lencana extends StatelessWidget {
  final String teks;
  final bool hijau;
  const Lencana(this.teks, {super.key, this.hijau = true});
  @override
  Widget build(BuildContext context) {
    final c = hijau ? kHijau : kMerah;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(teks,
          style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}
