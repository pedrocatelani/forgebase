import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:google_fonts/google_fonts.dart';

class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          title,
          style: GoogleFonts.cinzel(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomBackground()),
          SafeArea(child: child),
        ],
      ),
    );
  }
}
