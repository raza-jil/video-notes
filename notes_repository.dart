import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/convert_models.dart';
import '../models/note_models.dart';

/// Saves finished notes in Firestore: users/{uid}/notes/{id}
class NotesRepository {
  static const _timeout = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _col {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw FirebaseException(
          plugin: 'auth', code: 'unauthenticated', message: 'No logged-in user.');
    }
    return FirebaseFirestore.instance.collection('users').doc(user.uid).collection('notes');
  }

  /// Returns the stored note (with its new id).
  Future<SavedNote> save({
    required String fileName,
    required NotesResult result,
    required ConvertOptions options,
    required String source,
  }) async {
    // Firestore documents are limited to 1 MB, so very long transcripts are shortened.
    const maxChars = 250000;
    final json = result.toJson();
    final t = result.transcript;
    json['transcript'] = t.length > maxChars ? t.substring(0, maxChars) : t;
    final data = {
      'fileName': fileName,
      'detail': options.detail,
      'timestamps': options.timestamps,
      'source': source,
      ...json,
    };
    final ref = await _col.add({...data, 'createdAt': FieldValue.serverTimestamp()}).timeout(_timeout);
    return SavedNote.fromMap(ref.id, data, DateTime.now());
  }

  Stream<List<SavedNote>> watch() => _col.orderBy('createdAt', descending: true).snapshots().map(
        (snap) => snap.docs
            .map((d) => SavedNote.fromMap(
                d.id, d.data(), (d.data()['createdAt'] as Timestamp?)?.toDate()))
            .toList(),
      );

  /// Stores the edited notes of one language.
  Future<void> updateDoc(String id, String lang, NotesDoc doc) =>
      _col.doc(id).update({lang == 'ur' ? 'notes_ur' : 'notes_en': doc.toJson()}).timeout(_timeout);

  Future<void> delete(String id) => _col.doc(id).delete().timeout(_timeout);
}
