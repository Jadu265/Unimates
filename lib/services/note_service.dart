import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/note.dart';
import 'premium_service.dart';

class NoteService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final PremiumService _premiumService = PremiumService();

  String? _getCurrentUid() {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Stream<List<Note>> notesStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);

    return _db.child('notes/$uid').onValue.map((event) {
      if (event.snapshot.value != null && event.snapshot.value is Map) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        return data.values.map((e) {
          final noteData = Map<String, dynamic>.from(e as Map);
          return Note.fromJson(noteData);
        }).toList();
      }
      return [];
    });
  }

  Stream<List<Note>> pdfNotesStream() {
    return notesStream()
        .map((notes) => notes.where((note) => note.pdfPath != null).toList());
  }

  Stream<List<Note>> textNotesStream() {
    return notesStream()
        .map((notes) => notes.where((note) => note.pdfPath == null).toList());
  }

  Future<int> getPdfCount() async {
    final uid = _getCurrentUid();
    if (uid == null) return 0;

    final snapshot = await _db.child('notes/$uid').get();
    if (snapshot.value != null && snapshot.value is Map) {
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      return data.values.where((e) {
        final noteData = Map<String, dynamic>.from(e as Map);
        return noteData['pdfPath'] != null;
      }).length;
    }
    return 0;
  }

  Future<bool> canUploadPdf(int fileSize) async {
    final isPremium = await _premiumService.isUserPremium();
    if (isPremium) return true;

    final pdfCount = await getPdfCount();
    const maxPdfs = 20;
    const maxSizeBytes = 100 * 1024 * 1024; // 100MB

    return pdfCount < maxPdfs && fileSize <= maxSizeBytes;
  }

  Future<void> addNote(Note note) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }

    final noteId = _db.child('notes/$uid').push().key;
    if (noteId != null) {
      final noteWithId = Note(
        id: noteId,
        title: note.title,
        content: note.content,
        createdAt: note.createdAt,
        updatedAt: note.updatedAt,
        isFavorite: note.isFavorite,
        category: note.category,
        pdfPath: note.pdfPath,
        fileSize: note.fileSize,
      );
      await _db.child('notes/$uid/$noteId').set(noteWithId.toJson());
    }
  }

  Future<void> updateNote(Note note) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }

    await _db.child('notes/$uid/${note.id}').update(note.toJson());
  }

  Future<void> deleteNote(Note note) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }

    await _db.child('notes/$uid/${note.id}').remove();
  }
}
