import '../config/app_config.dart';

class NoteSection {
  final String title;
  final double start;
  final List<String> bullets;
  NoteSection({required this.title, required this.start, required this.bullets});

  factory NoteSection.fromJson(Map<String, dynamic> j) => NoteSection(
        title: (j['title'] ?? '').toString(),
        start: (j['start'] as num?)?.toDouble() ?? 0,
        bullets: ((j['bullets'] as List?) ?? []).map((e) => e.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {'title': title, 'start': start, 'bullets': bullets};
}

/// One notes document (English or Urdu).
class NotesDoc {
  final String title;
  final String summary;
  final List<String> keyPoints;
  final List<NoteSection> sections;
  NotesDoc({
    required this.title,
    required this.summary,
    required this.keyPoints,
    required this.sections,
  });

  factory NotesDoc.fromJson(Map<String, dynamic> j) => NotesDoc(
        title: (j['title'] ?? '').toString(),
        summary: (j['summary'] ?? '').toString(),
        keyPoints: ((j['key_points'] as List?) ?? []).map((e) => e.toString()).toList(),
        sections: ((j['sections'] as List?) ?? [])
            .map((e) => NoteSection.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'summary': summary,
        'key_points': keyPoints,
        'sections': sections.map((s) => s.toJson()).toList(),
      };

  /// Plain text used by the Copy button.
  String toPlainText({required String summaryLabel, required String keyLabel, required String sectionLabel}) {
    final b = StringBuffer()..writeln(title)..writeln();
    if (summary.isNotEmpty) b..writeln(summaryLabel)..writeln(summary)..writeln();
    if (keyPoints.isNotEmpty) {
      b.writeln(keyLabel);
      for (final k in keyPoints) {
        b.writeln('• $k');
      }
      b.writeln();
    }
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      b.writeln('$sectionLabel ${i + 1} (${formatTime(s.start)}) ${s.title}');
      for (final x in s.bullets) {
        b.writeln('• $x');
      }
      b.writeln();
    }
    return b.toString().trim();
  }
}

class NotesResult {
  final String language; // language of the transcript: 'en' or 'ur'
  final double duration;
  final String transcript;
  final NotesDoc? notesEn;
  final NotesDoc? notesUr;
  NotesResult({
    required this.language,
    required this.duration,
    required this.transcript,
    this.notesEn,
    this.notesUr,
  });

  factory NotesResult.fromJson(Map<String, dynamic> j) => NotesResult(
        language: (j['language'] ?? 'en').toString(),
        duration: (j['duration'] as num?)?.toDouble() ?? 0,
        transcript: (j['transcript'] ?? '').toString(),
        notesEn: j['notes_en'] == null
            ? null
            : NotesDoc.fromJson(Map<String, dynamic>.from(j['notes_en'] as Map)),
        notesUr: j['notes_ur'] == null
            ? null
            : NotesDoc.fromJson(Map<String, dynamic>.from(j['notes_ur'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'language': language,
        'duration': duration,
        'transcript': transcript,
        'notes_en': notesEn?.toJson(),
        'notes_ur': notesUr?.toJson(),
      };
}

class JobStatus {
  final String status; // queued | processing | done | error
  final String stage; // download | audio | transcribe | notes | translate | done
  final int progress;
  final String message;
  final String? error;
  final NotesResult? result;
  JobStatus({
    required this.status,
    this.stage = '',
    required this.progress,
    required this.message,
    this.error,
    this.result,
  });

  factory JobStatus.fromJson(Map<String, dynamic> j) => JobStatus(
        status: (j['status'] ?? '').toString(),
        stage: (j['stage'] ?? '').toString(),
        progress: (j['progress'] as num?)?.toInt() ?? 0,
        message: (j['message'] ?? '').toString(),
        error: j['error']?.toString(),
        result: j['result'] == null
            ? null
            : NotesResult.fromJson(Map<String, dynamic>.from(j['result'] as Map)),
      );
}

/// A finished conversion (also what is stored in Firestore).
class SavedNote {
  final String id; // empty = not stored (e.g. saving failed)
  final String fileName;
  final DateTime? createdAt;
  final NotesResult result;
  final String detail; // summary | detailed
  final bool timestamps;
  final String source; // file | link

  SavedNote({
    required this.id,
    required this.fileName,
    required this.createdAt,
    required this.result,
    required this.detail,
    required this.timestamps,
    required this.source,
  });

  factory SavedNote.fromMap(String id, Map<String, dynamic> d, DateTime? createdAt) => SavedNote(
        id: id,
        fileName: (d['fileName'] ?? 'Video').toString(),
        createdAt: createdAt,
        result: NotesResult.fromJson(d),
        detail: (d['detail'] ?? 'detailed').toString(),
        timestamps: d['timestamps'] as bool? ?? true,
        source: (d['source'] ?? 'file').toString(),
      );

  NotesDoc? docFor(String lang) => lang == 'ur' ? result.notesUr : result.notesEn;

  List<String> get languages => [
        if (result.notesEn != null) 'en',
        if (result.notesUr != null) 'ur',
      ];

  String get title {
    final t = (result.notesEn?.title.isNotEmpty ?? false)
        ? result.notesEn!.title
        : (result.notesUr?.title ?? '');
    return t.isNotEmpty ? t : fileName;
  }

  int get sectionCount => (docFor(languages.isNotEmpty ? languages.first : 'en'))?.sections.length ?? 0;

  SavedNote withDoc(String lang, NotesDoc doc) => SavedNote(
        id: id,
        fileName: fileName,
        createdAt: createdAt,
        result: NotesResult(
          language: result.language,
          duration: result.duration,
          transcript: result.transcript,
          notesEn: lang == 'en' ? doc : result.notesEn,
          notesUr: lang == 'ur' ? doc : result.notesUr,
        ),
        detail: detail,
        timestamps: timestamps,
        source: source,
      );
}
