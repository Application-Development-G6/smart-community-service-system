import 'package:flutter/material.dart';

import '../widgets/community_navigation.dart';

import '../services/api_config.dart';
import '../services/announcements_api.dart';
import '../services/complaints_api.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.user,
    this.embedded = false,
    this.onRefreshChanged,
    this.onDestinationSelected,
  });

  final Map<String, dynamic> user;
  final bool embedded;
  final void Function(Object owner, Future<void> Function()? refresh)?
  onRefreshChanged;
  final ValueChanged<CommunityDestination>? onDestinationSelected;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _allStatuses = 'All statuses';
  static const _allCategories = 'All categories';
  static const _statuses = ['Pending', 'Ongoing', 'Resolved'];

  List<Map<String, dynamic>> _complaints = [];
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoading = true;
  bool _isLoadingAnnouncements = true;
  String? _loadError;
  String? _announcementError;
  String _selectedStatus = _allStatuses;
  String _selectedCategory = _allCategories;
  final Object _refreshOwner = Object();
  late final Future<void> Function() _refreshDashboardHandler =
      _refreshDashboard;

  bool get _isAdmin => widget.user['role'] == 'admin';

  @override
  void initState() {
    super.initState();
    widget.onRefreshChanged?.call(_refreshOwner, _refreshDashboardHandler);
    if (_isAdmin) {
      _refreshComplaints();
      _refreshAnnouncements();
    }
  }

  @override
  void didUpdateWidget(covariant AdminDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onRefreshChanged != widget.onRefreshChanged) {
      oldWidget.onRefreshChanged?.call(_refreshOwner, null);
      widget.onRefreshChanged?.call(_refreshOwner, _refreshDashboardHandler);
    }
  }

  @override
  void dispose() {
    widget.onRefreshChanged?.call(_refreshOwner, null);
    super.dispose();
  }

  Future<void> _refreshAnnouncements() async {
    if (!_isAdmin) return;
    setState(() {
      _isLoadingAnnouncements = true;
      _announcementError = null;
    });
    try {
      final announcements = await AnnouncementsApi.getAnnouncements();
      if (mounted) setState(() => _announcements = announcements);
    } catch (error) {
      if (mounted) setState(() => _announcementError = error.toString());
    } finally {
      if (mounted) setState(() => _isLoadingAnnouncements = false);
    }
  }

  Future<void> _refreshComplaints() async {
    if (!_isAdmin) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final complaints = await ComplaintsApi.getAdminComplaints();
      if (!mounted) return;
      final categories = complaints
          .map((complaint) => _complaintText(complaint, 'category'))
          .where((category) => category.isNotEmpty)
          .toSet();
      setState(() {
        _complaints = complaints;
        if (!categories.contains(_selectedCategory)) {
          _selectedCategory = _allCategories;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshDashboard() async {
    await _refreshComplaints();
    await _refreshAnnouncements();
  }

  List<String> get _categories => [
    _allCategories,
    ..._complaints
        .map((complaint) => _complaintText(complaint, 'category'))
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList()
      ..sort(),
  ];

  List<Map<String, dynamic>> get _filteredComplaints =>
      _complaints.where((complaint) {
        final matchesStatus =
            _selectedStatus == _allStatuses ||
            _complaintText(complaint, 'status') == _selectedStatus;
        final matchesCategory =
            _selectedCategory == _allCategories ||
            _complaintText(complaint, 'category') == _selectedCategory;
        return matchesStatus && matchesCategory;
      }).toList();

  Future<void> _openComplaint(Map<String, dynamic> complaint) async {
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (context) => AdminComplaintDetailsScreen(complaint: complaint),
      ),
    );
    if (result is CommunityDestination) {
      if (result != CommunityDestination.admin) {
        if (!mounted) return;
        final onDestinationSelected = widget.onDestinationSelected;
        if (onDestinationSelected != null) {
          onDestinationSelected(result);
        } else {
          Navigator.pop(context, result);
        }
      }
      return;
    }
    if (result == true) {
      await _refreshComplaints();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Complaint update saved.')));
    }
  }

  Future<void> _openAnnouncementEditor({
    Map<String, dynamic>? announcement,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return _AnnouncementEditorDialog(
          announcement: announcement,
          onSave:
              ({required title, required content, required isEmergency}) async {
                if (announcement == null) {
                  await AnnouncementsApi.createAnnouncement(
                    title: title,
                    content: content,
                    isEmergency: isEmergency,
                  );
                } else {
                  final rawId = announcement['id'];
                  final id = rawId is num
                      ? rawId.toInt()
                      : int.tryParse('$rawId');
                  if (id == null || id <= 0) {
                    throw const AnnouncementsApiException(
                      'This announcement has an invalid ID.',
                    );
                  }
                  await AnnouncementsApi.updateAnnouncement(
                    id: id,
                    title: title,
                    content: content,
                    isEmergency: isEmergency,
                  );
                }
              },
        );
      },
    );
    if (saved == true) {
      await _refreshAnnouncements();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            announcement == null
                ? 'Announcement published.'
                : 'Announcement updated.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteAnnouncement(Map<String, dynamic> announcement) async {
    final rawId = announcement['id'];
    final id = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
    if (id == null || id <= 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: const Text(
          'This announcement will be removed from the resident noticeboard.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await AnnouncementsApi.deleteAnnouncement(id);
      await _refreshAnnouncements();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Announcement deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString()), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      const body = Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Access denied. Admin privileges are required to view this page.',
            textAlign: TextAlign.center,
          ),
        ),
      );
      if (widget.embedded) return body;
      return Scaffold(
        appBar: CommunityAppBar(
          title: const Text('Admin Dashboard'),
          selectedDestination: null,
          onDestinationSelected: (destination) {
            if (destination != CommunityDestination.admin) {
              Navigator.pop(context, destination);
            }
          },
        ),
        body: body,
      );
    }

    final pendingCount = _complaints
        .where((complaint) => _complaintText(complaint, 'status') == 'Pending')
        .length;
    final ongoingCount = _complaints
        .where((complaint) => _complaintText(complaint, 'status') == 'Ongoing')
        .length;
    final resolvedCount = _complaints
        .where((complaint) => _complaintText(complaint, 'status') == 'Resolved')
        .length;

    final appBar = CommunityAppBar(
      title: const Text('Admin Dashboard'),
      selectedDestination: CommunityDestination.admin,
      isAdmin: true,
      onDestinationSelected: (destination) {
        if (destination != CommunityDestination.admin) {
          Navigator.pop(context, destination);
        }
      },
      actions: [
        IconButton(
          tooltip: 'Refresh dashboard',
          onPressed: _isLoading && _isLoadingAnnouncements
              ? null
              : _refreshDashboard,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
    final body = RefreshIndicator(
      onRefresh: _refreshDashboard,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'COMPLAINT MANAGEMENT',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF00D878),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Resident reports',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFFE6F3EA),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Review submitted concerns, update their status, and leave an admin note.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: const Color(0xFFA7B8AC)),
              ),
              const SizedBox(height: 18),
              _DashboardSummary(
                total: _complaints.length,
                pending: pendingCount,
                ongoing: ongoingCount,
                resolved: resolvedCount,
              ),
              const SizedBox(height: 16),
              _buildAnnouncementsSection(context),
              const SizedBox(height: 16),
              _buildFilters(context),
              const SizedBox(height: 12),
              if (_isLoading && _complaints.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_loadError != null)
                _DashboardError(
                  message: _loadError!,
                  onRetry: _refreshComplaints,
                )
              else if (_filteredComplaints.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No complaints match these filters.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final complaint in _filteredComplaints)
                  _AdminComplaintCard(
                    complaint: complaint,
                    onTap: () => _openComplaint(complaint),
                  ),
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return body;
    return Scaffold(appBar: appBar, body: body);
  }

  Widget _buildAnnouncementsSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ANNOUNCEMENTS',
                        style: TextStyle(
                          color: Color(0xFF00D878),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Community updates & emergency alerts',
                        style: TextStyle(
                          color: Color(0xFFE6F3EA),
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openAnnouncementEditor(),
                  icon: const Icon(Icons.add),
                  label: const Text('New post'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00B861),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_isLoadingAnnouncements)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_announcementError != null)
              _DashboardError(
                message: _announcementError!,
                onRetry: _refreshAnnouncements,
              )
            else if (_announcements.isEmpty)
              const Text('No announcements posted yet.')
            else
              for (final announcement in _announcements)
                _AdminAnnouncementCard(
                  announcement: announcement,
                  onEdit: () =>
                      _openAnnouncementEditor(announcement: announcement),
                  onDelete: () => _deleteAnnouncement(announcement),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final statusFilter = DropdownButtonFormField<String>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(labelText: 'Filter by status'),
              items: [_allStatuses, ..._statuses].map((status) {
                return DropdownMenuItem(value: status, child: Text(status));
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedStatus = value);
              },
            );
            final categoryFilter = DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter by category',
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedCategory = value);
              },
            );

            if (constraints.maxWidth < 620) {
              return Column(
                children: [
                  statusFilter,
                  const SizedBox(height: 12),
                  categoryFilter,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: statusFilter),
                const SizedBox(width: 14),
                Expanded(child: categoryFilter),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AdminAnnouncementCard extends StatelessWidget {
  const _AdminAnnouncementCard({
    required this.announcement,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> announcement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final emergency =
        announcement['is_emergency'] == true ||
        announcement['is_emergency'] == 1 ||
        announcement['is_emergency'].toString() == '1';
    final title = _complaintText(announcement, 'title', 'Announcement');
    final content = _complaintText(
      announcement,
      'content',
      'No details provided.',
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: emergency
              ? const Color(0xFF35191A)
              : const Color(0xFF102218),
          foregroundColor: emergency
              ? const Color(0xFFC74343)
              : const Color(0xFF00D878),
          child: Icon(
            emergency ? Icons.emergency_share_rounded : Icons.campaign_outlined,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (emergency)
              const Chip(
                label: Text(
                  'Emergency',
                  style: TextStyle(
                    color: Color(0xFFC74343),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                backgroundColor: Color(0xFF35191A),
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(content, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        trailing: Wrap(
          children: [
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementEditorDialog extends StatefulWidget {
  const _AnnouncementEditorDialog({required this.onSave, this.announcement});

  final Map<String, dynamic>? announcement;
  final Future<void> Function({
    required String title,
    required String content,
    required bool isEmergency,
  })
  onSave;

  @override
  State<_AnnouncementEditorDialog> createState() =>
      _AnnouncementEditorDialogState();
}

class _AnnouncementEditorDialogState extends State<_AnnouncementEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late bool _isEmergency;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final announcement = widget.announcement;
    _titleController = TextEditingController(
      text: announcement == null ? '' : _complaintText(announcement, 'title'),
    );
    _contentController = TextEditingController(
      text: announcement == null ? '' : _complaintText(announcement, 'content'),
    );
    _isEmergency =
        announcement != null &&
        (announcement['is_emergency'] == true ||
            announcement['is_emergency'] == 1 ||
            announcement['is_emergency'].toString() == '1');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) {
      setState(() => _error = 'Title and content are required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        title: title,
        content: content,
        isEmergency: _isEmergency,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.announcement != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit announcement' : 'New announcement'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                maxLength: 150,
                enabled: !_isSaving,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contentController,
                maxLines: 5,
                maxLength: 5000,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isEmergency,
                onChanged: _isSaving
                    ? null
                    : (value) => setState(() => _isEmergency = value),
                title: const Text(
                  'Emergency Alert',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Highlight this post as urgent for residents.',
                ),
                activeThumbColor: const Color(0xFFC74343),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.publish_outlined),
          label: Text(
            _isSaving ? 'Saving...' : (isEdit ? 'Update' : 'Publish'),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF00B861),
          ),
        ),
      ],
    );
  }
}

class AdminComplaintDetailsScreen extends StatefulWidget {
  const AdminComplaintDetailsScreen({super.key, required this.complaint});

  final Map<String, dynamic> complaint;

  @override
  State<AdminComplaintDetailsScreen> createState() =>
      _AdminComplaintDetailsScreenState();
}

class _AdminComplaintDetailsScreenState
    extends State<AdminComplaintDetailsScreen> {
  static const _suggestedCategories = [
    'General/Uncategorized',
    'Roads and sidewalks',
    'Waste management',
    'Water and drainage',
    'Street lighting',
    'Public safety',
    'Other',
  ];
  static const _suggestedPriorities = ['Low', 'Medium', 'High', 'Critical'];

  late String _selectedStatus;
  late String _suggestedCategory;
  late String _suggestedPriority;
  late final TextEditingController _remarkController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = _complaintText(widget.complaint, 'status', 'Pending');
    final category = _complaintText(
      widget.complaint,
      'suggested_category',
      'General/Uncategorized',
    );
    _suggestedCategory = _suggestedCategories.contains(category)
        ? category
        : 'General/Uncategorized';
    final priority = _complaintText(
      widget.complaint,
      'suggested_priority',
      'Low',
    );
    _suggestedPriority = _suggestedPriorities.contains(priority)
        ? priority
        : 'Low';
    _remarkController = TextEditingController(
      text: _complaintText(widget.complaint, 'admin_remark'),
    );
  }

  @override
  void dispose() {
    _remarkController.dispose();
    super.dispose();
  }

  Future<void> _saveUpdate() async {
    final rawId = widget.complaint['id'];
    final complaintId = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
    if (complaintId == null || complaintId <= 0) {
      _showMessage('This complaint has an invalid ID and cannot be updated.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ComplaintsApi.updateStatus(
        complaintId: complaintId,
        status: _selectedStatus,
        remark: _remarkController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      _showMessage('Unable to update this complaint: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveSuggestions() async {
    final rawId = widget.complaint['id'];
    final complaintId = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
    if (complaintId == null || complaintId <= 0) {
      _showMessage('This complaint has an invalid ID and cannot be updated.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ComplaintsApi.updateSuggestions(
        complaintId: complaintId,
        category: _suggestedCategory,
        priority: _suggestedPriority,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      _showMessage('Unable to update AI suggestions: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
    final complaint = widget.complaint;
    final photoUrl = _complaintText(complaint, 'photo_url');
    final remark = _complaintText(complaint, 'admin_remark');

    return Scaffold(
      appBar: CommunityAppBar(
        title: const Text('Complaint details'),
        selectedDestination: CommunityDestination.admin,
        isAdmin: true,
        onDestinationSelected: (destination) {
          Navigator.pop(
            context,
            destination == CommunityDestination.admin ? null : destination,
          );
        },
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _complaintText(complaint, 'title', 'Complaint'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: const Color(0xFFE6F3EA),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DetailLine(
                        label: 'Reference',
                        value: '#${_complaintText(complaint, 'id', '—')}',
                      ),
                      _DetailLine(
                        label: 'Category',
                        value: _complaintText(complaint, 'category', '—'),
                      ),
                      _DetailLine(
                        label: 'AI suggested category',
                        value: _complaintText(
                          complaint,
                          'suggested_category',
                          'General/Uncategorized',
                        ),
                      ),
                      _DetailLine(
                        label: 'AI suggested priority',
                        value: _complaintText(
                          complaint,
                          'suggested_priority',
                          'Low',
                        ),
                      ),
                      _DetailLine(
                        label: 'Location / Purok',
                        value: _complaintText(complaint, 'location', '—'),
                      ),
                      _DetailLine(
                        label: 'Reported',
                        value: _complaintText(complaint, 'created_at', '—'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Description',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _complaintText(
                          complaint,
                          'description',
                          'No description provided.',
                        ),
                      ),
                      if (photoUrl.startsWith('/uploads/')) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Photo evidence',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            ApiConfig.upload(photoUrl).toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'The complaint image could not be loaded.',
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (remark.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Previous admin remark',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 5),
                        Text(remark),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Manage report',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: const Color(0xFFE6F3EA),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedStatus,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: _DashboardSummary.statuses.map((status) {
                          return DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedStatus = value);
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _suggestedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Override suggested category',
                        ),
                        items: _suggestedCategories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _suggestedCategory = value);
                                }
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _suggestedPriority,
                        decoration: const InputDecoration(
                          labelText: 'Override suggested priority',
                        ),
                        items: _suggestedPriorities.map((priority) {
                          return DropdownMenuItem(
                            value: priority,
                            child: Text(priority),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _suggestedPriority = value);
                                }
                              },
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _isSaving ? null : _saveSuggestions,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                          label: const Text('Save AI tag override'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _remarkController,
                        maxLength: 500,
                        maxLines: 3,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Admin remark (optional)',
                          hintText: 'Add a short update for the resident',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _saveUpdate,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(_isSaving ? 'Saving...' : 'Save update'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF00B861),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardSummary extends StatelessWidget {
  const _DashboardSummary({
    required this.total,
    required this.pending,
    required this.ongoing,
    required this.resolved,
  });

  static const statuses = ['Pending', 'Ongoing', 'Resolved'];

  final int total;
  final int pending;
  final int ongoing;
  final int resolved;

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('Total reports', total, const Color(0xFF24795A)),
      ('Pending', pending, const Color(0xFFB87916)),
      ('Ongoing', ongoing, const Color(0xFF3B73B9)),
      ('Resolved', resolved, const Color(0xFF32805A)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 700 ? 4 : 2;
        final gap = 10.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, count, color) in cards)
              SizedBox(
                width: width,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$count',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: const Color(0xFFA7B8AC)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AdminComplaintCard extends StatelessWidget {
  const _AdminComplaintCard({required this.complaint, required this.onTap});

  final Map<String, dynamic> complaint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = _complaintText(complaint, 'status', 'Pending');
    final priority = _complaintText(complaint, 'suggested_priority', 'Low');
    final suggestedCategory = _complaintText(
      complaint,
      'suggested_category',
      'General/Uncategorized',
    );
    final statusColor = switch (status) {
      'Resolved' => const Color(0xFF32805A),
      'Ongoing' => const Color(0xFF3B73B9),
      _ => const Color(0xFFB87916),
    };
    final priorityColor = switch (priority) {
      'Critical' || 'High' => const Color(0xFFB3261E),
      'Medium' => const Color(0xFFB87916),
      _ => const Color(0xFF32805A),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        title: Text(
          _complaintText(complaint, 'title', 'Complaint'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '#${_complaintText(complaint, 'id', '—')}  ·  '
                '${_complaintText(complaint, 'location', 'Location not provided')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _SuggestionChip(
                    label: suggestedCategory,
                    color: const Color(0xFF3B73B9),
                  ),
                  _SuggestionChip(label: priority, color: priorityColor),
                ],
              ),
            ],
          ),
        ),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              label: Text(status),
              labelStyle: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              backgroundColor: statusColor.withValues(alpha: 0.1),
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      labelStyle: TextStyle(
        color: color,
        fontWeight: FontWeight.w600,
        fontSize: 11,
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: const Color(0xFFA7B8AC)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFFE6F3EA),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

String _complaintText(
  Map<String, dynamic> complaint,
  String key, [
  String fallback = '',
]) {
  final value = complaint[key];
  return value == null || value.toString().trim().isEmpty
      ? fallback
      : value.toString().trim();
}
