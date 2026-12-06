import 'package:flutter/material.dart';
import '../models/convert_request.dart';
import '../services/notes_store.dart';
import '../theme.dart';
import 'read_notes_screen.dart';

class NotesReadyScreen extends StatefulWidget {
  final ConvertRequest request;
  const NotesReadyScreen({super.key, required this.request});
  @override
  State<NotesReadyScreen> createState() => _NotesReadyScreenState();
}

class _NotesReadyScreenState extends State<NotesReadyScreen> {
  String? _noteId;

  Map<String, dynamic> get _res => widget.request.result ?? {};
  String get _title => (_res['title'] ?? 'Your notes').toString();
  String get _glance => (_res['glance'] ?? '').toString();
  List<Map<String, String>> get _sections =>
      List<Map<String, String>>.from(
          (_res['sections'] as List? ?? []).map((e) => Map<String, String>.from(e as Map)));

  void _save() {
    final id = NotesStore.instance.add(
      title: _title,
      sections: _sections,
      duration: (_res['duration'] ?? '').toString(),
    );
    setState(() => _noteId = id);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved to my notes')));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final secs = _sections;
    final saved = _noteId != null;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Your notes'),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Chip(
                avatar: Icon(Icons.check, size: 16),
                label: Text('Notes are ready')),
          ),
          const SizedBox(height: 10),
          Text(_title,
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
          Text('${r.language} · ${r.format} notes · ${secs.length} sections',
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          if (_glance.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DE),
                borderRadius: BorderRadius.circular(14),
                border: const Border(
                    left: BorderSide(color: Color(0xFFF2B04A), width: 4)),
              ),
              child: Text(_glance),
            ),
          const SizedBox(height: 18),
          const Text('Inside your notes',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final s in secs)
            Card(
              child: ListTile(
                leading: s['time']!.isEmpty
                    ? null
                    : Text(s['time']!,
                        style: const TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w800)),
                title: Text(s['title']!,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          const SizedBox(height: 8),
          const Text('Demo notes are shown. Real video conversion needs a backend.',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Read full notes'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReadNotesScreen(
                  noteId: _noteId,
                  title: _title,
                  sections: secs,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(saved ? 'Saved to my notes' : 'Save to my notes'),
            onPressed: saved ? null : _save,
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}
