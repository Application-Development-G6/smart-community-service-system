import 'package:flutter/material.dart';

enum CommunityDestination { home, report, trackReports, admin }

class CommunityAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommunityAppBar({
    super.key,
    required this.title,
    required this.selectedDestination,
    required this.onDestinationSelected,
    this.isAdmin = false,
    this.actions = const [],
  });

  final Widget title;
  final CommunityDestination? selectedDestination;
  final ValueChanged<CommunityDestination> onDestinationSelected;
  final bool isAdmin;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final breakpoint = isAdmin ? 1200.0 : 900.0;
    final showWideNavigation = MediaQuery.sizeOf(context).width >= breakpoint;

    return AppBar(
      title: title,
      backgroundColor: const Color(0xFF07100B),
      foregroundColor: Colors.white,
      actions: [
        if (showWideNavigation) ...[
          _CommunityNavButton(
            destination: CommunityDestination.home,
            label: 'Home',
            selectedDestination: selectedDestination,
            onSelected: onDestinationSelected,
          ),
          _CommunityNavButton(
            destination: CommunityDestination.report,
            label: 'Report a Problem',
            selectedDestination: selectedDestination,
            onSelected: onDestinationSelected,
          ),
          _CommunityNavButton(
            destination: CommunityDestination.trackReports,
            label: 'Track Reports',
            selectedDestination: selectedDestination,
            onSelected: onDestinationSelected,
          ),
          if (isAdmin)
            _CommunityNavButton(
              destination: CommunityDestination.admin,
              label: 'Admin Dashboard',
              selectedDestination: selectedDestination,
              onSelected: onDestinationSelected,
            ),
        ] else
          PopupMenuButton<CommunityDestination>(
            tooltip: 'Navigation',
            icon: const Icon(Icons.menu_rounded),
            onSelected: onDestinationSelected,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: CommunityDestination.home,
                child: Text('Home'),
              ),
              const PopupMenuItem(
                value: CommunityDestination.report,
                child: Text('Report a Problem'),
              ),
              const PopupMenuItem(
                value: CommunityDestination.trackReports,
                child: Text('Track Reports'),
              ),
              if (isAdmin)
                const PopupMenuItem(
                  value: CommunityDestination.admin,
                  child: Text('Admin Dashboard'),
                ),
            ],
          ),
        ...actions,
        const SizedBox(width: 8),
      ],
    );
  }
}

class _CommunityNavButton extends StatelessWidget {
  const _CommunityNavButton({
    required this.destination,
    required this.label,
    required this.selectedDestination,
    required this.onSelected,
  });

  final CommunityDestination destination;
  final String label;
  final CommunityDestination? selectedDestination;
  final ValueChanged<CommunityDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = selectedDestination == destination;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.17)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextButton(
        onPressed: () => onSelected(destination),
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
  }
}
