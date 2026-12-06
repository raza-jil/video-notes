import 'package:flutter/material.dart';
import '../services/notes_store.dart';
import '../theme.dart';
import 'edit_notes_screen.dart';

class ReadNotesScreen extends StatefulWidget {
  final String? noteId; // null = not saved yet
  final String title;
  final List<Map<String, String>> sections;
  const ReadNotesScreen({
    super.key,
    this.noteId,
    required this.title,
    required this.sections,
  });
  @override
  State<ReadNotesScreen> createState() => _ReadNotesScreenState();
}

class _ReadNotesScreenState extends State<ReadNotesScreen> {
  late String _title = widget.title;
  late List<Map<String, String>> _sections = widget.sections;

  Future<void> _edit() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditNotesScreen(title: _title, sections: _sections),
      ),
    );
    if (result == null) return;
    final t = result['title'] as String;
    final s = result['sections'] as List<Map<String, String>>;
    setState(() {
      _title = t;
      _sections = s;
    });
    if (widget.noteId != null) {
      NotesStore.instance.update(widget.noteId!, t, s);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notes updated. You can edit again anytime.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Read notes'), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(_title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(children: [
              Icon(Icons.play_arrow, color: AppColors.brand),
              SizedBox(width: 8),
              Text('Tap a timestamp to revisit the video',
                  style: TextStyle(color: AppColors.brand)),
            ]),
          ),
          const SizedBox(height: 8),
          for (final s in _sections)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (s['time']!.isNotEmpty)
                    GestureDetector(
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('Jumping to ${s['time']} in the video')),
                      ),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(s['time']!,
                            style: const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  Expanded(
                    child: Text(s['title']!,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(s['text']!, style: const TextStyle(color: AppColors.muted)),
              ]),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit notes'),
            onPressed: _edit,
          ),
        ],
      ),
    );
  }
}
