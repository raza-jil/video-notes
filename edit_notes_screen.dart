import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/note_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Edit the title, summary, key points and every section. Pops with the new NotesDoc.
class EditNotesScreen extends StatefulWidget {
  final NotesDoc doc;
  final bool urdu;
  const EditNotesScreen({super.key, required this.doc, required this.urdu});

  @override
  State<EditNotesScreen> createState() => _EditNotesScreenState();
}

class _EditNotesScreenState extends State<EditNotesScreen> {
  late final TextEditingController _title = TextEditingController(text: widget.doc.title);
  late final TextEditingController _summary = TextEditingController(text: widget.doc.summary);
  late final TextEditingController _keys =
      TextEditingController(text: widget.doc.keyPoints.join('\n'));
  late final List<TextEditingController> _headings = [
    for (final s in widget.doc.sections) TextEditingController(text: s.title)
  ];
  late final List<TextEditingController> _texts = [
    for (final s in widget.doc.sections) TextEditingController(text: s.bullets.join('\n'))
  ];

  @override
  void dispose() {
    for (final c in [_title, _summary, _keys, ..._headings, ..._texts]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _lines(String t) =>
      t.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  void _save() {
    final doc = NotesDoc(
      title: _title.text.trim().isEmpty ? widget.doc.title : _title.text.trim(),
      summary: _summary.text.trim(),
      keyPoints: _lines(_keys.text),
      sections: [
        for (var i = 0; i < widget.doc.sections.length; i++)
          NoteSection(
            title: _headings[i].text.trim(),
            start: widget.doc.sections[i].start,
            bullets: _lines(_texts[i].text),
          ),
      ],
    );
    Navigator.pop(context, doc);
  }

  @override
  Widget build(BuildContext context) {
    final dir = widget.urdu ? TextDirection.rtl : TextDirection.ltr;
    Widget field(TextEditingController c, String label, {int minLines = 1, int? maxLines = 1}) =>
        TextField(
          controller: c,
          textDirection: dir,
          minLines: minLines,
          maxLines: maxLines,
          keyboardType: TextInputType.multiline,
          style: const TextStyle(fontSize: 16, height: 1.4),
          decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Edit notes')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.check, size: 20),
            label: const Text('Save changes'),
            onPressed: _save,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          field(_title, 'Note title'),
          const SizedBox(height: 14),
          field(_summary, 'Summary', minLines: 3, maxLines: null),
          const SizedBox(height: 14),
          field(_keys, 'Key points (one per line)', minLines: 3, maxLines: null),
          const SizedBox(height: 22),
          const Text('Notes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 10),
          for (var i = 0; i < widget.doc.sections.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TimePill(formatTime(widget.doc.sections[i].start)),
                  const SizedBox(height: 10),
                  field(_headings[i], 'Heading'),
                  const SizedBox(height: 10),
                  field(_texts[i], 'Text', minLines: 3, maxLines: null),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
