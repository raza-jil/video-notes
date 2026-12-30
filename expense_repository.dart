import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense.dart';
import '../utils/error_helper.dart';

/// synced = confirmed by the Firebase server
/// queued = saved on this device, will upload automatically when the
///          connection to Firebase is working again
enum SaveResult { synced, queued }

/// The ONLY file that talks to Firestore.
class ExpenseRepository {
  final _db = FirebaseFirestore.instance;

  // How long we wait for the server before we stop making the user wait.
  static const _checkTimeout = Duration(seconds: 4);
  static const _writeTimeout = Duration(seconds: 5);

  // users/{uid}/expenses -> every user has their own collection
  CollectionReference<Map<String, dynamic>> get _col {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // Clear message instead of a crash ("Unexpected null value").
      throw FirebaseException(
          plugin: 'auth',
          code: 'unauthenticated',
          message: 'No logged-in user.');
    }
    return _db.collection('users').doc(user.uid).collection('expenses');
  }

  // ---------- READ (real time, newest first) ----------
  Stream<List<Expense>> watchExpenses() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Expense.fromMap(d.data(), d.id)).toList());
  }

  /// true while some changes are saved on the device but not yet uploaded.
  Stream<bool> watchPendingSync() {
    return _col
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.metadata.hasPendingWrites);
  }

  // ---------- Duplicate check ----------
  // Ask the server first. If the server is slow, use the data already on the
  // device (the list screen keeps it up to date), so the user is not stuck.
  Future<bool> _titleExists(String title, {String? excludeId}) async {
    final query = _col.where('titleLower',
        isEqualTo: title.trim().toLowerCase());
    final request = query.get();
    request.then((_) {}, onError: (_) {}); // ignore a late error
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await request.timeout(_checkTimeout);
    } on TimeoutException {
      try {
        snap = await query.get(const GetOptions(source: Source.cache));
      } catch (_) {
        return false;
      }
    }
    // when editing, the record itself must not count as a duplicate
    return snap.docs.any((d) => d.id != excludeId);
  }

  // ---------- Wait for the server, but only for a short time ----------
  // Firestore saves the change on the device immediately (the list updates
  // at once) and uploads it in the background. The returned Future only
  // completes when the SERVER confirms, which can take long on a slow or
  // restricted network. So after a few seconds we report "queued" instead
  // of an error. Real errors (permission-denied etc.) still throw at once.
  Future<SaveResult> _confirm(Future<void> write) async {
    write.then((_) {}, onError: (_) {}); // ignore a late error
    try {
      await write.timeout(_writeTimeout);
      return SaveResult.synced;
    } on TimeoutException {
      return SaveResult.queued;
    }
  }

  // ---------- CREATE ----------
  Future<SaveResult> addExpense(Expense e) async {
    if (await _titleExists(e.title)) {
      throw DuplicateException('An expense with this title already exists.');
    }
    return _confirm(_col.doc().set({
      ...e.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }));
  }

  // ---------- UPDATE ----------
  Future<SaveResult> updateExpense(Expense e) async {
    if (await _titleExists(e.title, excludeId: e.id)) {
      throw DuplicateException('An expense with this title already exists.');
    }
    return _confirm(_col.doc(e.id).update({
      ...e.toMap(),
      'updatedAt': FieldValue.serverTimestamp(), // createdAt is NOT touched
    }));
  }

  // ---------- DELETE ----------
  Future<SaveResult> deleteExpense(String id) =>
      _confirm(_col.doc(id).delete());
}
