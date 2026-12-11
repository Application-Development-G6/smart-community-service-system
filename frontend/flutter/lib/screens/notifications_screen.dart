import 'package:flutter/material.dart';

import '../services/notifications_api.dart';
import '../widgets/community_navigation.dart';

enum NotificationsNavigation { home, report, trackReports }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.embedded = false,
    this.onNotificationSelected,
  });

  final bool embedded;
  final Future<void> Function(int complaintId)? onNotificationSelected;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _error;
  int? _openingNotificationId;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final notifications = await NotificationsApi.getUnreadNotifications();
      if (mounted) setState(() => _notifications = notifications);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    final rawNotificationId = notification['id'];
    final notificationId = rawNotificationId is num
        ? rawNotificationId.toInt()
        : int.tryParse('$rawNotificationId');
    final rawComplaintId = notification['complaint_id'];
    final complaintId = rawComplaintId is num
        ? rawComplaintId.toInt()
        : int.tryParse('$rawComplaintId');
    if (notificationId == null ||
        notificationId <= 0 ||
        complaintId == null ||
        complaintId <= 0) {
      _showMessage('This notification does not have a valid report reference.');
      return;
    }

    setState(() => _openingNotificationId = notificationId);
    try {
      await NotificationsApi.markAsRead(notificationId);
      if (!mounted) return;
      final onNotificationSelected = widget.onNotificationSelected;
      if (onNotificationSelected != null) {
        await onNotificationSelected(complaintId);
      } else {
        Navigator.pop(context, complaintId);
      }
    } catch (error) {
      _showMessage('Unable to open this notification: $error');
    } finally {
      if (mounted) setState(() => _openingNotificationId = null);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appBar = CommunityAppBar(
      title: const Text('Notifications'),
      selectedDestination: null,
      onDestinationSelected: (destination) {
        switch (destination) {
          case CommunityDestination.home:
            Navigator.pop(context, NotificationsNavigation.home);
            break;
          case CommunityDestination.report:
            Navigator.pop(context, NotificationsNavigation.report);
            break;
          case CommunityDestination.trackReports:
            Navigator.pop(context, NotificationsNavigation.trackReports);
            break;
          case CommunityDestination.admin:
            break;
        }
      },
    );
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: _buildBody(context),
      ),
    );
    final body = widget.embedded
        ? Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Notifications',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: const Color(0xFFE6F3EA),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: content),
            ],
          )
        : content;
    if (widget.embedded) return body;
    return Scaffold(appBar: appBar, body: body);
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadNotifications,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (_notifications.isEmpty) {
      return const Center(child: Text('You are all caught up.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final notification = _notifications[index];
        final idValue = notification['id'];
        final id = idValue is num ? idValue.toInt() : int.tryParse('$idValue');
        final isOpening = id != null && id == _openingNotificationId;
        final message = notification['message'];
        final createdAt = notification['created_at'];
        return Card(
          child: ListTile(
            onTap: _openingNotificationId == null
                ? () => _openNotification(notification)
                : null,
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF102218),
              child: Icon(
                Icons.notifications_active_outlined,
                color: Color(0xFF00D878),
              ),
            ),
            title: Text(
              message is String ? message : 'Your report status was updated.',
            ),
            subtitle: createdAt == null ? null : Text(createdAt.toString()),
            trailing: isOpening
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right_rounded),
          ),
        );
      },
    );
  }
}
