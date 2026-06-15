import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationSender {
  // Send notification to all enrolled students of a course
  static Future<void> sendToEnrolledStudents({
    required String courseId,
    required String title,
    required String body,
    required String type,
  }) async {
    // Get all enrollments for this course
    final enrollments = await FirebaseFirestore.instance
        .collectionGroup('courses')
        .where(FieldPath.documentId, isEqualTo: courseId)
        .get();

    for (final doc in enrollments.docs) {
      final userId = doc.reference.parent.parent?.id;
      if (userId == null) continue;

      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'courseId': courseId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Send notification to all users
  static Future<void> sendToAll({
    required String title,
    required String body,
    required String type,
  }) async {
    final users = await FirebaseFirestore.instance
        .collection('users')
        .get();

    for (final user in users.docs) {
      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
        'userId': user.id,
        'title': title,
        'body': body,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Send enrollment notification
  static Future<void> sendEnrollmentNotification({
    required String userId,
    required String courseTitle,
    required String courseId,
  }) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .add({
      'userId': userId,
      'title': 'Enrolled Successfully! 🎉',
      'body': 'You are now enrolled in $courseTitle',
      'type': 'enrollment',
      'courseId': courseId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Send new lesson notification
  static Future<void> sendNewLessonNotification({
    required String courseId,
    required String lessonTitle,
    required String courseTitle,
  }) async {
    await sendToEnrolledStudents(
      courseId: courseId,
      title: 'New Lesson Added! 📚',
      body: '$lessonTitle added to $courseTitle',
      type: 'lesson',
    );
  }

  // Send certificate notification
  static Future<void> sendCertificateNotification({
    required String userId,
    required String courseTitle,
    required String courseId,
  }) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .add({
      'userId': userId,
      'title': 'Certificate Earned! 🏆',
      'body': 'Congratulations! You completed $courseTitle',
      'type': 'certificate',
      'courseId': courseId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
