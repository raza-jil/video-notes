import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotesService {
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore
      .instance
      .collection('users')
      .doc(_uid)
      .collection('notes');

  Stream<QuerySnapshot<Map<String, dynamic>>> watch() =>
      _col.orderBy('createdAt', descending: true).snapshots();

  Future<void> add({
    required String title,
    required List<Map<String, String>> sections,
    String duration = '12:48',
  }) =>
      _col.add({
        'title': title,
        'sections': sections,
        'duration': duration,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> update(String id, Map<String, dynamic> data) =>
      _col.doc(id).update(data);

  Future<void> delete(String id) => _col.doc(id).delete();
}