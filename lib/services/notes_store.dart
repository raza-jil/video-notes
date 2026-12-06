import 'package:flutter/foundation.dart';

class SavedNote {
  final String id;
  String title;
  List<Map<String, String>> sections;
  String duration;
  SavedNote({
    required this.id,
    required this.title,
    required this.sections,
    required this.duration,
  });
}

/// Keeps saved notes in memory (frontend only, no database).
/// Notes are cleared when the user logs out or the app is closed.
class NotesStore extends ChangeNotifier {
  NotesStore._();
  static final NotesStore instance = NotesStore._();

  final List<SavedNote> _notes = [];
  int _counter = 0;

  List<SavedNote> get notes => List.unmodifiable(_notes);

  String add({
    required String title,
    required List<Map<String, String>> sections,
    String duration = '',
  }) {
    final id = 'note_${_counter++}';
    _notes.insert(
      0,
      SavedNote(id: id, title: title, sections: sections, duration: duration),
    );
    notifyListeners();
    return id;
  }

  void update(String id, String title, List<Map<String, String>> sections) {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) return;
    _notes[i].title = title;
    _notes[i].sections = sections;
    notifyListeners();
  }

  void delete(String id) {
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clear() {
    _notes.clear();
    notifyListeners();
  }
}
