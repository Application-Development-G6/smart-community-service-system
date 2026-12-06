import 'package:flutter/material.dart';

import '../services/notifications_api.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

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
      Navigator.pop(context, complaintId);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _buildBody(context),
        ),
      ),
    );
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
              backgroundColor: Color(0xFFE5F2E9),
              child: Icon(
                Icons.notifications_active_outlined,
                color: Color(0xFF176B4D),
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
