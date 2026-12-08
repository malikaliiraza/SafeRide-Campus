import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../data/announcement_repository.dart';
import '../models/announcement.dart';

/// The announcements feed: what the transport office has posted — delay
/// alerts, route changes and general notices — newest first.
///
/// Tapping an announcement marks it read and expands its full text;
/// tapping again collapses it. Unread announcements show a bold title
/// with an amber dot. Deleting asks first. When there is nothing to show,
/// the screen says so honestly instead of inventing a notice.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  /// Ids of announcements whose full body is expanded right now.
  final Set<String> _expandedIds = <String>{};

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "Just now", "Xm ago", "Xh ago", "Yesterday", or "d Mon yyyy".
  String _relativeLabel(DateTime postedAt) {
    final now = DateTime.now();
    final diff = now.difference(postedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    final today = DateTime(now.year, now.month, now.day);
    final postedDay = DateTime(postedAt.year, postedAt.month, postedAt.day);
    if (today.difference(postedDay).inDays == 1) return 'Yesterday';
    return '${postedAt.day} ${_months[postedAt.month - 1]} ${postedAt.year}';
  }

  Future<void> _toggleExpanded(Announcement announcement) async {
    await context.read<AnnouncementRepository>().markRead(announcement.id);
    if (!mounted) return;
    setState(() {
      if (_expandedIds.contains(announcement.id)) {
        _expandedIds.remove(announcement.id);
      } else {
        _expandedIds.add(announcement.id);
      }
    });
  }

  Future<void> _confirmDelete(Announcement announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this announcement?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context
          .read<AnnouncementRepository>()
          .removeAnnouncement(announcement.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<AnnouncementRepository>();
    final announcements = repository.announcements;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements'),
        actions: [
          if (repository.unreadCount > 0)
            TextButton(
              onPressed: () => repository.markAllRead(),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: announcements.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(AppTheme.spacing),
              child: Center(
                child: Text(
                  'No announcements yet — the transport office posts delay alerts and notices here.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppTheme.spacing),
              itemCount: announcements.length,
              itemBuilder: (context, index) {
                final announcement = announcements[index];
                final unread = !repository.isRead(announcement.id);
                final expanded = _expandedIds.contains(announcement.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => _toggleExpanded(announcement),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _KindChip(kind: announcement.kind),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  announcement.title,
                                  style: TextStyle(
                                    fontWeight: unread
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (unread)
                                const Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: AppTheme.alertAmber,
                                ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip:
                                    'Delete ${announcement.title}',
                                onPressed: () =>
                                    _confirmDelete(announcement),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            announcement.body,
                            maxLines: expanded ? null : 2,
                            overflow: expanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (announcement.routeName != null) ...[
                                const Icon(
                                  Icons.route,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(announcement.routeName!),
                                const SizedBox(width: 12),
                              ],
                              Text(
                                _relativeLabel(announcement.postedAt),
                                style: const TextStyle(
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({required this.kind});

  final AnnouncementKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: kind.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        kind.label,
        style: TextStyle(
          color: kind.color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
