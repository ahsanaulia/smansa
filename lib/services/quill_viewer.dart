import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:google_fonts/google_fonts.dart';

class QuillViewer extends StatelessWidget {
  final String jsonContent;
  final double fontSize;
  final Color textColor;

  const QuillViewer({
    super.key,
    required this.jsonContent,
    this.fontSize = 10,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (jsonContent.isEmpty) return const SizedBox();

    try {
      final doc = Document.fromJson(jsonDecode(jsonContent));
      
      final controller = QuillController(
        document: doc,
        selection: const TextSelection.collapsed(offset: 0),
        readOnly: true, 
      );

      return IgnorePointer(
        child: DefaultTextStyle(
          // INI SOLUSINYA: Paksa warna di sini supaya Quill ikut
          style: GoogleFonts.poppins(
            color: textColor,
            fontSize: fontSize,
          ),
          child: QuillEditor.basic(
            controller: controller,
            focusNode: FocusNode(),
            // Jangan tambah parameter apa pun di sini sesuai permintaan
          ),
        ),
      );
    } catch (e) {
      return Text(
        jsonContent,
        style: GoogleFonts.poppins(color: textColor, fontSize: fontSize),
      );
    }
  }
}