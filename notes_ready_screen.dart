import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/note_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../services/share_service.dart';
import '../widgets/note_text.dart';
import '../config/app_config.dart';
import 'read_notes_screen.dart';

/// "Your notes": overview with summary and the list of sections.
class NotesReadyScreen extends StatefulWidget {
  final ValueNotifier<SavedNote> notifier;
  const NotesReadyScreen({super.key, required this.notifier});

  @override
  State<NotesReadyScreen> createState() => _NotesReadyScreenState();
}

class _NotesReadyScreenState extends State<NotesReadyScreen> {
  late String _lang;

  @override
  void initState() {
    super.initState();
    final langs = widget.notifier.value.languages;
    _lang = langs.contains('en') || langs.isEmpty ? 'en' : langs.first;
  }

  void _open(int? section) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReadNotesScreen(
            notifier: widget.notifier, initialLang: _lang, initialSection: section),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SavedNote>(
      valueListenable: widget.notifier,
      builder: (context, note, _) {
        final doc = note.docFor(_lang);
        final urdu = _lang == 'ur';
        return Scaffold(
          appBar: AppBar(
            title: const Text('Your notes'),
            actions: [
              if (doc != null)
                IconButton(
                  tooltip: 'Share notes',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => ShareService.shareNotes(doc, urdu: urdu, timestamps: note.timestamps),
                ),
              if (doc != null)
                IconButton(
                  tooltip: 'Copy notes',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: NoteText.plain(doc, urdu)));
                    if (context.mounted) showMessage(context, 'Notes copied');
                  },
                ),
            ],
          ),
          bottomNavigationBar: doc == null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.menu_book_outlined, size: 20),
                      label: const Text('Read notes'),
                      onPressed: () => _open(null),
                    ),
                  ),
                ),
          body: doc == null
              ? const Center(child: Text('No notes available.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.check, size: 18, color: AppColors.teal),
                          SizedBox(width: 6),
                          Text('Notes are ready', style: TextStyle(fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Directionality(
                      textDirection: NoteText.dir(urdu),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(doc.title,
                            style: NoteText.style(urdu, size: 30, weight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                          '${NoteText.langName(_lang)} · '
                          '${note.detail == 'summary' ? 'Summary' : 'Detailed'} notes · '
                          '${doc.sections.length} sections · ${formatTime(note.result.duration)}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(color: AppColors.muted, fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        LanguageToggle(
                            languages: note.languages,
                            value: _lang,
                            onChanged: (l) => setState(() => _lang = l)),
                        if (doc.summary.isNotEmpty)
                          SizedBox(
                            width: double.infinity,
                            child: Callout(
                                child: Text(doc.summary, style: NoteText.style(urdu, size: 16))),
                          ),
                        if (doc.sections.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(urdu ? 'آپ کے نوٹس میں' : 'Inside your notes',
                              style: NoteText.style(urdu, size: 18, weight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          for (var i = 0; i < doc.sections.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                padding: const EdgeInsets.all(14),
                                onTap: () => _open(i),
                                child: Row(children: [
                                  if (note.timestamps) ...[
                                    TimePill(formatTime(doc.sections[i].start)),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Text(
                                      doc.sections[i].title.isEmpty
                                          ? '${urdu ? 'حصہ' : 'Section'} ${i + 1}'
                                          : doc.sections[i].title,
                                      style: NoteText.style(urdu,
                                          size: 16, weight: FontWeight.w700),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                        ],
                      ]),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
