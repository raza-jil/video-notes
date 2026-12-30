import 'package:share_plus/share_plus.dart';
import '../config/app_config.dart';
import '../models/note_models.dart';

/// Shares notes as text to WhatsApp, Telegram, email, SMS... (the phone's share sheet).
class ShareService {
  /// Text formatted for chat apps: *bold* headings work in WhatsApp and Telegram.
  static String buildText(NotesDoc doc, {required bool urdu, required bool timestamps}) {
    final summaryL = urdu ? 'خلاصہ' : 'Summary';
    final keyL = urdu ? 'اہم نکات' : 'Key points';
    final sectionL = urdu ? 'حصہ' : 'Section';
    final b = StringBuffer()..writeln('*${doc.title}*')..writeln();
    if (doc.summary.isNotEmpty) {
      b..writeln('*$summaryL*')..writeln(doc.summary)..writeln();
    }
    if (doc.keyPoints.isNotEmpty) {
      b.writeln('*$keyL*');
      for (final k in doc.keyPoints) {
        b.writeln('• $k');
      }
      b.writeln();
    }
    for (var i = 0; i < doc.sections.length; i++) {
      final s = doc.sections[i];
      final name = s.title.isEmpty ? '$sectionL ${i + 1}' : s.title;
      b.writeln(timestamps ? '*${formatTime(s.start)} – $name*' : '*$name*');
      for (final line in s.bullets) {
        b.writeln(line);
      }
      b.writeln();
    }
    b.write('— Made with Video to Notes');
    return b.toString().trim();
  }

  static Future<void> shareNotes(NotesDoc doc,
      {required bool urdu, required bool timestamps}) {
    return SharePlus.instance.share(ShareParams(
      text: buildText(doc, urdu: urdu, timestamps: timestamps),
      subject: doc.title,
    ));
  }
}
