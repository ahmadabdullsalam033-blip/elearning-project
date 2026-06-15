import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookmarkService {
  static Future<bool> isBookmarked(String courseId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final doc = await FirebaseFirestore.instance
        .collection('bookmarks')
        .doc(user.uid)
        .collection('courses')
        .doc(courseId)
        .get();
    return doc.exists;
  }

  static Future<void> toggleBookmark(
      String courseId, String courseTitle) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref = FirebaseFirestore.instance
        .collection('bookmarks')
        .doc(user.uid)
        .collection('courses')
        .doc(courseId);

    final doc = await ref.get();
    if (doc.exists) {
      await ref.delete();
    } else {
      await ref.set({
        'courseId': courseId,
        'courseTitle': courseTitle,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
