import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../models/note_models.dart';
import '../services/notes_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../services/share_service.dart';
import '../widgets/note_text.dart';
import 'edit_notes_screen.dart';

/// Full notes for reading. Opens at the tapped section.
class ReadNotesScreen extends StatefulWidget {
  final ValueNotifier<SavedNote> notifier;
  final String initialLang;
  final int? initialSection;
  const ReadNotesScreen(
      {super.key, required this.notifier, required this.initialLang, this.initialSection});

  @override
  State<ReadNotesScreen> createState() => _ReadNotesScreenState();
}

class _ReadNotesScreenState extends State<ReadNotesScreen> {
  late String _lang = widget.initialLang;
  late bool _showTimes = widget.notifier.value.timestamps;
  final Map<int, GlobalKey> _keys = {};

  GlobalKey _key(int i) => _keys.putIfAbsent(i, () => GlobalKey());

  @override
  void initState() {
    super.initState();
    final target = widget.initialSection;
    if (target != null && target > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _key(target).currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 350), alignment: 0.03);
        }
      });
    }
  }

  Future<void> _edit() async {
    final note = widget.notifier.value;
    final doc = note.docFor(_lang);
    if (doc == null) return;
    final updated = await Navigator.push<NotesDoc>(
      context,
      MaterialPageRoute(builder: (_) => EditNotesScreen(doc: doc, urdu: _lang == 'ur')),
    );
    if (updated == null || !mounted) return;
    final changed = note.withDoc(_lang, updated);
    widget.notifier.value = changed;
    if (changed.id.isEmpty) {
      showMessage(context, 'Changes kept on this screen (these notes were not saved online).');
      return;
    }
    try {
      await NotesRepository().updateDoc(changed.id, _lang, updated);
      if (mounted) showMessage(context, 'Changes saved');
    } catch (_) {
      if (mounted) showMessage(context, 'Could not save your changes. Check your internet.');
    }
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
            title: const Text('Read notes'),
            actions: [
              IconButton(
                tooltip: _showTimes ? 'Hide timestamps' : 'Show timestamps',
                icon: Icon(_showTimes ? Icons.timer_outlined : Icons.timer_off_outlined),
                onPressed: () => setState(() => _showTimes = !_showTimes),
              ),
              if (doc != null)
                IconButton(
                  tooltip: 'Share notes',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => ShareService.shareNotes(doc, urdu: urdu, timestamps: _showTimes),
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
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text('Edit notes'),
                      onPressed: _edit,
                    ),
                  ),
                ),
          body: doc == null
              ? const Center(child: Text('No notes available.'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Directionality(
                    textDirection: NoteText.dir(urdu),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(doc.title,
                            style: NoteText.style(urdu, size: 28, weight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        LanguageToggle(
                          languages: note.languages,
                          value: _lang,
                          onChanged: (l) => setState(() {
                            _lang = l;
                            _keys.clear();
                          }),
                        ),
                        if (doc.summary.isNotEmpty)
                          SizedBox(
                            width: double.infinity,
                            child: Callout(
                                child: Text(doc.summary, style: NoteText.style(urdu, size: 16))),
                          ),
                        if (doc.keyPoints.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Text(urdu ? 'اہم نکات' : 'Key points',
                              style: NoteText.style(urdu, size: 18, weight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          for (final k in doc.keyPoints)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 9, left: 4, right: 10),
                                      child: Icon(Icons.circle, size: 7, color: AppColors.teal),
                                    ),
                                    Expanded(child: SelectableText(k, style: NoteText.style(urdu))),
                                  ]),
                            ),
                        ],
                        for (var i = 0; i < doc.sections.length; i++)
                          Padding(
                            key: _key(i),
                            padding: const EdgeInsets.only(top: 26),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                if (_showTimes) ...[
                                  TimePill(formatTime(doc.sections[i].start)),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: Text(
                                    doc.sections[i].title.isEmpty
                                        ? '${urdu ? 'حصہ' : 'Section'} ${i + 1}'
                                        : doc.sections[i].title,
                                    style: NoteText.style(urdu,
                                        size: 17, weight: FontWeight.w800),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 8),
                              for (final b in doc.sections[i].bullets)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SelectableText(b,
                                      style: NoteText.style(urdu, color: const Color(0xFF4A5754))),
                                ),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
