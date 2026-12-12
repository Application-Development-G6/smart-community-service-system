import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/api_config.dart';
import '../services/announcements_api.dart';
import '../services/auth_api.dart';
import '../services/complaints_api.dart';
import '../services/notifications_api.dart';
import 'admin_dashboard_screen.dart';
import 'complaint_form_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import '../widgets/community_navigation.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});

  final Map<String, dynamic> user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _complaints = [];
  List<Map<String, dynamic>> _announcements = [];
  final Map<int, GlobalKey> _complaintKeys = {};
  bool _isLoading = true;
  bool _isLoadingAnnouncements = true;
  bool _isRefreshingNotifications = false;
  bool _showNotifications = false;
  Object? _adminRefreshOwner;
  Future<void> Function()? _refreshAdminDashboard;
  int _unreadNotificationCount = 0;
  String? _loadError;
  String? _announcementError;
  int _selectedIndex = 0;
  Timer? _trackRefreshTimer;
  final ScrollController _scrollController = ScrollController();
  final ScrollController _trackScrollController = ScrollController();
  final Map<int, GlobalKey> _trackComplaintKeys = {};
  final _tipsSectionKey = GlobalKey();

  bool get _isAdmin => widget.user['role'] == 'admin';

  @override
  void initState() {
    super.initState();
    _refreshComplaints();
    _refreshAnnouncements();
    if (!_isAdmin) unawaited(_refreshUnreadNotifications());
    _trackRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!_isAdmin) unawaited(_refreshUnreadNotifications());
      if (_selectedIndex == 2 && !_isLoading && !_showNotifications) {
        unawaited(_refreshComplaints());
      }
    });
  }

  @override
  void dispose() {
    _trackRefreshTimer?.cancel();
    _scrollController.dispose();
    _trackScrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshComplaints() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final complaints = await ComplaintsApi.getComplaints();
      if (!mounted) return;
      final complaintIds = complaints
          .map(_complaintId)
          .whereType<int>()
          .toSet();
      _complaintKeys.removeWhere((id, _) => !complaintIds.contains(id));
      _trackComplaintKeys.removeWhere((id, _) => !complaintIds.contains(id));
      setState(() => _complaints = complaints);
    } catch (error) {
      if (mounted) setState(() => _loadError = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshUnreadNotifications() async {
    if (_isAdmin || _isRefreshingNotifications) return;
    _isRefreshingNotifications = true;
    try {
      final notifications = await NotificationsApi.getUnreadNotifications();
      if (mounted) {
        setState(() => _unreadNotificationCount = notifications.length);
      }
    } catch (error) {
      debugPrint('Unable to refresh unread notifications: $error');
    } finally {
      _isRefreshingNotifications = false;
    }
  }

  Future<void> _toggleNotifications() async {
    final closingNotifications = _showNotifications;
    setState(() => _showNotifications = !_showNotifications);
    if (closingNotifications) await _refreshUnreadNotifications();
  }

  Future<void> _openLinkedReport(int complaintId) async {
    if (!mounted) return;
    setState(() {
      _showNotifications = false;
      _selectedIndex = CommunityDestination.trackReports.index;
    });
    await _refreshComplaints();
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final complaintKey = _trackComplaintKeys[complaintId];
    if (complaintKey != null && complaintKey.currentContext != null) {
      await _scrollTo(complaintKey);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The linked report could not be found.')),
      );
    }
    await _refreshUnreadNotifications();
  }

  GlobalKey _complaintKeyFor(int complaintId) {
    return _complaintKeys.putIfAbsent(complaintId, () => GlobalKey());
  }

  GlobalKey _trackComplaintKeyFor(int complaintId) {
    return _trackComplaintKeys.putIfAbsent(complaintId, () => GlobalKey());
  }

  Future<void> _refreshAnnouncements() async {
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

  void _openComplaintForm() {
    if (_selectedIndex == CommunityDestination.report.index &&
        !_showNotifications) {
      return;
    }
    setState(() {
      _showNotifications = false;
      _selectedIndex = CommunityDestination.report.index;
    });
  }

  Future<void> _handleComplaintSubmitted() async {
    if (!mounted) return;
    setState(() {
      _showNotifications = false;
      _selectedIndex = CommunityDestination.home.index;
    });
    await _refreshComplaints();
  }

  void _registerAdminDashboardRefresh(
    Object owner,
    Future<void> Function()? refresh,
  ) {
    if (refresh == null) {
      if (_adminRefreshOwner != owner) return;
      _adminRefreshOwner = null;
      _refreshAdminDashboard = null;
      return;
    }

    _adminRefreshOwner = owner;
    _refreshAdminDashboard = refresh;
  }

  Future<void> _refreshVisiblePage() async {
    if (_selectedIndex == CommunityDestination.admin.index) {
      final refreshDashboard = _refreshAdminDashboard;
      if (refreshDashboard != null) await refreshDashboard();
      return;
    }
    await _refreshComplaints();
  }

  void _openAdminDashboard() {
    if (!_isAdmin) return;
    if (_selectedIndex == CommunityDestination.admin.index) return;
    setState(() {
      _showNotifications = false;
      _selectedIndex = CommunityDestination.admin.index;
    });
  }

  Future<void> _selectNavigation(int index) async {
    if (index == 3) {
      _openAdminDashboard();
      return;
    }

    if (index == 1) {
      _openComplaintForm();
      return;
    }

    setState(() {
      _showNotifications = false;
      _selectedIndex = index;
    });
    if (index == 2) {
      await _refreshComplaints();
      return;
    } else {
      await WidgetsBinding.instance.endOfFrame;
      if (!_scrollController.hasClients) return;
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final sectionContext = key.currentContext;
    if (sectionContext == null) return;
    await Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _updateStatus(int complaintId, String status) async {
    try {
      await ComplaintsApi.updateStatus(
        complaintId: complaintId,
        status: status,
      );
      await _refreshComplaints();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await AuthApi.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to clear the saved session: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final compactNavigation =
        MediaQuery.sizeOf(context).width < (_isAdmin ? 1200 : 900);
    final fullName = widget.user['full_name'];
    final firstName = fullName is String && fullName.trim().isNotEmpty
        ? fullName.trim().split(' ').first
        : 'Resident';
    final pendingCount = _complaints
        .where((complaint) => complaint['status'] == 'Pending')
        .length;
    final ongoingCount = _complaints
        .where((complaint) => complaint['status'] == 'Ongoing')
        .length;
    final resolvedCount = _complaints
        .where((complaint) => complaint['status'] == 'Resolved')
        .length;
    return Scaffold(
      bottomNavigationBar: compactNavigation
          ? CommunityBottomNavigation(
              selectedDestination: CommunityDestination.values[_selectedIndex],
              isAdmin: _isAdmin,
              onDestinationSelected: (destination) =>
                  unawaited(_selectNavigation(destination.index)),
            )
          : null,
      appBar: CommunityAppBar(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.home_work_rounded, color: Colors.white),
            ),
            if (MediaQuery.sizeOf(context).width >= 420) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Smart Community',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        selectedDestination: CommunityDestination.values[_selectedIndex],
        isAdmin: _isAdmin,
        showCompactNavigation: false,
        onDestinationSelected: (destination) =>
            _selectNavigation(destination.index),
        actions: [
          if (!_isAdmin)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                color: _showNotifications
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'Notifications',
                onPressed: _toggleNotifications,
                icon: Badge(
                  isLabelVisible: _unreadNotificationCount > 0,
                  label: Text(
                    _unreadNotificationCount > 99
                        ? '99+'
                        : '$_unreadNotificationCount',
                  ),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ),
          IconButton(
            tooltip: _selectedIndex == CommunityDestination.admin.index
                ? 'Refresh dashboard'
                : 'Refresh reports',
            onPressed: _refreshVisiblePage,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Stack(
        children: [
          IgnorePointer(
            ignoring:
                _selectedIndex == CommunityDestination.report.index ||
                _selectedIndex == CommunityDestination.trackReports.index ||
                _selectedIndex == CommunityDestination.admin.index ||
                _showNotifications,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeInOut,
              opacity:
                  _selectedIndex == CommunityDestination.report.index ||
                      _selectedIndex ==
                          CommunityDestination.trackReports.index ||
                      _selectedIndex == CommunityDestination.admin.index ||
                      _showNotifications
                  ? 0
                  : 1,
              child: RefreshIndicator(
                key: const ValueKey('community-home'),
                onRefresh: _refreshComplaints,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final pagePadding = constraints.maxWidth > 700
                            ? 28.0
                            : 18.0;
                        return ListView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            pagePadding,
                            16,
                            pagePadding,
                            28,
                          ),
                          children: [
                            _HomeHero(
                              firstName: firstName,
                              onReport: _openComplaintForm,
                            ),
                            const SizedBox(height: 18),
                            _AnnouncementsSection(
                              announcements: _announcements,
                              isLoading: _isLoadingAnnouncements,
                              error: _announcementError,
                              onRetry: _refreshAnnouncements,
                            ),
                            const SizedBox(height: 18),
                            LayoutBuilder(
                              builder: (context, statConstraints) {
                                final columns = statConstraints.maxWidth >= 700
                                    ? 4
                                    : 2;
                                final gap = 10.0;
                                final cardWidth =
                                    (statConstraints.maxWidth -
                                        gap * (columns - 1)) /
                                    columns;
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: [
                                    _StatCard(
                                      width: cardWidth,
                                      count: _complaints.length,
                                      label: 'Total reports',
                                      icon: Icons.description_outlined,
                                      color: const Color(0xFF24795A),
                                    ),
                                    _StatCard(
                                      width: cardWidth,
                                      count: pendingCount,
                                      label: 'Pending',
                                      icon: Icons.schedule_rounded,
                                      color: const Color(0xFFB87916),
                                    ),
                                    _StatCard(
                                      width: cardWidth,
                                      count: ongoingCount,
                                      label: 'In progress',
                                      icon: Icons.handyman_outlined,
                                      color: const Color(0xFF3B73B9),
                                    ),
                                    _StatCard(
                                      width: cardWidth,
                                      count: resolvedCount,
                                      label: 'Resolved',
                                      icon: Icons.check_circle_outline,
                                      color: const Color(0xFF32805A),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 28),
                            const _SectionHeading(
                              eyebrow: 'WHAT YOU CAN DO',
                              title: 'Community services, made simpler',
                              subtitle: 'A few taps can help make your neighborhood better.',
                            ),
                            const SizedBox(height: 14),
                            LayoutBuilder(
                              builder: (context, actionConstraints) {
                                final columns =
                                    actionConstraints.maxWidth >= 760 ? 3 : 1;
                                final gap = 12.0;
                                final cardWidth =
                                    (actionConstraints.maxWidth -
                                        gap * (columns - 1)) /
                                    columns;
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: [
                                    _ActionCard(
                                      width: cardWidth,
                                      icon: Icons.edit_note_rounded,
                                      color: const Color(0xFF27845F),
                                      title: 'Report a problem',
                                      description: 'Tell us what needs attention in your area.',
                                      actionLabel: 'Create a report',
                                      onTap: _openComplaintForm,
                                    ),
                                    _ActionCard(
                                      width: cardWidth,
                                      icon: Icons.track_changes_rounded,
                                      color: const Color(0xFF3977B8),
                                      title: 'Track your reports',
                                      description: 'Check the latest status of reports you submitted.',
                                      actionLabel: 'View report status',
                                      onTap: () => unawaited(
                                        _selectNavigation(
                                          CommunityDestination
                                              .trackReports
                                              .index,
                                        ),
                                      ),
                                    ),
                                    _ActionCard(
                                      width: cardWidth,
                                      icon: Icons.lightbulb_outline_rounded,
                                      color: const Color(0xFFC17A18),
                                      title: 'Make a helpful report',
                                      description: 'Include a clear location and useful details.',
                                      actionLabel: 'Reporting tips',
                                      onTap: () => _scrollTo(_tipsSectionKey),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 28),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Expanded(
                                  child: _SectionHeading(
                                    eyebrow: 'COMMUNITY UPDATES',
                                    title: 'Recent reports',
                                    subtitle:
                                        'Reports submitted by the community.',
                                  ),
                                ),
                                if (_complaints.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      '${_complaints.length} total',
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFFA7B8AC),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_isLoading && _complaints.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_loadError != null && _complaints.isEmpty)
                              _LoadError(
                                message: _loadError!,
                                onRetry: _refreshComplaints,
                              )
                            else if (_complaints.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(22),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.forum_outlined,
                                        size: 34,
                                        color: Color(0xFF6D8B7B),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'No reports yet',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFFE6F3EA),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Be the first to let your community know about an issue.',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: const Color(0xFFA7B8AC),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              for (final complaint in _complaints)
                                _ComplaintCard(
                                  key: _complaintId(complaint) == null
                                      ? null
                                      : _complaintKeyFor(
                                          _complaintId(complaint)!,
                                        ),
                                  complaint: complaint,
                                  isAdmin: _isAdmin,
                                  onStatusChanged: _updateStatus,
                                ),
                            const SizedBox(height: 24),
                            _TipsCard(key: _tipsSectionKey),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              reverseDuration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final position = animation.drive(
                  Tween<Offset>(
                    begin: const Offset(0.025, 0),
                    end: Offset.zero,
                  ).chain(CurveTween(curve: Curves.easeOutCubic)),
                );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: position, child: child),
                );
              },
              child: _showNotifications
                  ? NotificationsScreen(
                      key: const ValueKey('notifications'),
                      embedded: true,
                      onNotificationSelected: _openLinkedReport,
                    )
                  : _selectedIndex == CommunityDestination.trackReports.index
                  ? _TrackReportsPage(
                      key: const ValueKey('track-reports'),
                      complaints: _complaints,
                      isLoading: _isLoading,
                      error: _loadError,
                      isAdmin: _isAdmin,
                      scrollController: _trackScrollController,
                      complaintKeyFor: _trackComplaintKeyFor,
                      onRefresh: _refreshComplaints,
                      onStatusChanged: _updateStatus,
                    )
                  : _selectedIndex == CommunityDestination.report.index
                  ? ComplaintFormScreen(
                      key: const ValueKey('complaint-form'),
                      embedded: true,
                      onSubmitted: _handleComplaintSubmitted,
                    )
                  : _selectedIndex == CommunityDestination.admin.index
                  ? AdminDashboardScreen(
                      key: const ValueKey('admin-dashboard'),
                      user: widget.user,
                      embedded: true,
                      onRefreshChanged: _registerAdminDashboardRefresh,
                      onDestinationSelected: (destination) =>
                          unawaited(_selectNavigation(destination.index)),
                    )
                  : const SizedBox.expand(key: ValueKey('empty-overlay')),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackReportsPage extends StatelessWidget {
  const _TrackReportsPage({
    super.key,
    required this.complaints,
    required this.isLoading,
    required this.error,
    required this.isAdmin,
    required this.scrollController,
    required this.complaintKeyFor,
    required this.onRefresh,
    required this.onStatusChanged,
  });

  final List<Map<String, dynamic>> complaints;
  final bool isLoading;
  final String? error;
  final bool isAdmin;
  final ScrollController scrollController;
  final GlobalKey Function(int complaintId) complaintKeyFor;
  final Future<void> Function() onRefresh;
  final Future<void> Function(int complaintId, String status) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
            children: [
              _SectionHeading(
                eyebrow: 'REPORT TRACKER',
                title: isAdmin
                    ? 'Track community reports'
                    : 'Track your reports',
                subtitle: isAdmin
                    ? 'Review the latest status of community submissions.'
                    : 'Follow updates on the reports you have submitted.',
              ),
              const SizedBox(height: 16),
              if (isLoading && complaints.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null && complaints.isEmpty)
                _LoadError(message: error!, onRetry: onRefresh)
              else if (complaints.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.track_changes_rounded,
                          size: 36,
                          color: Color(0xFF6D8B7B),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No reports to track yet',
                          style: TextStyle(
                            color: Color(0xFFE6F3EA),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your submitted reports and their status updates will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFA7B8AC),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          color: Color(0xFF00D878),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${complaints.length} ${complaints.length == 1 ? 'report' : 'reports'}',
                            style: const TextStyle(
                              color: Color(0xFFE6F3EA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh reports',
                          onPressed: onRefresh,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  _LoadError(message: error!, onRetry: onRefresh),
                  const SizedBox(height: 8),
                ],
                for (final complaint in complaints)
                  _ComplaintCard(
                    key: _complaintId(complaint) == null
                        ? null
                        : complaintKeyFor(_complaintId(complaint)!),
                    complaint: complaint,
                    isAdmin: isAdmin,
                    onStatusChanged: onStatusChanged,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementsSection extends StatelessWidget {
  const _AnnouncementsSection({
    required this.announcements,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final List<Map<String, dynamic>> announcements;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          eyebrow: 'COMMUNITY NOTICEBOARD',
          title: 'Announcements',
          subtitle: 'Latest updates and emergency alerts from officials.',
        ),
        const SizedBox(height: 12),
        if (isLoading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (error != null)
          _LoadError(message: error!, onRetry: onRetry)
        else if (announcements.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No announcements posted yet.'),
            ),
          )
        else
          for (final announcement in announcements)
            _AnnouncementCard(announcement: announcement),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement});

  final Map<String, dynamic> announcement;

  @override
  Widget build(BuildContext context) {
    final emergency =
        announcement['is_emergency'] == true ||
        announcement['is_emergency'] == 1 ||
        announcement['is_emergency'].toString() == '1';
    final title = _announcementText(announcement, 'title', 'Announcement');
    final content = _announcementText(
      announcement,
      'content',
      'No details provided.',
    );
    final date = _announcementText(announcement, 'created_at');
    final color = emergency ? const Color(0xFFC74343) : const Color(0xFF00D878);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 5)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFFE6F3EA),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (emergency)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF35191A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'EMERGENCY ALERT',
                        style: TextStyle(
                          color: Color(0xFFC74343),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                content,
                style: GoogleFonts.poppins(
                  color: const Color(0xFFB6C8BA),
                  fontSize: 13,
                ),
              ),
              if (date.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(
                  date,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF8EA396),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _announcementText(
  Map<String, dynamic> announcement,
  String key, [
  String fallback = '',
]) {
  final value = announcement[key];
  return value == null || value.toString().trim().isEmpty
      ? fallback
      : value.toString().trim();
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.firstName, required this.onReport});

  final String firstName;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12583F), Color(0xFF23845F)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'A BETTER WAY TO SERVE OUR COMMUNITY',
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.holiday_village_rounded,
                  size: 32,
                  color: Color(0xFFFFD978),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your community.\nYour shared responsibility.',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Welcome, $firstName. Report local concerns and follow their progress in one place.',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onReport,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Report a problem'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF007A43),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: GoogleFonts.poppins(
            color: const Color(0xFF23845F),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          title,
          style: GoogleFonts.poppins(
            color: const Color(0xFFE6F3EA),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          subtitle,
          style: GoogleFonts.poppins(
            color: const Color(0xFFA7B8AC),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.width,
    required this.count,
    required this.label,
    required this.icon,
    required this.color,
  });

  final double width;
  final int count;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        color: const Color(0xFFE6F3EA),
                        fontSize: 18,
                        height: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: const Color(0xFFA7B8AC),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.width,
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(height: 13),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFFE6F3EA),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFFA7B8AC),
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$actionLabel  →',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF00D878),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF29341D),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.tips_and_updates_outlined,
                color: Color(0xFFB87916),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Help us understand the issue',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFE6F3EA),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add a specific location and clear details when you report a concern. A photo is optional.',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      height: 1.5,
                      color: const Color(0xFFA7B8AC),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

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

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({
    super.key,
    required this.complaint,
    required this.isAdmin,
    required this.onStatusChanged,
  });

  final Map<String, dynamic> complaint;
  final bool isAdmin;
  final Future<void> Function(int complaintId, String status) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final title = complaint['title'] is String
        ? complaint['title'] as String
        : 'Complaint';
    final category = complaint['category'] is String
        ? complaint['category'] as String
        : 'Uncategorized';
    final location = complaint['location'] is String
        ? complaint['location'] as String
        : 'Location not provided';
    final description = complaint['description'] is String
        ? complaint['description'] as String
        : '';
    final adminRemark = complaint['admin_remark'] is String
        ? (complaint['admin_remark'] as String).trim()
        : '';
    final status = complaint['status'] is String
        ? complaint['status'] as String
        : 'Pending';
    final idValue = complaint['id'];
    final id = idValue is num ? idValue.toInt() : int.tryParse('$idValue');
    final photoUrl = complaint['photo_url'];
    final createdAt = complaint['created_at'];
    final createdText = createdAt is String
        ? createdAt
        : createdAt?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 6),
            Text('$category  ·  $location'),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description),
            ],
            if (adminRemark.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Admin update: $adminRemark',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF00D878),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (createdText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Reported: $createdText',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (photoUrl is String && photoUrl.startsWith('/uploads/')) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  ApiConfig.upload(photoUrl).toString(),
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Text('The complaint image could not be loaded.'),
                ),
              ),
            ],
            if (isAdmin && id != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: PopupMenuButton<String>(
                  tooltip: 'Update status',
                  onSelected: (value) => onStatusChanged(id, value),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'Pending', child: Text('Pending')),
                    PopupMenuItem(value: 'Ongoing', child: Text('Ongoing')),
                    PopupMenuItem(value: 'Resolved', child: Text('Resolved')),
                  ],
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Update status'),
                      Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

int? _complaintId(Map<String, dynamic> complaint) {
  final value = complaint['id'];
  return value is num ? value.toInt() : int.tryParse('$value');
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Resolved' => Colors.green,
      'Ongoing' => Colors.blue,
      _ => Colors.orange,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          status,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
