import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/notifications_provider.dart';
import '../../core/models/user_model.dart';
import '../../core/services/text_safe.dart';
import '../../core/models/notification_model.dart';

class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  bool _sidebarCollapsed = false;
  Timer? _notificationPoll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Nothing refreshed these before: the counts were fetched once when the
    // provider built and then sat there, so a payslip or an improvement plan
    // landing while the app was open went unseen until a restart. Slower than
    // the web's 30s — this is somebody's phone battery and data bundle.
    _notificationPoll = Timer.periodic(const Duration(seconds: 60), (_) {
      ref.read(notificationsProvider.notifier).refreshSilently();
    });
  }

  @override
  void dispose() {
    _notificationPoll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is the moment somebody looks at the badges, and
    // the timer does not run while it is in the background.
    if (state == AppLifecycleState.resumed) {
      ref.read(notificationsProvider.notifier).refreshSilently();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = notificationsAsync.valueOrNull?.unreadCount ?? 0;

    if (user == null) return const SizedBox.shrink();

    final navItems = _buildNavItems(user);
    final isMobile = MediaQuery.of(context).size.width < 768;

    if (isMobile) {
      return _MobileShell(
        navItems: navItems,
        user: user,
        unreadCount: unreadCount,
        child: widget.child,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            width: _sidebarCollapsed ? 68 : 240,
            child: _Sidebar(
              collapsed: _sidebarCollapsed,
              navItems: navItems,
              user: user,
              onToggle: () => setState(() => _sidebarCollapsed = !_sidebarCollapsed),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(user: user, unreadCount: unreadCount, onNotificationsTap: () => _showNotifications(context)),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<dynamic> _buildNavItems(UserModel user) {
    final items = <dynamic>[];
    items.add(_NavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'));
    items.add(_NavItem(icon: Icons.forum_rounded, label: 'Messages', path: '/chat'));

    if (user.isClient) {
      items.add(_NavItem(icon: Icons.task_alt_rounded, label: 'Leave Approvals', path: '/client/leaves'));
      items.add(_NavItem(icon: Icons.people_alt_rounded, label: 'Recruitment', path: '/client/recruitment'));
      return items;
    }

    items.add(_NavSectionHeader('MY WORK'));
    items.add(_NavItem(icon: Icons.fingerprint_rounded, label: 'Attendance', path: '/attendance'));
    // Office presence register. Offered to office-based staff — client-site
    // employees clock in through Attendance above, which is the payroll one.
    if (user.mayOpen(
      roles: const ['account-manager', 'super-admin', 'hr-admin', 'manager', 'payroll-officer'],
      perms: const ['attendance.view', 'attendance.manage'],
    )) {
      items.add(_NavItem(
        icon: Icons.business_rounded, label: 'Office Attendance', path: '/office-attendance'));
    }
    // A driver logs where the vehicle has been. Gated on the permission
    // rather than the role name, like everything else.
    if (user.can('drivers.log')) {
      items.add(_NavItem(icon: Icons.route_rounded, label: 'My Journey', path: '/driver'));
    }
    items.add(_NavItem(icon: Icons.beach_access_rounded, label: 'My Leave', path: '/leaves', area: 'leave'));
    items.add(_NavItem(icon: Icons.receipt_long_rounded, label: 'My Payslips', path: '/my-payslips', area: 'payslips'));
    items.add(_NavItem(icon: Icons.folder_rounded, label: 'My Documents', path: '/my-documents', area: 'documents'));
    items.add(_NavItem(icon: Icons.school_rounded, label: 'Training', path: '/training', area: 'training'));
    items.add(_NavItem(icon: Icons.assignment_turned_in_rounded, label: 'My Appraisal', path: '/appraisals', area: 'appraisals'));
    items.add(_NavItem(icon: Icons.checklist_rtl_rounded, label: 'My Onboarding', path: '/onboarding'));
    items.add(_NavItem(icon: Icons.flag_rounded, label: 'My Goals', path: '/goals', area: 'goals'));
    items.add(_NavItem(icon: Icons.trending_up_rounded, label: 'Improvement Plans', path: '/pips', area: 'pips'));
    items.add(_NavItem(icon: Icons.calendar_month_rounded, label: 'Meetings', path: '/meetings', area: 'calendar'));
    items.add(_NavItem(icon: Icons.lightbulb_rounded, label: 'Company Insights', path: '/blog'));

    // The role grants the menu; a dated posting grants the site. Somebody
    // holding the role with no current posting still sees these and is
    // told so on the screen - an empty list would read as "nobody is at
    // work today", which is a different and much more alarming thing.
    if (user.isFieldSupervisor) {
      items.add(_NavSectionHeader('MY SITE'));
      items.add(_NavItem(icon: Icons.insights_rounded, label: 'Site Today', path: '/supervisor'));
      items.add(_NavItem(icon: Icons.groups_rounded, label: 'My Workforce', path: '/supervisor/workforce'));
      items.add(_NavItem(icon: Icons.fact_check_rounded, label: 'My Change Requests', path: '/supervisor/requests'));
      // Site Payroll. The web has had this screen since the module was
      // built; the app had nothing, so a supervisor asked at the gate what
      // somebody was paid had to go and find a laptop. The server refuses
      // it without supervision.payroll, and the screen says so.
      items.add(_NavItem(icon: Icons.receipt_long_rounded, label: 'Site Payroll', path: '/supervisor/payroll'));
    }

    if (user.isAccountManager) {
      items.add(_NavSectionHeader('AM TOOLS'));
      items.add(_NavItem(icon: Icons.location_on_rounded, label: 'Site Visits', path: '/am-visits'));
      items.add(_NavItem(icon: Icons.people_rounded, label: 'Employees', path: '/am-employees'));
      items.add(_NavItem(icon: Icons.beach_access_rounded, label: 'Leave Management', path: '/am-leaves', area: 'leave'));
      items.add(_NavItem(icon: Icons.payments_rounded, label: 'Payroll Runs', path: '/am-payroll'));
      items.add(_NavItem(icon: Icons.money_rounded, label: 'Salary Payments', path: '/am-salary-payments'));
      items.add(_NavItem(icon: Icons.assignment_rounded, label: 'Team Appraisals', path: '/appraisals', area: 'appraisals'));
      // Where a supervisor's proposed edits are decided. The browser has let
      // account managers into this queue since it was built; the phone did
      // not have the entry and the endpoint refused them, so a supervisor
      // could send 263 changes and the person meant to decide them saw
      // nothing on the app. Both ends are now the same.
      items.add(_NavItem(
        icon: Icons.fact_check_rounded,
        label: 'Change Approvals',
        path: '/change-approvals',
        area: 'change_approvals',
      ));
    }

    /*
     | From here down, every entry asks mayOpen() rather than a role name.
     |
     | These were five blocks keyed on isAdmin / isManager / isPayroll, which
     | is why a permission granted to somebody changed nothing they could see
     | on the phone — the same bug the web sidebar had. The role lists below
     | are exactly what each block tested before, so nobody loses an entry;
     | the permissions beside them are what is new.
     |
     | Kept in step with App\Support\Nav::ACCESS on the server, which gates
     | the matching routes. A menu entry that 403s is worse than none.
     */
    const admin = ['super-admin', 'hr-admin'];

    final management = <_NavItem>[
      if (user.mayOpen(roles: const [...admin, 'manager'],
                       perms: const ['employees.view'],
                       deny: const ['account-manager']))
        _NavItem(icon: Icons.people_rounded, label: 'Employees', path: '/employees'),

      // The queue of proposed edits. Account managers reach it from their own
      // section above, so they are not offered a second copy here.
      if (user.mayOpen(roles: admin, perms: const ['employees.edit'],
                       deny: const ['account-manager']))
        _NavItem(
          icon: Icons.fact_check_rounded,
          label: 'Change Approvals',
          path: '/change-approvals',
          area: 'change_approvals',
        ),

      if (user.mayOpen(roles: const [...admin, 'manager'],
                       // performance.manage only: .view and .review are on the
                       // employee role for their own scorecard, under MY WORK.
                       perms: const ['performance.manage']))
        _NavItem(icon: Icons.bar_chart_rounded, label: 'Performance', path: '/performance'),

      if (user.mayOpen(roles: const [...admin, 'manager'],
                       // performance.manage only: .view and .review are on the
                       // employee role for their own scorecard, under MY WORK.
                       perms: const ['performance.manage']))
        _NavItem(icon: Icons.assignment_rounded, label: 'Appraisals', path: '/appraisals', area: 'appraisals'),

      if (user.mayOpen(roles: const [...admin, 'manager'], perms: const ['payroll.manage']))
        _NavItem(icon: Icons.event_available_rounded, label: 'Holiday Pay', path: '/holiday-pay'),

      if (user.mayOpen(roles: const [...admin, 'manager'], perms: const ['attendance.manage']))
        _NavItem(icon: Icons.schedule_rounded, label: 'Shifts', path: '/shifts'),

      if (user.mayOpen(roles: const [...admin, 'manager'], perms: const ['payroll.manage']))
        _NavItem(icon: Icons.tune_rounded, label: 'Salary Structure', path: '/salary-structure'),

      if (user.mayOpen(roles: const [...admin, 'manager'], perms: const ['admin.settings']))
        _NavItem(icon: Icons.event_note_rounded, label: 'Public Holidays', path: '/public-holidays'),

      // Payroll pays only approved overtime, so this screen gates real money.
      if (user.mayOpen(roles: const [...admin, 'manager'], perms: const ['attendance.manage']))
        _NavItem(icon: Icons.hourglass_bottom_rounded, label: 'Overtime Approval', path: '/overtime'),

      if (user.mayOpen(roles: admin, perms: const ['employees.edit'],
                       deny: const ['account-manager']))
        _NavItem(icon: Icons.person_search_rounded, label: 'Probation', path: '/probation', area: 'probation'),
    ];

    if (management.isNotEmpty) {
      items.add(_NavSectionHeader('MANAGEMENT'));
      items.addAll(management);
    }

    if (user.mayOpen(
      roles: const [...admin, 'payroll-officer'],
      // NOT payroll.view: the employee role holds it for My Payslips,
      // and this entry opens every client's payroll run.
      perms: const ['payroll.manage', 'payroll.approve', 'payroll.process'],
      deny: const ['account-manager'],
    )) {
      items.add(_NavSectionHeader('PAYROLL'));
      items.add(_NavItem(icon: Icons.payments_rounded, label: 'Payroll Runs', path: '/payroll', area: 'payroll'));
    }

    if (user.mayOpen(
      roles: const [...admin, 'recruiter'],
      perms: const ['recruitment.view', 'recruitment.manage', 'recruitment.interview'],
    )) {
      items.add(_NavSectionHeader('RECRUITMENT'));
      items.add(_NavItem(icon: Icons.work_rounded, label: 'Jobs', path: '/recruitment/jobs'));
      items.add(_NavItem(icon: Icons.person_search_rounded, label: 'Candidates', path: '/recruitment/candidates'));
      items.add(_NavItem(icon: Icons.record_voice_over_rounded, label: 'Interviews', path: '/recruitment/interviews'));
    }

    if (user.mayOpen(
      roles: const [...admin, 'manager', 'payroll-officer'],
      perms: const ['reports.view', 'reports.export'],
    )) {
      items.add(_NavSectionHeader('ANALYTICS'));
      items.add(_NavItem(icon: Icons.insert_chart_rounded, label: 'Reports', path: '/reports'));
    }

    final administration = <_NavItem>[
      if (user.mayOpen(roles: admin, perms: const ['admin.users']))
        _NavItem(icon: Icons.manage_accounts_rounded, label: 'Users', path: '/admin/users'),
      if (user.mayOpen(roles: admin, perms: const ['admin.settings']))
        _NavItem(icon: Icons.corporate_fare_rounded, label: 'Departments', path: '/admin/departments'),
      if (user.mayOpen(roles: admin, perms: const ['admin.settings']))
        _NavItem(icon: Icons.business_center_rounded, label: 'Clients', path: '/admin/clients'),
      if (user.mayOpen(roles: admin, perms: const ['admin.audit']))
        _NavItem(icon: Icons.history_rounded, label: 'Audit Logs', path: '/admin/audit'),
    ];

    if (administration.isNotEmpty) {
      items.add(_NavSectionHeader('ADMIN'));
      items.addAll(administration);
    }

    return items;
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _NotificationsSheet(),
    );
  }
}

// ─────────────── MOBILE SHELL ───────────────
class _MobileShell extends ConsumerStatefulWidget {
  final List<dynamic> navItems;
  final dynamic user;
  final int unreadCount;
  final Widget child;

  const _MobileShell({
    required this.navItems,
    required this.user,
    required this.unreadCount,
    required this.child,
  });

  @override
  ConsumerState<_MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<_MobileShell> {
  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final user = widget.user;

    // Bottom nav items based on role
    final List<_BottomNavItem> bottomItems = _getBottomNavItems(user);
    final currentIndex = _getCurrentIndex(location, bottomItems);

    /*
     | What the phone's back button does.
     |
     | Nothing handled it, so from any tab other than the first one back went
     | straight past the app and closed it -- losing whatever was on screen,
     | with no warning and nothing to return to.
     |
     | Three behaviours, in the order a person expects:
     |   - a pushed screen pops, which go_router does itself (canPop)
     |   - any other tab returns to the Dashboard first
     |   - on the Dashboard, back asks once before leaving
     */
    final onFirstTab = bottomItems.isNotEmpty && currentIndex == 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        final router = GoRouter.of(context);

        if (router.canPop()) {
          router.pop();
          return;
        }

        if (!onFirstTab && bottomItems.isNotEmpty) {
          context.go(bottomItems.first.path);
          return;
        }

        _confirmExit();
      },
      child: Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _MobileAppBar(user: user, unreadCount: widget.unreadCount, location: location),
      drawer: _MobileDrawer(navItems: widget.navItems, user: user),
      body: widget.child,
      bottomNavigationBar: bottomItems.length > 1
          ? NavigationBar(
              selectedIndex: currentIndex,
              onDestinationSelected: (i) => context.go(bottomItems[i].path),
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              indicatorColor: AppColors.infoLight,
              destinations: bottomItems.map((item) => NavigationDestination(
                icon: Icon(item.icon, color: AppColors.textSecondary),
                selectedIcon: Icon(item.icon, color: AppColors.primary),
                label: item.label,
              )).toList(),
            )
          : null,
      ),
    );
  }

  /// "Press back again to exit", rather than closing on the first press.
  ///
  /// Leaving the app is the one thing back does that cannot be undone, so it
  /// is the one thing worth asking about.
  DateTime? _lastBackPress;

  void _confirmExit() {
    final now = DateTime.now();

    if (_lastBackPress != null &&
        now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }

    _lastBackPress = now;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Press back again to exit'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<_BottomNavItem> _getBottomNavItems(UserModel user) {
    if (user.isClient) {
      return [
        _BottomNavItem(icon: Icons.task_alt_rounded, label: 'Leaves', path: '/client/leaves'),
        _BottomNavItem(icon: Icons.people_alt_rounded, label: 'Recruitment', path: '/client/recruitment'),
      ];
    }
    if (user.isAdmin) {
      return [
        _BottomNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'),
        _BottomNavItem(icon: Icons.people_rounded, label: 'Employees', path: '/employees'),
        _BottomNavItem(icon: Icons.fingerprint_rounded, label: 'Attendance', path: '/attendance'),
        _BottomNavItem(icon: Icons.payments_rounded, label: 'Payroll', path: '/payroll'),
        _BottomNavItem(icon: Icons.more_horiz_rounded, label: 'More', path: '/profile'),
      ];
    }
    if (user.isAccountManager) {
      return [
        _BottomNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'),
        _BottomNavItem(icon: Icons.location_on_rounded, label: 'Site Visits', path: '/am-visits'),
        _BottomNavItem(icon: Icons.people_rounded, label: 'Employees', path: '/am-employees'),
        _BottomNavItem(icon: Icons.beach_access_rounded, label: 'Leaves', path: '/am-leaves'),
        _BottomNavItem(icon: Icons.person_rounded, label: 'Profile', path: '/profile'),
      ];
    }
    // Checked before the employee default below, and after client/admin/AM:
    // a supervisor is also an employee, and their own leave and payslips
    // still matter - those stay in the drawer, while the bar carries the
    // job they opened the app to do.
    if (user.isFieldSupervisor) {
      return [
        _BottomNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'),
        _BottomNavItem(icon: Icons.insights_rounded, label: 'Site', path: '/supervisor'),
        _BottomNavItem(icon: Icons.groups_rounded, label: 'Workforce', path: '/supervisor/workforce'),
        _BottomNavItem(icon: Icons.fingerprint_rounded, label: 'Attendance', path: '/attendance'),
        _BottomNavItem(icon: Icons.person_rounded, label: 'Profile', path: '/profile'),
      ];
    }

    if (user.isRecruiter) {
      return [
        _BottomNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'),
        _BottomNavItem(icon: Icons.work_rounded, label: 'Jobs', path: '/recruitment/jobs'),
        _BottomNavItem(icon: Icons.person_search_rounded, label: 'Candidates', path: '/recruitment/candidates'),
        _BottomNavItem(icon: Icons.record_voice_over_rounded, label: 'Interviews', path: '/recruitment/interviews'),
      ];
    }
    return [
      _BottomNavItem(icon: Icons.dashboard_rounded, label: 'Dashboard', path: '/dashboard'),
      _BottomNavItem(icon: Icons.fingerprint_rounded, label: 'Attendance', path: '/attendance'),
      _BottomNavItem(icon: Icons.beach_access_rounded, label: 'Leave', path: '/leaves'),
      _BottomNavItem(icon: Icons.receipt_long_rounded, label: 'Payslips', path: '/my-payslips'),
      _BottomNavItem(icon: Icons.person_rounded, label: 'Profile', path: '/profile'),
    ];
  }

  int _getCurrentIndex(String location, List<_BottomNavItem> items) {
    for (var i = 0; i < items.length; i++) {
      if (location.startsWith(items[i].path)) return i;
    }
    return 0;
  }
}

class _BottomNavItem {
  final IconData icon;
  final String label;
  final String path;
  const _BottomNavItem({required this.icon, required this.label, required this.path});
}

class _MobileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final dynamic user;
  final int unreadCount;
  final String location;
  const _MobileAppBar({required this.user, required this.unreadCount, required this.location});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Row(
        children: [
          // Bounded by width as well as height. The wordmark is 4.4:1, so a
          // height of 24 asks for 106pt — a third of a small phone's bar —
          // and the title behind it had nothing to shrink against.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 82),
            child: Image.asset('assets/images/logo.png', height: 24, fit: BoxFit.contain),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _titleFor(location),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          children: [
            IconButton(
              onPressed: () => showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => const _NotificationsSheet(),
              ),
              icon: const Icon(Icons.notifications_outlined),
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(6)),
                  constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                  child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ],
    );
  }

  String _titleFor(String location) {
    const titles = {
      '/dashboard': 'Dashboard',
      '/attendance': 'Attendance',
      '/leaves': 'Leave',
      '/my-payslips': 'My Payslips',
      '/my-documents': 'My Documents',
      '/payroll': 'Payroll',
      '/employees/': 'Employee Details',
      '/employees': 'Employees',
      '/recruitment/jobs': 'Jobs',
      '/recruitment/candidates': 'Candidates',
      '/recruitment/interviews': 'Interviews',
      '/performance': 'Performance',
      '/training': 'Training',
      '/meetings': 'Meetings',
      '/reports': 'Reports',
      '/profile': 'My Profile',
      '/admin/users': 'Users',
      '/admin/departments': 'Departments',
      '/admin/clients': 'Clients',
      '/admin/audit': 'Audit Logs',
      '/client/dashboard': 'Client Portal',
      '/client/leaves': 'Leave Approvals',
      '/client/recruitment': 'Recruitment',
      '/am-visits': 'Site Visits',
      '/am-employees': 'Employees',
      '/am-leaves': 'Leave Management',
      '/am-payroll': 'Payroll Runs',
      '/am-salary-payments': 'Salary Payments',
      '/appraisals': 'Appraisals',
      '/holiday-pay': 'Holiday Pay',
      '/shifts': 'Shifts',
      '/salary-structure': 'Salary Structure',
      '/public-holidays': 'Public Holidays',
      '/onboarding': 'Onboarding',
      '/pips': 'Improvement Plans',
      '/bsc/my-appraisal': 'My Appraisal',
      '/bsc': 'BSC Appraisals',
      '/probation': 'Probation Tracking',
    };
    for (final e in titles.entries) {
      if (location.startsWith(e.key)) return e.value;
    }
    return 'Mastermind HRMS';
  }
}

// ─────────────── MOBILE DRAWER ───────────────
class _MobileDrawer extends ConsumerWidget {
  final List<dynamic> navItems;
  final dynamic user;
  const _MobileDrawer({required this.navItems, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final initials = initialsOf(user.name);
    final notifications = ref.watch(notificationsProvider).valueOrNull ??
        const NotificationsData(items: [], unreadCount: 0);


    return Drawer(
      backgroundColor: AppColors.sidebarBg,
      child: Column(
        children: [
          // Header
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The wordmark is half black, so on the navy drawer it needs
                  // a white ground under it — the same chip the web uses.
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset('assets/images/logo.png', height: 30, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primary,
                        child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
                            Text(user.email, style: const TextStyle(color: AppColors.sidebarText, fontSize: 11), overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: Color(0xFF1E293B), height: 1),

          // Nav items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: navItems.map((item) {
                if (item is _NavSectionHeader) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(item.title, style: const TextStyle(color: Color(0xFF475569), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                  );
                }
                if (item is _NavItem) {
                  final isActive = location == item.path || location.startsWith('${item.path}/');
                  final unread = notifications.countFor(item.area);
                  // The active row was a full-strength blue slab across the
                  // whole drawer - the loudest thing on a dark panel, pulling
                  // the eye away from where you are trying to go next. A tinted
                  // fill with a short marker down the leading edge says "you
                  // are here" without competing with everything else.
                  return Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm, vertical: 1),
                    decoration: isActive
                        ? BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.35)),
                          )
                        : null,
                    child: ListTile(
                    dense: true,
                    leading: Icon(item.icon, color: isActive ? Colors.white : AppColors.sidebarText, size: 20),
                    title: Text(item.label, style: TextStyle(color: isActive ? Colors.white : AppColors.sidebarText, fontWeight: isActive ? FontWeight.w600 : FontWeight.w400, fontSize: 14)),
                    trailing: _NavBadge(count: unread),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                    horizontalTitleGap: 8,
                    onTap: () {
                      Navigator.pop(context);
                      // Opening the screen settles its notices, the same rule
                      // the web applies on navigation.
                      if (item.area != null && unread > 0) {
                        ref.read(notificationsProvider.notifier).markAreaRead(item.area!);
                      }
                      context.go(item.path);
                    },
                    ),
                  );
                }
                return const SizedBox.shrink();
              }).toList(),
            ),
          ),

          const Divider(color: Color(0xFF1E293B), height: 1),
          SafeArea(
            top: false,
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFFC4E4E), size: 20),
              title: const Text('Sign Out', style: TextStyle(color: Color(0xFFFC4E4E), fontSize: 14, fontWeight: FontWeight.w500)),
              onTap: () {
                // Show dialog while drawer is still mounted so ref stays valid
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('Sign Out'),
                    content: const Text('Are you sure you want to sign out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                        onPressed: () {
                          Navigator.pop(ctx);           // close dialog
                          Navigator.pop(context);       // close drawer
                          ref.read(authProvider.notifier).logout(); // GoRouter handles redirect
                        },
                        child: const Text('Sign Out'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────── DESKTOP SIDEBAR ───────────────
class _Sidebar extends ConsumerWidget {
  final bool collapsed;
  final List<dynamic> navItems;
  final dynamic user;
  final VoidCallback onToggle;

  const _Sidebar({required this.collapsed, required this.navItems, required this.user, required this.onToggle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final notifications = ref.watch(notificationsProvider).valueOrNull ??
        const NotificationsData(items: [], unreadCount: 0);
    return Container(
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          // Logo
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: collapsed ? 10 : 16),
            child: Row(
              children: [
                if (collapsed)
                  Expanded(
                    child: Center(
                      // A 3:1 wordmark at height 36 is 110px wide and the rail
                      // is 68px, so it has to be bounded by width, not height.
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Image.asset('assets/images/logo.png', width: 38, fit: BoxFit.contain),
                      ),
                    ),
                  )
                else ...[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Image.asset('assets/images/logo.png', height: 26, fit: BoxFit.contain),
                    ),
                  ),
                  GestureDetector(
                    onTap: onToggle,
                    child: Icon(Icons.chevron_left, color: AppColors.sidebarText, size: 20),
                  ),
                ],
                if (collapsed)
                  GestureDetector(
                    onTap: onToggle,
                    child: const Icon(Icons.chevron_right, color: AppColors.sidebarText, size: 20),
                  ),
              ],
            ),
          ),
          const Divider(color: Color(0xFF1E293B), height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: navItems.map((item) {
                if (item is _NavSectionHeader) {
                  if (collapsed) return const SizedBox(height: 8);
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(item.title, style: const TextStyle(color: Color(0xFF475569), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                  );
                }
                if (item is _NavItem) {
                  final isActive = location == item.path || location.startsWith('${item.path}/');
                  final unread = notifications.countFor(item.area);
                  return _SidebarTile(
                    item: item,
                    isActive: isActive,
                    collapsed: collapsed,
                    unread: unread,
                    onTap: () {
                      if (item.area != null && unread > 0) {
                        ref.read(notificationsProvider.notifier).markAreaRead(item.area!);
                      }
                      context.go(item.path);
                    },
                  );
                }
                return const SizedBox.shrink();
              }).toList(),
            ),
          ),
          const Divider(color: Color(0xFF1E293B), height: 1),
          _SidebarUserTile(user: user, collapsed: collapsed, ref: ref),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final bool collapsed;
  final int unread;
  final VoidCallback onTap;
  const _SidebarTile({required this.item, required this.isActive, required this.collapsed, required this.onTap, this.unread = 0});

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? AppColors.sidebarActive
        : _hovered ? const Color(0xFF1E293B) : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Tooltip(
          message: widget.collapsed ? widget.item.label : '',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            padding: EdgeInsets.symmetric(horizontal: widget.collapsed ? 0 : 12, vertical: 10),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
            child: widget.collapsed
                // Collapsed to icons only: the count would not fit as a number,
                // so it becomes a dot in the corner that something is waiting.
                ? Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(widget.item.icon, color: widget.isActive ? Colors.white : AppColors.sidebarText, size: 20),
                        if (widget.unread > 0)
                          Positioned(
                            right: -3,
                            top: -2,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : Row(children: [
                    Icon(widget.item.icon, color: widget.isActive ? Colors.white : AppColors.sidebarText, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(widget.item.label, style: TextStyle(color: widget.isActive ? Colors.white : AppColors.sidebarText, fontSize: 13.5, fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w400))),
                    _NavBadge(count: widget.unread, dense: true),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _SidebarUserTile extends StatelessWidget {
  final dynamic user;
  final bool collapsed;
  final WidgetRef ref;
  const _SidebarUserTile({required this.user, required this.collapsed, required this.ref});

  @override
  Widget build(BuildContext context) {
    final initials = initialsOf(user.name);
    return GestureDetector(
      onTap: () => context.go('/profile'),
      child: Container(
        padding: EdgeInsets.all(collapsed ? 12 : 16),
        child: collapsed
            ? Center(child: CircleAvatar(radius: 18, backgroundColor: AppColors.primary, child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))))
            : Row(children: [
                CircleAvatar(radius: 18, backgroundColor: AppColors.primary, child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  Text(user.roles.isNotEmpty ? _roleLabel(user.roles.first) : 'User', style: const TextStyle(color: AppColors.sidebarText, fontSize: 11)),
                ])),
                Tooltip(
                  message: 'Sign Out',
                  child: GestureDetector(
                    onTap: () => _confirmLogout(context),
                    child: const Icon(Icons.logout_rounded, color: Color(0xFFFC4E4E), size: 16),
                  ),
                ),
              ]),
      ),
    );
  }

  String _roleLabel(String role) {
    const map = {'super-admin': 'Super Admin', 'hr-admin': 'HR Admin', 'payroll-officer': 'Payroll Officer', 'recruiter': 'Recruiter', 'manager': 'Manager', 'employee': 'Employee', 'client': 'Client'};
    return map[role] ?? role;
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx); // close dialog
              ref.read(authProvider.notifier).logout(); // GoRouter handles redirect
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

// ─────────────── DESKTOP TOP BAR ───────────────
class _TopBar extends StatelessWidget {
  final dynamic user;
  final int unreadCount;
  final VoidCallback onNotificationsTap;
  const _TopBar({required this.user, required this.unreadCount, required this.onNotificationsTap});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final title = _titleFor(location);
    return Container(
      height: 64,
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const Spacer(),
          GestureDetector(
            onTap: onNotificationsTap,
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.cardBorder)),
                  child: const Icon(Icons.notifications_outlined, size: 20, color: AppColors.textSecondary),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 4, top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(6)),
                      constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(unreadCount > 9 ? '9+' : '$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => context.go('/profile'),
            child: Row(children: [
              CircleAvatar(radius: 16, backgroundColor: AppColors.primary, child: Text(initial(user.name), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
              const SizedBox(width: 8),
              Text(user.name.split(' ').first, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.textSecondary),
            ]),
          ),
        ],
      ),
    );
  }

  String _titleFor(String location) {
    const titles = {'/dashboard': 'Dashboard', '/attendance': 'Attendance', '/leaves': 'Leave Management', '/my-payslips': 'My Payslips', '/my-documents': 'My Documents', '/payroll': 'Payroll', '/employees/': 'Employee Details', '/employees': 'Employees', '/recruitment/jobs': 'Jobs', '/recruitment/candidates': 'Candidates', '/recruitment/interviews': 'Interviews', '/performance': 'Performance', '/training': 'Training', '/meetings': 'Meetings', '/reports': 'Reports', '/profile': 'My Profile', '/admin/users': 'Users', '/admin/departments': 'Departments', '/admin/clients': 'Clients', '/admin/audit': 'Audit Logs', '/client/dashboard': 'Client Dashboard', '/client/leaves': 'Leave Approvals', '/client/recruitment': 'Recruitment Approvals', '/am-visits': 'Site Visits', '/appraisals': 'Appraisals', '/holiday-pay': 'Holiday Pay', '/shifts': 'Shifts', '/salary-structure': 'Salary Structure', '/public-holidays': 'Public Holidays', '/onboarding': 'Onboarding', '/pips': 'Improvement Plans', '/bsc/my-appraisal': 'My BSC Appraisal', '/bsc': 'BSC Appraisals', '/probation': 'Probation Tracking'};
    for (final e in titles.entries) { if (location.startsWith(e.key)) return e.value; }
    return 'Mastermind HRMS';
  }
}

// ─────────────── NOTIFICATIONS SHEET ───────────────
class _NotificationsSheet extends ConsumerWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text('Notifications',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              TextButton(
                onPressed: () {
                  ref.read(notificationsProvider.notifier).markAllRead();
                  Navigator.pop(context);
                },
                child: const Text('Mark all read', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const Divider(),
          notificationsAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (data) {
              if (data.items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(children: [
                    Icon(Icons.notifications_none_rounded, size: 40, color: AppColors.textMuted),
                    SizedBox(height: 8),
                    Text('No notifications', style: TextStyle(color: AppColors.textMuted)),
                  ]),
                );
              }
              return ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                child: ListView(
                  shrinkWrap: true,
                  // Tappable: the sheet truncated every message to two
                  // lines and offered no way to open one, so a notice longer
                  // than a sentence could not be read at all.
                  children: data.items.take(10).map((n) => ListTile(
                    onTap: () {
                      if (!n.read) {
                        ref.read(notificationsProvider.notifier).markOneRead(n.id);
                      }
                      Navigator.pop(context);
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => _NotificationDetailSheet(notification: n),
                      );
                    },
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    leading: Container(
                      width: 8, height: 8,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: n.read ? Colors.transparent : AppColors.primary),
                    ),
                    title: Text(n.title, style: TextStyle(fontSize: 13, fontWeight: n.read ? FontWeight.w500 : FontWeight.w700)),
                    subtitle: Text(n.message, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Text(n.timeAgo, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  )).toList(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─────────────── NAV TYPES ───────────────
class _NavItem {
  final IconData icon;
  final String label;
  final String path;

  /// Which notification area this item owns, matching the server's map —
  /// 'pips', 'payslips', 'leave', 'calendar', 'training', 'appraisals',
  /// 'documents', 'payroll'. Null means nothing is ever counted against it.
  final String? area;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.path,
    this.area,
  });
}

/// The unread count on a menu item.
///
/// The bell says a number and not where it is, so the same count also sits on
/// the item the notice belongs to. Renders nothing at zero rather than an
/// empty circle.
class _NavBadge extends StatelessWidget {
  final int count;
  final bool dense;
  const _NavBadge({required this.count, this.dense = false});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return Container(
      constraints: BoxConstraints(minWidth: dense ? 16 : 18),
      padding: EdgeInsets.symmetric(horizontal: dense ? 5 : 6, vertical: dense ? 1 : 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: dense ? 10 : 11,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}

class _NavSectionHeader {
  final String title;
  const _NavSectionHeader(this.title);
}

/// One notification, in full.
///
/// The list can only ever show a line or two. Anything that matters — why
/// payroll was returned, which document expires, what the client said — lives
/// past that, and until now there was no way to reach it on the phone.
class _NotificationDetailSheet extends ConsumerWidget {
  final NotificationModel notification;

  const _NotificationDetailSheet({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final when = notification.createdAtUtc;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              notification.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),

            Text(
              notification.timeAgo + (when != null ? ' · ${_stamp(when.toLocal())}' : ''),
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),

            // Scrollable, because a notice can be long and a phone is short.
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  notification.body.trim().isEmpty
                      ? 'This notice has no further detail.'
                      : notification.body,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            Row(
              children: [
                if (_destination != null)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.go(_destination!);
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Open'),
                    ),
                  ),
                if (_destination != null) const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Where this notice points, if anywhere inside the app.
  ///
  /// An absolute URL from the server is for the browser and is ignored here:
  /// pushing an http link into the router shows a blank screen.
  String? get _destination {
    final url = notification.actionUrl;

    if (url != null && url.startsWith('/')) return url;

    return switch (notification.area) {
      'leave' => '/leaves',
      'payslips' => '/my-payslips',
      'attendance' => '/attendance',
      'pips' => '/performance',
      'appraisals' => '/appraisals',
      'documents' => '/my-documents',
      _ => null,
    };
  }

  static String _stamp(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}
