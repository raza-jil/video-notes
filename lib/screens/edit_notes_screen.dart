import 'package:flutter/material.dart';
import '../theme.dart';

class EditNotesScreen extends StatefulWidget {
  final String title;
  final List<Map<String, String>> sections;
  const EditNotesScreen({super.key, required this.title, required this.sections});
  @override
  State<EditNotesScreen> createState() => _EditNotesScreenState();
}

class _EditNotesScreenState extends State<EditNotesScreen> {
  late final TextEditingController _title;
  late final List<TextEditingController> _heads;
  late final List<TextEditingController> _texts;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.title);
    _heads = widget.sections
        .map((s) => TextEditingController(text: s['title']))
        .toList();
    _texts = widget.sections
        .map((s) => TextEditingController(text: s['text']))
        .toList();
  }

  @override
  void dispose() {
    _title.dispose();
    for (final c in [..._heads, ..._texts]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim().isEmpty ? 'Untitled note' : _title.text.trim();
    final sections = <Map<String, String>>[
      for (var i = 0; i < widget.sections.length; i++)
        {
          'time': widget.sections[i]['time'] ?? '',
          'title': _heads[i].text.trim(),
          'text': _texts[i].text.trim(),
        }
    ];
    Navigator.pop(context, <String, dynamic>{'title': title, 'sections': sections});
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Edit notes'), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _title,
            decoration: _dec('Note title'),
            onChanged: (_) => setState(() => _dirty = true),
          ),
          const SizedBox(height: 14),
          Row(children: [
            const Expanded(
                child: Text('Notes',
                    style: TextStyle(fontWeight: FontWeight.w700))),
            if (_dirty)
              const Text('Unsaved changes',
                  style: TextStyle(color: Colors.orange, fontSize: 13)),
          ]),
          const SizedBox(height: 8),
          for (var i = 0; i < _heads.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Row(children: [
                    if ((widget.sections[i]['time'] ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(widget.sections[i]['time']!,
                            style: const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.w800)),
                      ),
                    Expanded(
                      child: TextField(
                        controller: _heads[i],
                        decoration: _dec('Heading'),
                        onChanged: (_) => setState(() => _dirty = true),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _texts[i],
                    minLines: 3,
                    maxLines: 8,
                    decoration: _dec('Text'),
                    onChanged: (_) => setState(() => _dirty = true),
                  ),
                ]),
              ),
            ),
          const Text('Timestamps stay linked to your original video.',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Save changes'),
            onPressed: _save,
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Discard changes'),
          ),
        ],
      ),
    );
  }
}
