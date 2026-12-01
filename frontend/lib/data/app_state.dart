import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';

// Demo users: alice, bob, charlie (password: demo123)
class AppState extends ChangeNotifier {
  final Map<String, UserProfile> _users = {};
  UserProfile? _currentUser;
  List<HelpPost> _posts = [];
  List<TutorOffer> _offers = [];
  List<AppNotification> _notifications = [];
  List<TutoringSession> _sessions = [];
  bool _isLoadingFromFirestore = false;

  bool get isLoadingFromFirestore => _isLoadingFromFirestore;

  AppState({bool seedDemoData = false}) {
    if (seedDemoData) {
      _seedDemoUsers();
      _seedDemoPosts();
      _seedDemoOffers();
      _seedDemoNotifications();
      _seedDemoSessions();
    }
    syncFromFirestore();
  }

  // Tracks in-flight Firestore writes so a refresh never reads stale data
  // before our own changes have finished saving.
  final Set<Future<void>> _pendingWrites = {};

  void _track(Future<void> write) {
    _pendingWrites.add(write);
    write.whenComplete(() => _pendingWrites.remove(write));
  }

  void _persistSession(String id) {
    final s = sessionById(id);
    if (s != null) _track(FirestoreService.instance.saveSession(s));
  }

  void _persistOffer(String id) {
    for (final o in _offers) {
      if (o.id == id) _track(FirestoreService.instance.saveOffer(o));
    }
  }

  void _persistPost(String id) {
    for (final p in _posts) {
      if (p.id == id) _track(FirestoreService.instance.savePost(p));
    }
  }

  void _persistNotifs(Iterable<AppNotification> notifs) {
    for (final n in notifs) {
      _track(FirestoreService.instance.saveNotification(n));
    }
  }

  Future<void> syncFromFirestore() async {
    // Let any unsaved local changes reach Firestore first.
    if (_pendingWrites.isNotEmpty) {
      await Future.wait(_pendingWrites.toList());
    }

    _isLoadingFromFirestore = true;
    notifyListeners();

    try {
      final remoteUsers = await FirestoreService.instance.fetchUsers();
      if (remoteUsers.isNotEmpty) {
        _users.clear();
        _users.addAll(remoteUsers);
        if (_currentUser != null) {
          final fresh = _users[_currentUser!.username.toLowerCase()];
          if (fresh != null) _currentUser = fresh;
        }
      }

      final remotePosts = await FirestoreService.instance.fetchPosts();
      if (remotePosts.isNotEmpty) {
        _posts = remotePosts;
      }

      final remoteOffers = await FirestoreService.instance.fetchOffers();
      if (remoteOffers.isNotEmpty) {
        _offers = remoteOffers;
      }

      final remoteSessions = await FirestoreService.instance.fetchSessions();
      if (remoteSessions.isNotEmpty) {
        _sessions = remoteSessions;
      }

      final remoteNotifs = await FirestoreService.instance.fetchNotifications();
      if (remoteNotifs.isNotEmpty) {
        _notifications = remoteNotifs;
      }
    } catch (e) {
      debugPrint('Sync error: $e');
    } finally {
      _isLoadingFromFirestore = false;
      notifyListeners();
    }
  }

  Future<void> clearAllAccountsAndData() async {
    _users.clear();
    _currentUser = null;
    _posts = [];
    _offers = [];
    _notifications = [];
    _sessions = [];
    notifyListeners();
    await FirestoreService.instance.clearAllData();
  }

  UserProfile? get currentUser => _currentUser;
  Map<String, UserProfile> get users => _users;
  List<HelpPost> get posts => List.unmodifiable(_posts);
  List<TutorOffer> get offers => List.unmodifiable(_offers);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  List<TutoringSession> get sessions => List.unmodifiable(_sessions);

  UserProfile? userByUsername(String username) {
    return _users[username.trim().toLowerCase()];
  }

  void _seedDemoUsers() {
    final demoUsers = [
      UserProfile(
        username: 'alice',
        password: 'demo123',
        year: YearLevel.junior,
        campus: 'BSU',
        favoriteSubjects: ['Math', 'Computer Science'],
        contact: 'alice@bsu.edu',
        description: 'CS major who loves helping with algorithms and calculus!',
        ratings: [
          Rating(stars: 5, comment: 'Super helpful and clear explanation!', fromUsername: 'bob'),
          Rating(stars: 4, comment: 'Great tutor.', fromUsername: 'charlie'),
        ],
        profileComplete: true,
      ),
      UserProfile(
        username: 'bob',
        password: 'demo123',
        year: YearLevel.sophomore,
        campus: 'BSU',
        favoriteSubjects: ['Science', 'Engineering'],
        contact: 'bob_physics@bsu.edu',
        description: "Physics & Engineering nerd. Let's solve physics problems together.",
        ratings: [
          Rating(stars: 5, comment: 'Amazing session!', fromUsername: 'alice'),
        ],
        profileComplete: true,
      ),
      UserProfile(
        username: 'charlie',
        password: 'demo123',
        year: YearLevel.senior,
        campus: 'BSU',
        favoriteSubjects: ['History', 'Art'],
        contact: 'charlie_history@bsu.edu',
        description: 'Senior art history enthusiast ready to assist.',
        ratings: [
          Rating(stars: 4, comment: 'Very knowledgeable.', fromUsername: 'alice'),
        ],
        profileComplete: true,
      ),
    ];

    for (var user in demoUsers) {
      _users[user.username.toLowerCase()] = user;
    }
  }

  void _seedDemoPosts() {
    _posts = [
      HelpPost(
        id: 'post_1',
        tutee: 'alice',
        campus: 'BSU',
        subject: 'Math',
        course: 'MATH 101',
        description: 'Need help understanding limits and basic derivatives before the quiz.',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        status: PostStatus.open,
      ),
      HelpPost(
        id: 'post_2',
        tutee: 'alice',
        campus: 'BSU',
        subject: 'Computer Science',
        course: 'CS 101',
        description: 'Struggling with recursion concepts in programming assignments.',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        status: PostStatus.open,
      ),
      HelpPost(
        id: 'post_3',
        tutee: 'bob',
        campus: 'BSU',
        subject: 'Science',
        course: 'PHYS 101',
        description: 'Looking for study partner for Newton laws and kinematics problem sets.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        status: PostStatus.open,
      ),
      HelpPost(
        id: 'post_4',
        tutee: 'bob',
        campus: 'BSU',
        subject: 'Engineering',
        course: 'ENGR 101',
        description: 'Review session for statics truss analysis problem solving.',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        status: PostStatus.open,
      ),
      HelpPost(
        id: 'post_5',
        tutee: 'charlie',
        campus: 'BSU',
        subject: 'History',
        course: 'HIST 101',
        description: 'Brainstorming session for world history essay thesis statement.',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        status: PostStatus.open,
      ),
    ];
  }

  void _seedDemoOffers() {
    _offers = [
      TutorOffer(
        id: 'offer_1',
        postId: 'post_1', // alice's post
        tutor: 'bob',
        tutee: 'alice',
        status: OfferStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];
  }

  void _seedDemoNotifications() {
    _notifications = [
      AppNotification(
        id: 'notif_1',
        recipient: 'alice',
        type: NotificationType.newOffer,
        message: 'bob wants to tutor you in Math (MATH 101)',
        offerId: 'offer_1',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        read: false,
      ),
    ];
  }

  void _seedDemoSessions() {
    final now = DateTime.now();
    _sessions = [
      TutoringSession(
        id: 'session_charlie_alice',
        tutor: 'charlie',
        tutee: 'alice',
        subject: 'History',
        course: 'HIST 101',
        postId: 'post_5',
        createdAt: now.subtract(const Duration(days: 1)),
        status: SessionStatus.active,
      ),
    ];
  }

  String? createPost({
    required String subject,
    required String course,
    required String description,
  }) {
    final trimmedSubject = subject.trim();
    final trimmedCourse = course.trim();
    final trimmedDesc = description.trim();

    if (_currentUser == null) {
      return 'You must be logged in to create a post.';
    }
    if (trimmedSubject.isEmpty || trimmedCourse.isEmpty || trimmedDesc.isEmpty) {
      return 'All fields are required.';
    }
    if (trimmedDesc.length > 200) {
      return 'Description must be at most 200 characters.';
    }

    final openCount = _posts
        .where((p) =>
            p.tutee.toLowerCase() == _currentUser!.username.toLowerCase() &&
            p.status == PostStatus.open)
        .length;

    if (openCount >= 3) {
      return 'You can only have 3 open requests.';
    }

    final newPost = HelpPost(
      id: '${DateTime.now().millisecondsSinceEpoch}_${_posts.length}',
      tutee: _currentUser!.username,
      campus: 'BSU',
      subject: trimmedSubject,
      course: trimmedCourse,
      description: trimmedDesc,
      createdAt: DateTime.now(),
      status: PostStatus.open,
    );

    _posts = [..._posts, newPost];
    FirestoreService.instance.savePost(newPost);
    notifyListeners();
    return null;
  }

  String? cancelPost(String id) {
    if (_currentUser == null) return 'Not logged in.';
    final post = _posts.cast<HelpPost?>().firstWhere(
          (p) => p?.id == id,
          orElse: () => null,
        );
    if (post == null) return 'Post not found.';
    if (post.tutee.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'Only the tutee who created this post can cancel it.';
    }

    final now = DateTime.now();
    final pendingForPost = _offers
        .where((o) => o.postId == id && o.status == OfferStatus.pending)
        .toList();

    _posts = _posts.map((p) {
      if (p.id == id) {
        return p.copyWith(status: PostStatus.cancelled);
      }
      return p;
    }).toList();

    _offers = _offers.map((o) {
      if (o.postId == id && o.status == OfferStatus.pending) {
        return o.copyWith(status: OfferStatus.declined);
      }
      return o;
    }).toList();

    final cancelNotifs = pendingForPost.map((o) => AppNotification(
          id: '${now.millisecondsSinceEpoch}_canc_${o.id}',
          recipient: o.tutor,
          type: NotificationType.offerDeclined,
          message: 'The request for ${post.subject} was cancelled.',
          offerId: o.id,
          createdAt: now,
          read: false,
        ));

    final cancelNotifList = cancelNotifs.toList();
    _notifications = [..._notifications, ...cancelNotifList];
    _persistPost(id);
    for (final o in pendingForPost) {
      _persistOffer(o.id);
    }
    _persistNotifs(cancelNotifList);
    notifyListeners();
    return null;
  }

  List<HelpPost> openPostsBy(String username) {
    return _posts
        .where((p) =>
            p.tutee.toLowerCase() == username.toLowerCase() &&
            p.status == PostStatus.open)
        .toList();
  }

  String? sendOffer(String postId) {
    if (_currentUser == null) {
      return 'You must be logged in to send an offer.';
    }
    final post = _posts.cast<HelpPost?>().firstWhere(
          (p) => p?.id == postId,
          orElse: () => null,
        );
    if (post == null) {
      return 'Post not found.';
    }
    if (post.tutee.toLowerCase() == _currentUser!.username.toLowerCase()) {
      return 'You cannot offer on your own post.';
    }
    if (post.status != PostStatus.open) {
      return 'This post is no longer open.';
    }
    if (hasPendingOffer(_currentUser!.username, postId)) {
      return 'You already sent a request for this post.';
    }
    final pendingCount = pendingOffersBy(_currentUser!.username).length;
    if (pendingCount >= 3) {
      return 'You can only have 3 pending requests.';
    }

    final now = DateTime.now();
    final newOffer = TutorOffer(
      id: '${now.millisecondsSinceEpoch}_${_offers.length}',
      postId: postId,
      tutor: _currentUser!.username,
      tutee: post.tutee,
      status: OfferStatus.pending,
      createdAt: now,
    );

    final newNotif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_notif',
      recipient: post.tutee,
      type: NotificationType.newOffer,
      message: '${_currentUser!.username} wants to tutor you in ${post.subject} (${post.course})',
      offerId: newOffer.id,
      createdAt: now,
      read: false,
    );

    _offers = [..._offers, newOffer];
    _notifications = [..._notifications, newNotif];
    FirestoreService.instance.saveOffer(newOffer);
    FirestoreService.instance.saveNotification(newNotif);
    notifyListeners();
    return null;
  }

  void withdrawOffer(String id) {
    _offers = _offers.map((o) {
      if (o.id == id) {
        return o.copyWith(status: OfferStatus.withdrawn);
      }
      return o;
    }).toList();
    _persistOffer(id);
    notifyListeners();
  }

  List<TutorOffer> pendingOffersBy(String tutor) {
    return _offers
        .where((o) =>
            o.tutor.toLowerCase() == tutor.toLowerCase() &&
            o.status == OfferStatus.pending)
        .toList();
  }

  List<TutorOffer> pendingOffersForTutee(String tutee) {
    return _offers
        .where((o) =>
            o.tutee.toLowerCase() == tutee.toLowerCase() &&
            o.status == OfferStatus.pending)
        .toList();
  }

  bool hasPendingOffer(String tutor, String postId) {
    return _offers.any((o) =>
        o.tutor.toLowerCase() == tutor.toLowerCase() &&
        o.postId == postId &&
        o.status == OfferStatus.pending);
  }

  String? acceptOffer(String offerId) {
    if (_currentUser == null) return 'Not logged in.';
    final offer = _offers.cast<TutorOffer?>().firstWhere(
          (o) => o?.id == offerId,
          orElse: () => null,
        );
    if (offer == null) return 'Offer not found.';
    if (offer.tutee.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'Only the tutee can accept this offer.';
    }
    if (offer.status != OfferStatus.pending) {
      return 'Offer is no longer pending.';
    }

    final post = _posts.cast<HelpPost?>().firstWhere(
          (p) => p?.id == offer.postId,
          orElse: () => null,
        );
    if (post == null) return 'Associated post not found.';

    final now = DateTime.now();

    // Identify offers that are pending right before accepting this offer
    final pendingOffersOnPost = _offers
        .where((o) => o.postId == offer.postId && o.status == OfferStatus.pending && o.id != offer.id)
        .toList();

    // 1. Mark offer accepted, 2. Decline other pending offers on this post
    _offers = _offers.map((o) {
      if (o.id == offerId) {
        return o.copyWith(status: OfferStatus.accepted);
      }
      if (o.postId == offer.postId && o.status == OfferStatus.pending) {
        return o.copyWith(status: OfferStatus.declined);
      }
      return o;
    }).toList();

    // 3. Mark post matched
    _posts = _posts.map((p) {
      if (p.id == offer.postId) {
        return p.copyWith(status: PostStatus.matched);
      }
      return p;
    }).toList();

    // 4. Create active tutoring session
    final newSession = TutoringSession(
      id: '${now.millisecondsSinceEpoch}_session',
      tutor: offer.tutor,
      tutee: offer.tutee,
      subject: post.subject,
      course: post.course,
      postId: post.id,
      createdAt: now,
      status: SessionStatus.active,
    );
    _sessions = [..._sessions, newSession];

    // 5. Notify accepted tutor
    final acceptedNotif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_acc',
      recipient: offer.tutor,
      type: NotificationType.offerAccepted,
      message: 'Your request to tutor @${offer.tutee} in ${post.subject} was accepted!',
      offerId: offer.id,
      createdAt: now,
      read: false,
    );

    // 6. Notify ONLY the offers that were pending and got declined in this call
    final declinedNotifs = pendingOffersOnPost.map((d) => AppNotification(
          id: '${now.millisecondsSinceEpoch}_dec_${d.id}',
          recipient: d.tutor,
          type: NotificationType.offerDeclined,
          message: 'Your request for @${d.tutee} in ${post.subject} was declined.',
          offerId: d.id,
          createdAt: now,
          read: false,
        ));

    _notifications = [..._notifications, acceptedNotif, ...declinedNotifs];
    FirestoreService.instance.saveSession(newSession);
    for (final o in _offers.where((o) => o.postId == offer.postId)) {
      _track(FirestoreService.instance.saveOffer(o));
    }
    FirestoreService.instance.savePost(post.copyWith(status: PostStatus.matched));
    FirestoreService.instance.saveNotification(acceptedNotif);
    for (var n in declinedNotifs) {
      FirestoreService.instance.saveNotification(n);
    }
    notifyListeners();
    return null;
  }

  String? declineOffer(String offerId) {
    if (_currentUser == null) return 'Not logged in.';
    final offer = _offers.cast<TutorOffer?>().firstWhere(
          (o) => o?.id == offerId,
          orElse: () => null,
        );
    if (offer == null) return 'Offer not found.';
    if (offer.tutee.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'Only the tutee can decline this offer.';
    }
    if (offer.status != OfferStatus.pending) {
      return 'Offer is no longer pending.';
    }

    final post = _posts.cast<HelpPost?>().firstWhere(
          (p) => p?.id == offer.postId,
          orElse: () => null,
        );
    final now = DateTime.now();

    _offers = _offers.map((o) {
      if (o.id == offerId) {
        return o.copyWith(status: OfferStatus.declined);
      }
      return o;
    }).toList();

    final declineNotif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_dec',
      recipient: offer.tutor,
      type: NotificationType.offerDeclined,
      message: 'Your request for @${offer.tutee} in ${post?.subject ?? 'subject'} was declined.',
      offerId: offer.id,
      createdAt: now,
      read: false,
    );

    _notifications = [..._notifications, declineNotif];
    _persistOffer(offerId);
    _persistNotifs([declineNotif]);
    notifyListeners();
    return null;
  }

  TutoringSession? sessionById(String id) {
    return _sessions.cast<TutoringSession?>().firstWhere(
          (s) => s?.id == id,
          orElse: () => null,
        );
  }

  String? updateSessionNote(String sessionId, String note) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.status != SessionStatus.active) {
      return 'Can only edit notes on active sessions.';
    }
    final trimmed = note.trim();
    if (trimmed.length > 200) {
      return 'Note must be at most 200 characters.';
    }

    final isTutor = session.tutor.toLowerCase() == _currentUser!.username.toLowerCase();
    final isTutee = session.tutee.toLowerCase() == _currentUser!.username.toLowerCase();

    if (!isTutor && !isTutee) {
      return 'You are not part of this session.';
    }

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        if (isTutor) {
          return s.copyWith(tutorNote: trimmed);
        } else {
          return s.copyWith(tuteeNote: trimmed);
        }
      }
      return s;
    }).toList();

    _persistSession(sessionId);
    notifyListeners();
    return null;
  }

  String? requestCancel(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.status != SessionStatus.active) {
      return 'Session is not active.';
    }
    if (session.cancelRequestedBy != null || session.completeRequestedBy != null) {
      return 'A cancellation or completion request is already pending.';
    }

    final isTutor = session.tutor.toLowerCase() == _currentUser!.username.toLowerCase();
    final isTutee = session.tutee.toLowerCase() == _currentUser!.username.toLowerCase();
    if (!isTutor && !isTutee) return 'You are not part of this session.';

    final otherUser = isTutor ? session.tutee : session.tutor;
    final now = DateTime.now();

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(cancelRequestedBy: _currentUser!.username);
      }
      return s;
    }).toList();

    final notif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_req_canc',
      recipient: otherUser,
      type: NotificationType.cancelRequested,
      message: '@${_currentUser!.username} wants to cancel the session for ${session.subject} (${session.course}).',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );
    _notifications = [..._notifications, notif];
    _persistSession(sessionId);
    _persistNotifs([notif]);
    notifyListeners();
    return null;
  }

  String? withdrawCancelRequest(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.cancelRequestedBy == null ||
        session.cancelRequestedBy!.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'You did not request cancellation.';
    }

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(cancelRequestedBy: null);
      }
      return s;
    }).toList();
    _persistSession(sessionId);
    notifyListeners();
    return null;
  }

  String? confirmCancel(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.cancelRequestedBy == null) return 'No cancellation requested.';
    if (session.cancelRequestedBy!.toLowerCase() == _currentUser!.username.toLowerCase()) {
      return 'You cannot confirm your own cancellation request.';
    }

    final requester = session.cancelRequestedBy!;
    final now = DateTime.now();

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(status: SessionStatus.cancelled, cancelRequestedBy: null);
      }
      return s;
    }).toList();

    final notif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_conf_canc',
      recipient: requester,
      type: NotificationType.cancelConfirmed,
      message: 'Your cancellation request for ${session.subject} was confirmed by @${_currentUser!.username}.',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );
    _notifications = [..._notifications, notif];
    _persistSession(sessionId);
    _persistNotifs([notif]);
    notifyListeners();
    return null;
  }

  String? declineCancel(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.cancelRequestedBy == null) return 'No cancellation requested.';
    if (session.cancelRequestedBy!.toLowerCase() == _currentUser!.username.toLowerCase()) {
      return 'You cannot decline your own cancellation request.';
    }

    final requester = session.cancelRequestedBy!;
    final now = DateTime.now();

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(cancelRequestedBy: null);
      }
      return s;
    }).toList();

    final notif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_dec_canc',
      recipient: requester,
      type: NotificationType.cancelDeclined,
      message: 'Your cancellation request for ${session.subject} was declined by @${_currentUser!.username}.',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );
    _notifications = [..._notifications, notif];
    _persistSession(sessionId);
    _persistNotifs([notif]);
    notifyListeners();
    return null;
  }

  String? requestComplete(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.status != SessionStatus.active) {
      return 'Session is not active.';
    }
    if (session.cancelRequestedBy != null) {
      return 'Cannot request completion while cancellation is pending.';
    }
    if (session.completeRequestedBy != null) {
      return 'Completion request already pending.';
    }

    final isTutor = session.tutor.toLowerCase() == _currentUser!.username.toLowerCase();
    final isTutee = session.tutee.toLowerCase() == _currentUser!.username.toLowerCase();
    if (!isTutor && !isTutee) return 'You are not part of this session.';

    final otherUser = isTutor ? session.tutee : session.tutor;
    final now = DateTime.now();

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(completeRequestedBy: _currentUser!.username);
      }
      return s;
    }).toList();

    final notif = AppNotification(
      id: '${now.millisecondsSinceEpoch}_req_comp',
      recipient: otherUser,
      type: NotificationType.completeRequested,
      message: '@${_currentUser!.username} marked the session for ${session.subject} (${session.course}) as completed.',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );
    _notifications = [..._notifications, notif];
    _persistSession(sessionId);
    _persistNotifs([notif]);
    notifyListeners();
    return null;
  }

  String? withdrawCompleteRequest(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.completeRequestedBy == null ||
        session.completeRequestedBy!.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'You did not request completion.';
    }

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(completeRequestedBy: null);
      }
      return s;
    }).toList();
    _persistSession(sessionId);
    notifyListeners();
    return null;
  }

  String? confirmComplete(String sessionId) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.completeRequestedBy == null) return 'No completion requested.';
    if (session.completeRequestedBy!.toLowerCase() == _currentUser!.username.toLowerCase()) {
      return 'You cannot confirm your own completion request.';
    }

    final now = DateTime.now();

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(status: SessionStatus.completed, completeRequestedBy: null);
      }
      return s;
    }).toList();

    final notifTutor = AppNotification(
      id: '${now.millisecondsSinceEpoch}_comp_tutor',
      recipient: session.tutor,
      type: NotificationType.sessionCompleted,
      message: 'Session with @${session.tutee} for ${session.subject} completed.',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );

    final notifTutee = AppNotification(
      id: '${now.millisecondsSinceEpoch}_comp_tutee',
      recipient: session.tutee,
      type: NotificationType.sessionCompleted,
      message: 'Session with @${session.tutor} for ${session.subject} completed. Rate your tutor @${session.tutor}!',
      sessionId: sessionId,
      createdAt: now,
      read: false,
    );

    _notifications = [..._notifications, notifTutor, notifTutee];
    _persistSession(sessionId);
    _persistNotifs([notifTutor, notifTutee]);
    notifyListeners();
    return null;
  }

  String? rateTutor(String sessionId, int stars, String comment) {
    if (_currentUser == null) return 'Not logged in.';
    final session = sessionById(sessionId);
    if (session == null) return 'Session not found.';
    if (session.status != SessionStatus.completed) {
      return 'Session must be completed before rating.';
    }
    if (session.rated) {
      return 'Session has already been rated.';
    }
    if (session.tutee.toLowerCase() != _currentUser!.username.toLowerCase()) {
      return 'Only the tutee can rate the tutor.';
    }
    if (stars < 1 || stars > 5) {
      return 'Rating must be between 1 and 5 stars.';
    }
    final trimmedComment = comment.trim();
    if (trimmedComment.length > 200) {
      return 'Comment must be at most 200 characters.';
    }

    final tutorUser = userByUsername(session.tutor);
    if (tutorUser == null) return 'Tutor profile not found.';

    final newRating = Rating(
      stars: stars,
      comment: trimmedComment,
      fromUsername: session.tutee,
    );
    final updatedRatings = [...tutorUser.ratings, newRating];
    final updatedTutorProfile = tutorUser.copyWith(ratings: updatedRatings);

    _users[tutorUser.username.toLowerCase()] = updatedTutorProfile;

    _sessions = _sessions.map((s) {
      if (s.id == sessionId) {
        return s.copyWith(rated: true);
      }
      return s;
    }).toList();

    if (_currentUser!.username.toLowerCase() == tutorUser.username.toLowerCase()) {
      _currentUser = updatedTutorProfile;
    }

    _persistSession(sessionId);
    _track(FirestoreService.instance.saveUser(updatedTutorProfile));
    notifyListeners();
    return null;
  }

  List<TutoringSession> sessionsToRate(String username) {
    return _sessions
        .where((s) =>
            s.status == SessionStatus.completed &&
            !s.rated &&
            s.tutee.toLowerCase() == username.toLowerCase())
        .toList();
  }

  List<AppNotification> notificationsFor(String username) {
    final list = _notifications
        .where((n) => n.recipient.toLowerCase() == username.toLowerCase())
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int unreadCountFor(String username) {
    return notificationsFor(username).where((n) => !n.read).length;
  }

  void markAllRead(String username) {
    final changed = _notifications
        .where((n) =>
            n.recipient.toLowerCase() == username.toLowerCase() && !n.read)
        .map((n) => n.copyWith(read: true))
        .toList();
    _persistNotifs(changed);
    _notifications = _notifications.map((n) {
      if (n.recipient.toLowerCase() == username.toLowerCase() && !n.read) {
        return n.copyWith(read: true);
      }
      return n;
    }).toList();
    notifyListeners();
  }

  List<TutoringSession> sessionsFor(String username) {
    final list = _sessions
        .where((s) =>
            s.status == SessionStatus.active &&
            (s.tutor.toLowerCase() == username.toLowerCase() ||
                s.tutee.toLowerCase() == username.toLowerCase()))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  bool hasActiveSessionBetween(String a, String b) {
    return _sessions.any((s) =>
        s.status == SessionStatus.active &&
        ((s.tutor.toLowerCase() == a.toLowerCase() &&
                s.tutee.toLowerCase() == b.toLowerCase()) ||
            (s.tutor.toLowerCase() == b.toLowerCase() &&
                s.tutee.toLowerCase() == a.toLowerCase())));
  }

  String? register(String username, String password) {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty || password.isEmpty) {
      return 'Username and password cannot be empty.';
    }
    final key = trimmedUser.toLowerCase();
    if (_users.containsKey(key)) {
      return 'Username already exists. Please choose another.';
    }

    final newUser = UserProfile(
      username: trimmedUser,
      password: password,
      campus: 'BSU',
      profileComplete: false,
    );

    _users[key] = newUser;
    _currentUser = newUser;
    FirestoreService.instance.saveUser(newUser);
    notifyListeners();
    return null;
  }

  String? login(String username, String password) {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty || password.isEmpty) {
      return 'Username and password cannot be empty.';
    }
    final key = trimmedUser.toLowerCase();
    final user = _users[key];
    if (user == null || user.password != password) {
      return 'Invalid username or password.';
    }

    _currentUser = user;
    notifyListeners();
    return null;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  void updateCurrentUser(UserProfile updatedProfile) {
    final key = updatedProfile.username.toLowerCase();
    _users[key] = updatedProfile;
    _currentUser = updatedProfile;
    FirestoreService.instance.saveUser(updatedProfile);
    notifyListeners();
  }
}
