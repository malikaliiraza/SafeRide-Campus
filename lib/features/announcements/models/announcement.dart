import 'package:flutter/material.dart';

import '../../../core/app_localization.dart';
import '../../../core/app_theme.dart';

/// One announcement posted by the transport office, read by students in
/// the in-app feed ([AnnouncementRepository]).
///
/// Announcements are general notices, delay alerts, route changes or
/// urgent alerts. They live on this device only — the office posts them
/// on this phone and students read them here. Sending an announcement to
/// students' own phones needs a backend and is roadmap, and nothing here
/// pretends otherwise.
enum AnnouncementKind { general, delay, routeChange, urgent }

extension AnnouncementKindStyle on AnnouncementKind {
  /// The label students see, e.g. "Delay alert" — in the app's current
  /// language.
  String get label {
    final l10n = AppLocalizations.current;
    return switch (this) {
      AnnouncementKind.general => l10n.announcementKindGeneral,
      AnnouncementKind.delay => l10n.announcementKindDelay,
      AnnouncementKind.routeChange => l10n.announcementKindRouteChange,
      AnnouncementKind.urgent => l10n.announcementKindUrgent,
    };
  }

  /// The theme colour for the kind's chip: amber for delays, red for
  /// urgent alerts, teal for route changes, green for general notices.
  Color get color {
    switch (this) {
      case AnnouncementKind.general:
        return AppTheme.onTimeGreen;
      case AnnouncementKind.delay:
        return AppTheme.alertAmber;
      case AnnouncementKind.routeChange:
        return AppTheme.primaryTeal;
      case AnnouncementKind.urgent:
        return AppTheme.dangerRed;
    }
  }
}

class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    this.routeId,
    this.routeName,
    required this.postedAt,
  });

  /// Repository-assigned id, e.g. "ANN-483920" (see
  /// [AnnouncementRepository.nextId]).
  final String id;

  /// Short headline, e.g. "Route A delayed 15 minutes (Sample)".
  final String title;

  /// The full notice text.
  final String body;

  /// What kind of notice this is — general, delay, route change, urgent.
  final AnnouncementKind kind;

  /// Id of the route this announcement is about, when it is about one
  /// route; null means it applies to all routes.
  final String? routeId;

  /// Name of the route this announcement is about, when one was picked.
  final String? routeName;

  /// When the transport office posted the announcement.
  final DateTime postedAt;

  Announcement copyWith({
    String? id,
    String? title,
    String? body,
    AnnouncementKind? kind,
    String? routeId,
    String? routeName,
    DateTime? postedAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      kind: kind ?? this.kind,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      postedAt: postedAt ?? this.postedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'body': body,
      'kind': kind.name,
      'routeId': routeId,
      'routeName': routeName,
      'postedAt': postedAt.toIso8601String(),
    };
  }

  /// Throws on a missing or malformed field, so the repository can skip
  /// a corrupt stored entry instead of crashing.
  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      kind: AnnouncementKind.values.firstWhere(
        (kind) => kind.name == json['kind'] as String,
      ),
      routeId: json['routeId'] as String?,
      routeName: json['routeName'] as String?,
      postedAt: DateTime.parse(json['postedAt'] as String),
    );
  }
}
