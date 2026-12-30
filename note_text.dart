import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/note_models.dart';
import '../theme/app_theme.dart';

/// Text styles for English and Urdu (right-to-left, Nastaliq font) notes.
class NoteText {
  static TextStyle style(bool urdu,
      {double size = 15.5, FontWeight? weight, Color color = AppColors.ink}) {
    final base = TextStyle(fontSize: size, fontWeight: weight, color: color, height: 1.45);
    if (!urdu) return base;
    try {
      return GoogleFonts.notoNastaliqUrdu(
          fontSize: size + 1.5, fontWeight: weight, color: color, height: 2.0);
    } catch (_) {
      return base.copyWith(height: 1.9);
    }
  }

  static TextDirection dir(bool urdu) => urdu ? TextDirection.rtl : TextDirection.ltr;

  static String langName(String lang) => lang == 'ur' ? 'اردو' : 'English';

  /// Text for the Copy button.
  static String plain(NotesDoc doc, bool urdu) => doc.toPlainText(
        summaryLabel: urdu ? 'خلاصہ' : 'Summary',
        keyLabel: urdu ? 'اہم نکات' : 'Key points',
        sectionLabel: urdu ? 'حصہ' : 'Section',
      );
}

/// English | اردو switch, shown only when the note has both languages.
class LanguageToggle extends StatelessWidget {
  final List<String> languages;
  final String value;
  final ValueChanged<String> onChanged;
  const LanguageToggle(
      {super.key, required this.languages, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    if (languages.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SegmentedButton<String>(
        segments: [
          for (final l in languages) ButtonSegment(value: l, label: Text(NoteText.langName(l))),
        ],
        selected: {value},
        onSelectionChanged: (s) => onChanged(s.first),
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.tealSoft,
          selectedForegroundColor: AppColors.teal,
        ),
      ),
    );
  }
}
