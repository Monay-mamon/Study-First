import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class FirestoreService {
  static final FirestoreService instance = FirestoreService._internal();
  FirestoreService._internal();

  bool get _isFirebaseReady {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore? get _db {
    if (!_isFirebaseReady) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  CollectionReference<Map<String, dynamic>>? get _usersCol =>
      _db?.collection('users');
  CollectionReference<Map<String, dynamic>>? get _postsCol =>
      _db?.collection('posts');
  CollectionReference<Map<String, dynamic>>? get _offersCol =>
      _db?.collection('offers');
  CollectionReference<Map<String, dynamic>>? get _notificationsCol =>
      _db?.collection('notifications');
  CollectionReference<Map<String, dynamic>>? get _sessionsCol =>
      _db?.collection('sessions');

  // --- Users ---
  Future<void> saveUser(UserProfile user) async {
    final col = _usersCol;
    if (col == null) return;
    try {
      await col.doc(user.username.toLowerCase()).set({
        'username': user.username,
        'password': user.password,
        'year': user.year?.name,
        'campus': user.campus,
        'favoriteSubjects': user.favoriteSubjects,
        'contact': user.contact,
        'description': user.description,
        'ratings': user.ratings
            .map((r) => {
                  'stars': r.stars,
                  'comment': r.comment,
                  'fromUsername': r.fromUsername,
                })
            .toList(),
        'profileComplete': user.profileComplete,
      });
    } catch (e) {
      debugPrint('Firestore saveUser error: $e');
    }
  }

  Future<Map<String, UserProfile>> fetchUsers() async {
    final col = _usersCol;
    if (col == null) return {};
    try {
      final snapshot = await col.get();
      final map = <String, UserProfile>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final ratingsList = (data['ratings'] as List<dynamic>? ?? [])
            .map((r) => Rating(
                  stars: (r['stars'] as num?)?.toInt() ?? 5,
                  comment: r['comment'] ?? '',
                  fromUsername: r['fromUsername'] ?? '',
                ))
            .toList();

        YearLevel? year;
        if (data['year'] != null) {
          try {
            year = YearLevel.values.byName(data['year']);
          } catch (_) {}
        }

        final user = UserProfile(
          username: data['username'] ?? doc.id,
          password: data['password'] ?? '',
          year: year,
          campus: data['campus'] ?? 'BSU',
          favoriteSubjects:
              List<String>.from(data['favoriteSubjects'] ?? []),
          contact: data['contact'] ?? '',
          description: data['description'] ?? '',
          ratings: ratingsList,
          profileComplete: data['profileComplete'] ?? false,
        );
        map[user.username.toLowerCase()] = user;
      }
      return map;
    } catch (e) {
      debugPrint('Firestore fetchUsers error: $e');
      return {};
    }
  }

  // --- Help Posts ---
  Future<void> savePost(HelpPost post) async {
    final col = _postsCol;
    if (col == null) return;
    try {
      await col.doc(post.id).set({
        'id': post.id,
        'tutee': post.tutee,
        'campus': post.campus,
        'subject': post.subject,
        'course': post.course,
        'description': post.description,
        'createdAt': Timestamp.fromDate(post.createdAt),
        'status': post.status.name,
      });
    } catch (e) {
      debugPrint('Firestore savePost error: $e');
    }
  }

  Future<List<HelpPost>> fetchPosts() async {
    final col = _postsCol;
    if (col == null) return [];
    try {
      final snapshot = await col.orderBy('createdAt', descending: true).get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        PostStatus status = PostStatus.open;
        if (data['status'] != null) {
          try {
            status = PostStatus.values.byName(data['status']);
          } catch (_) {}
        }
        return HelpPost(
          id: data['id'] ?? doc.id,
          tutee: data['tutee'] ?? '',
          campus: data['campus'] ?? 'BSU',
          subject: data['subject'] ?? '',
          course: data['course'] ?? '',
          description: data['description'] ?? '',
          createdAt: timestamp,
          status: status,
        );
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetchPosts error: $e');
      return [];
    }
  }

  // --- Tutor Offers ---
  Future<void> saveOffer(TutorOffer offer) async {
    final col = _offersCol;
    if (col == null) return;
    try {
      await col.doc(offer.id).set({
        'id': offer.id,
        'postId': offer.postId,
        'tutor': offer.tutor,
        'tutee': offer.tutee,
        'status': offer.status.name,
        'createdAt': Timestamp.fromDate(offer.createdAt),
      });
    } catch (e) {
      debugPrint('Firestore saveOffer error: $e');
    }
  }

  Future<List<TutorOffer>> fetchOffers() async {
    final col = _offersCol;
    if (col == null) return [];
    try {
      final snapshot = await col.get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        OfferStatus status = OfferStatus.pending;
        if (data['status'] != null) {
          try {
            status = OfferStatus.values.byName(data['status']);
          } catch (_) {}
        }
        return TutorOffer(
          id: data['id'] ?? doc.id,
          postId: data['postId'] ?? '',
          tutor: data['tutor'] ?? '',
          tutee: data['tutee'] ?? '',
          status: status,
          createdAt: timestamp,
        );
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetchOffers error: $e');
      return [];
    }
  }

  // --- Sessions ---
  Future<void> saveSession(TutoringSession session) async {
    final col = _sessionsCol;
    if (col == null) return;
    try {
      await col.doc(session.id).set({
        'id': session.id,
        'tutor': session.tutor,
        'tutee': session.tutee,
        'subject': session.subject,
        'course': session.course,
        'postId': session.postId,
        'createdAt': Timestamp.fromDate(session.createdAt),
        'status': session.status.name,
        'tutorNote': session.tutorNote,
        'tuteeNote': session.tuteeNote,
        'cancelRequestedBy': session.cancelRequestedBy,
        'completeRequestedBy': session.completeRequestedBy,
        'rated': session.rated,
      });
    } catch (e) {
      debugPrint('Firestore saveSession error: $e');
    }
  }

  Future<List<TutoringSession>> fetchSessions() async {
    final col = _sessionsCol;
    if (col == null) return [];
    try {
      final snapshot = await col.get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        SessionStatus status = SessionStatus.active;
        if (data['status'] != null) {
          try {
            status = SessionStatus.values.byName(data['status']);
          } catch (_) {}
        }
        return TutoringSession(
          id: data['id'] ?? doc.id,
          tutor: data['tutor'] ?? '',
          tutee: data['tutee'] ?? '',
          subject: data['subject'] ?? '',
          course: data['course'] ?? '',
          postId: data['postId'] ?? '',
          createdAt: timestamp,
          status: status,
          tutorNote: data['tutorNote'] ?? '',
          tuteeNote: data['tuteeNote'] ?? '',
          cancelRequestedBy: data['cancelRequestedBy'],
          completeRequestedBy: data['completeRequestedBy'],
          rated: data['rated'] ?? false,
        );
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetchSessions error: $e');
      return [];
    }
  }

  // --- Notifications ---
  Future<void> saveNotification(AppNotification notif) async {
    final col = _notificationsCol;
    if (col == null) return;
    try {
      await col.doc(notif.id).set({
        'id': notif.id,
        'recipient': notif.recipient,
        'type': notif.type.name,
        'message': notif.message,
        'offerId': notif.offerId,
        'sessionId': notif.sessionId,
        'createdAt': Timestamp.fromDate(notif.createdAt),
        'read': notif.read,
      });
    } catch (e) {
      debugPrint('Firestore saveNotification error: $e');
    }
  }

  Future<List<AppNotification>> fetchNotifications() async {
    final col = _notificationsCol;
    if (col == null) return [];
    try {
      final snapshot =
          await col.orderBy('createdAt', descending: true).get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        NotificationType type = NotificationType.newOffer;
        if (data['type'] != null) {
          try {
            type = NotificationType.values.byName(data['type']);
          } catch (_) {}
        }
        return AppNotification(
          id: data['id'] ?? doc.id,
          recipient: data['recipient'] ?? '',
          type: type,
          message: data['message'] ?? '',
          offerId: data['offerId'],
          sessionId: data['sessionId'],
          createdAt: timestamp,
          read: data['read'] ?? false,
        );
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetchNotifications error: $e');
      return [];
    }
  }

  Future<void> clearAllData() async {
    final cols = [_usersCol, _postsCol, _offersCol, _notificationsCol, _sessionsCol];
    for (var col in cols) {
      if (col == null) continue;
      try {
        final snap = await col.get();
        for (var doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint('Firestore delete error: $e');
      }
    }
  }

  Future<void> clearAllUsers() async {
    final col = _usersCol;
    if (col == null) return;
    try {
      final snap = await col.get();
      for (var doc in snap.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Firestore delete users error: $e');
    }
  }
}
