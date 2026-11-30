import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app_constants/firestore_collections.dart';
import '../../models/investment_ticket.dart';
import '../../models/investor_profile.dart';
import '../../models/startup.dart';
import '../../recommender/content_ranker.dart' as ranker;
import '../../recommender/knowledge_filter.dart';
import '../firebase_services/firestore_service.dart';

/// Matching from the real Firestore data (lib/recommender has the rules).
class MatchingRepository {
  MatchingRepository({FirestoreService? firestore, this.live = true})
    : _firestore = firestore ?? FirestoreService();

  /// Watch the pools with listeners (the app) or read them once (tests).
  final bool live;

  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// How long the first answer of a listener may take.
  static const _firstAnswer = Duration(seconds: 15);

  /// The app-wide instance.
  static MatchingRepository instance = MatchingRepository();

  static const _maxAge = Duration(minutes: 10);

  final FirestoreService _firestore;

  _Pool? _startups;
  _Pool? _investors;
  _Pool? _tickets;
  _LivePool? _liveStartups;
  _LivePool? _liveInvestors;
  _LivePool? _liveTickets;

  final Map<String, Startup> _shownStartups = {};
  final Map<String, InvestorProfile> _shownInvestors = {};

  Startup? startupById(String id) => _shownStartups[id];
  InvestorProfile? investorById(String id) => _shownInvestors[id];

  /// Every listed startup: public (only those are read) and not closed.
  Future<List<Startup>> publicStartups({bool refresh = false}) async {
    final docs = await _pool(
      refresh,
      () => _liveStartups,
      (p) => _liveStartups = p,
      () => _startups,
      (p) => _startups = p,
      () => _firestore.watchWhereEqual(
        FirestoreCollections.startups,
        StartupFields.isPublic,
        true,
      ),
      () => _firestore.queryWhereEqual(
        FirestoreCollections.startups,
        StartupFields.isPublic,
        true,
      ),
    );
    final out = <Startup>[];
    for (final d in docs) {
      // A document the app can't show is never matched.
      final s = Startup.fromMap(d.id, d.data);
      if (s == null || !s.isListed) continue;
      _shownStartups[d.id] = s;
      out.add(s);
    }
    return out;
  }

  static List<ranker.MatchResult> matchesForTicket(
    InvestmentTicket ticket,
    List<String> commerceModels,
    List<Startup> startups,
  ) {
    final models = MatchInvestor.fromMap(ticket.investorId, {
      UserFields.preferredCommerceModels: commerceModels,
    }).models;
    return ranker.matchesForTicket(matchTicketOf(ticket), models, [
      for (final s in startups) matchStartupOf(s),
    ]);
  }

  /// A Startup as matching reads it (its stored values).
  static MatchStartup matchStartupOf(Startup s) =>
      MatchStartup.fromMap(s.id, s.toMap());

  /// An InvestmentTicket as matching reads it.
  static MatchTicket matchTicketOf(InvestmentTicket t) =>
      MatchTicket.fromMap(t.id, {
        ...t.editableFields(),
        TicketFields.investorId: t.investorId,
        TicketFields.status: t.status.value,
      });

  Future<List<ranker.MatchResult>> investorsForStartup(
    Startup startup, {
    bool refresh = false,
  }) async {
    if (startup.isClosed) return const [];
    final docs = await _pool(
      refresh,
      () => _liveInvestors,
      (p) => _liveInvestors = p,
      () => _investors,
      (p) => _investors = p,
      () => _firestore.watchWhereEqual(
        FirestoreCollections.investors,
        UserFields.role,
        'investor',
      ),
      () => _firestore.queryWhereEqual(
        FirestoreCollections.investors,
        UserFields.role,
        'investor',
      ),
    );
    final ticketDocs = await _pool(
      refresh,
      () => _liveTickets,
      (p) => _liveTickets = p,
      () => _tickets,
      (p) => _tickets = p,
      () => _firestore.watchWhereEqual(
        FirestoreCollections.tickets,
        TicketFields.status,
        TicketFields.open,
      ),
      () => _firestore.queryWhereEqual(
        FirestoreCollections.tickets,
        TicketFields.status,
        TicketFields.open,
      ),
    );
    final data = {for (final d in docs) d.id: d.data};
    // Every match, as an investor's ticket shows every startup that fits it.
    final results = ranker.matchesForStartup(
      matchStartupOf(startup),
      [for (final d in docs) MatchInvestor.fromMap(d.id, d.data)],
      tickets: [for (final d in ticketDocs) MatchTicket.fromMap(d.id, d.data)],
      limit: docs.length,
    );
    for (final r in results) {
      _shownInvestors[r.id] = _profile(r.id, data[r.id]!);
    }
    return results;
  }

  /// Forgets the loaded pools and stops the listeners.
  void clear() {
    _liveStartups?.cancel();
    _liveInvestors?.cancel();
    _liveTickets?.cancel();
    _liveStartups = null;
    _liveInvestors = null;
    _liveTickets = null;
    _startups = null;
    _investors = null;
    _tickets = null;
    _shownStartups.clear();
    _shownInvestors.clear();
  }

  /// One pool's documents: watched (live) or read once and cached.
  Future<List<FirestoreDocument>> _pool(
    bool refresh,
    _LivePool? Function() liveNow,
    void Function(_LivePool) keepLive,
    _Pool? Function() cachedNow,
    void Function(_Pool) keepCached,
    Stream<List<FirestoreDocument>> Function() watch,
    Future<List<FirestoreDocument>> Function() read,
  ) => live
      ? _watch(liveNow(), watch, keepLive)
      : _load(cachedNow(), refresh, read, keepCached);

  Future<List<FirestoreDocument>> _watch(
    _LivePool? current,
    Stream<List<FirestoreDocument>> Function() watch,
    void Function(_LivePool) keep,
  ) async {
    var pool = current;
    if (pool == null || pool.failed) {
      pool?.cancel();
      pool = _LivePool(watch(), () => changes.value++);
      keep(pool);
    }
    try {
      await pool.ready.timeout(_firstAnswer);
    } catch (_) {
      pool.failed = true;
      pool.cancel();
      rethrow;
    }
    return pool.docs;
  }

  Future<List<FirestoreDocument>> _load(
    _Pool? cached,
    bool refresh,
    Future<List<FirestoreDocument>> Function() read,
    void Function(_Pool) keep,
  ) async {
    if (!refresh &&
        cached != null &&
        DateTime.now().difference(cached.at) < _maxAge) {
      return cached.docs;
    }
    final docs = await read();
    keep(_Pool(docs, DateTime.now()));
    return docs;
  }

  /// Longest bio shown whole on a card.
  static const cardBioMax = 120;

  static String cardPreview(String bio) {
    final flat = bio.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= cardBioMax) return flat;
    var cut = flat.substring(0, cardBioMax);
    final space = cut.lastIndexOf(' ');
    if (space > cardBioMax ~/ 2) cut = cut.substring(0, space);
    return '${cut.replaceFirst(RegExp(r'[\s.,;:!?-]+$'), '')}…';
  }

  /// An investors/{id} document as the profile founders see.
  static InvestorProfile _profile(String id, Map<String, dynamic> d) {
    List<String> labels(Object? raw) => [
      if (raw is List)
        for (final v in raw)
          if (v is String && v != 'Other') v,
    ];
    String? text(String field) {
      final v = d[field];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final city = text(UserFields.city) ?? '';
    final bio = text(UserFields.bio);
    return InvestorProfile(
      id: id,
      name: text(UserFields.fullName) ?? 'Investor',
      title: switch (text(UserFields.title)) {
        null || 'Investor' => 'Angel Investor',
        final t => t,
      },
      city: city,
      sectors: labels(d[UserFields.preferredSectors]),
      stages: labels(d[UserFields.preferredStages]),
      ticketRange: text(UserFields.ticketSize) ?? '',
      locations: [if (city.isNotEmpty) city],
      about: bio == null ? null : cardPreview(bio),
      bio: bio,
      linkedin: text(UserFields.linkedin),
      valueOffered: text(UserFields.valueOffered),
      hopeToGain: text(UserFields.lookingFor),
    );
  }
}

class _Pool {
  const _Pool(this.docs, this.at);

  final List<FirestoreDocument> docs;
  final DateTime at;
}

/// A pool kept up to date by a Firestore listener.
class _LivePool {
  _LivePool(Stream<List<FirestoreDocument>> stream, this._onChange) {
    _sub = stream.listen(
      (docs) {
        this.docs = docs;
        if (_ready.isCompleted) {
          _onChange();
        } else {
          _ready.complete();
        }
      },
      onError: (Object e) {
        failed = true;
        if (!_ready.isCompleted) _ready.completeError(e);
      },
    );
  }

  final VoidCallback _onChange;
  final Completer<void> _ready = Completer<void>();
  late final StreamSubscription<List<FirestoreDocument>> _sub;
  List<FirestoreDocument> docs = const [];
  bool failed = false;

  Future<void> get ready => _ready.future;

  void cancel() => _sub.cancel();
}
