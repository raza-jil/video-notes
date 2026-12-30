import 'package:flutter/material.dart';
import '../models/note_models.dart';
import '../services/notes_repository.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../utils/error_helper.dart';
import 'home_tab.dart';

class SavedTab extends StatefulWidget {
  const SavedTab({super.key});

  @override
  State<SavedTab> createState() => _SavedTabState();
}

class _SavedTabState extends State<SavedTab> {
  final _repo = NotesRepository();
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(SavedNote n) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    final d = n.result.notesEn ?? n.result.notesUr;
    return n.title.toLowerCase().contains(q) ||
        n.fileName.toLowerCase().contains(q) ||
        (d?.summary.toLowerCase().contains(q) ?? false);
  }

  Future<void> _share(SavedNote n) async {
    final urdu = n.result.notesEn == null;
    final doc = n.result.notesEn ?? n.result.notesUr;
    if (doc == null) return;
    await ShareService.shareNotes(doc, urdu: urdu, timestamps: n.timestamps);
  }

  Future<void> _delete(SavedNote n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete notes?'),
        content: Text('"${n.title}" will be removed from your saved notes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repo.delete(n.id);
    } catch (e) {
      if (mounted) await showFriendlyErrorDialog(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Saved notes', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(
            hintText: 'Search notes',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    }),
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: Color(0xFF79868A))),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: StreamBuilder<List<SavedNote>>(
            stream: _repo.watch(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                    child: Text(friendlyError(snap.error!), textAlign: TextAlign.center));
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final notes = snap.data!.where(_matches).toList();
              if (notes.isEmpty) {
                return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.folder_open, size: 56, color: AppColors.line),
                    const SizedBox(height: 10),
                    Text(_query.isEmpty ? 'No saved notes yet' : 'No notes match your search',
                        style: const TextStyle(color: AppColors.muted, fontSize: 16)),
                  ]),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: notes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final n = notes[i];
                  return NoteListTile(
                    note: n,
                    trailing: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (v) {
                        if (v == 'delete') _delete(n);
                        if (v == 'share') _share(n);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'share', child: Text('Share')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
