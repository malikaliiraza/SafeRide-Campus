import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_localization.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../data/announcement_repository.dart';
import '../models/announcement.dart';

/// Bottom-sheet form for the transport office to post an announcement.
///
/// Pops with the created [Announcement] on Post, or null when the sheet
/// is dismissed. The title and body are required; the kind picks what
/// sort of notice it is, and the route picker limits it to one route or
/// leaves it for all routes. Nothing is posted until the form validates.
class PostAnnouncementSheet extends StatefulWidget {
  const PostAnnouncementSheet({super.key});

  @override
  State<PostAnnouncementSheet> createState() => _PostAnnouncementSheetState();
}

class _PostAnnouncementSheetState extends State<PostAnnouncementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  AnnouncementKind _kind = AnnouncementKind.general;
  String? _selectedRouteId;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (!_formKey.currentState!.validate()) return;
    final routes = context.read<RouteRepository>().routes;
    final routeName = _selectedRouteId == null
        ? null
        : routes.firstWhere((route) => route.id == _selectedRouteId).name;
    final announcement =
        await context.read<AnnouncementRepository>().postAnnouncement(
              title: _titleController.text,
              body: _bodyController.text,
              kind: _kind,
              routeId: _selectedRouteId,
              routeName: routeName,
            );
    if (!mounted) return;
    Navigator.of(context).pop(announcement);
  }

  @override
  Widget build(BuildContext context) {
    final routes = context.watch<RouteRepository>().routes;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.postAnnouncementTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: l10n.titleField,
                  hintText: l10n.titleHint,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.titleRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyController,
                decoration: InputDecoration(
                  labelText: l10n.messageField,
                  hintText: l10n.messageHint,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.messageRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AnnouncementKind>(
                initialValue: _kind,
                decoration: InputDecoration(
                  labelText: l10n.typeField,
                  border: const OutlineInputBorder(),
                ),
                items: AnnouncementKind.values
                    .map(
                      (kind) => DropdownMenuItem(
                        value: kind,
                        child: Text(kind.label),
                      ),
                    )
                    .toList(),
                onChanged: (kind) {
                  if (kind != null) setState(() => _kind = kind);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _selectedRouteId,
                decoration: InputDecoration(
                  labelText: l10n.route,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.allRoutes),
                  ),
                  for (final route in routes)
                    DropdownMenuItem<String?>(
                      value: route.id,
                      child: Text(route.name),
                    ),
                ],
                onChanged: (routeId) {
                  setState(() => _selectedRouteId = routeId);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _post,
                      child: Text(l10n.post),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
