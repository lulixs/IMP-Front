import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/api_scope.dart';
import '../appearance.dart';
import '../idle_sign_out.dart';
import '../screens/accounts/accounts_screen.dart';
import '../screens/alerts/alerts_screen.dart';
import '../screens/audit_log/audit_log_screen.dart';
import '../screens/boxes/boxes_screen.dart';
import '../screens/buildings/buildings_screen.dart';
import '../screens/categories/categories_screen.dart';
import '../screens/dashboard/dashboard_page.dart';
import '../screens/deleted_items/deleted_items_screen.dart';
import '../screens/devices/devices_screen.dart';
import '../screens/login/master_login_page.dart';
import '../screens/scanner/scanner_page.dart';
import '../screens/settings/preferences_page.dart';
import '../screens/settings/store_settings_page.dart';
import '../session.dart';
import '../theme.dart';
import 'common.dart';
import 'press_fill.dart';
import 'rift_logo.dart';

/// Every page the sidebar can open. Preferences has no item in the list: the name card at the bottom opens it. Alerts
/// has none either: the bottom bar's Alerts button opens it.
enum Section {
  dashboard,
  boxes,
  categories,
  accounts,
  buildings,
  devices,
  deleted,
  audit,
  storeSettings,
  preferences,
  alerts,
}

const _mainItems = [
  (Section.dashboard, 'Dashboard', Icons.grid_view_outlined),
  (Section.boxes, 'Boxes', Icons.inventory_2_outlined),
  (Section.categories, 'Categories', Icons.sell_outlined),
];

const _masterItems = [
  (Section.accounts, 'Accounts', Icons.people_outline),
  (Section.buildings, 'Buildings', Icons.apartment_outlined),
  (Section.devices, 'Devices', Icons.tablet_android_outlined),
  (Section.deleted, 'Deleted Items', Icons.delete_outline),
  (Section.audit, 'Audit Log', Icons.description_outlined),
  (Section.storeSettings, 'Store Settings', Icons.settings_outlined),
];

/// The frame around the main pages: sidebar on the left, the page in the middle,
/// and the Scan / Search / Alerts bar at the bottom. On narrow screens the sidebar
/// moves into a drawer opened from the top bar.
///
/// The card at the bottom of the sidebar shows who is signed in. Its Master tag turns
/// Master mode on after a popup and a Master sign-in, or off after just the popup, tapping the name opens
/// Preferences, and Switch user goes back to the PIN screen. While Master mode is off, tapping a locked
/// Master-only item opens the same popup. Scan opens the QR scanner. Dashboard, Boxes, Categories, Accounts, Buildings,
/// Deleted Items, Audit Log, and Store Settings in the sidebar open their pages, and Search opens Boxes with the search
/// field ready to type in.
/// Alerts opens the Alerts page, with a badge counting the boxes stored too long (the Session's alertCount, set when
/// the dashboard or the Alerts page loads). The other sidebar items don't do anything yet.
class AppShell extends StatelessWidget {
  /// The route Switch user opens: the employee PIN screen with nothing behind it.
  /// ImpApp registers it, since it knows how to open the dashboard after the next sign-in.
  static const switchUserRoute = '/switch-user';

  /// The current sign-in. Every page gets the same Session and passes it to its
  /// AppShell, so Master mode and the employee's name carry over between pages.
  final Session session;

  /// The sidebar item to highlight.
  final Section active;
  final Widget child;

  const AppShell({super.key, required this.session, required this.active, required this.child});

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 640;
    final sidebar = _Sidebar(session: session, active: active);
    final main = Column(
      children: [
        Expanded(child: child),
        // Redraws when the alert count changes
        ListenableBuilder(
          listenable: session,
          builder: (context, _) => _BottomBar(
            onScan: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScannerPage())),
            onSearch: () => _showSection(context, session, Section.boxes, focusSearch: true),
            onAlerts: () {
              if (active != Section.alerts) _showSection(context, session, Section.alerts);
            },
            alertCount: session.alertCount,
            alertsOpen: active == Section.alerts,
          ),
        ),
      ],
    );

    if (narrow) {
      return Scaffold(
        backgroundColor: AppColors.page,
        appBar: AppBar(
          backgroundColor: AppColors.sidebar,
          foregroundColor: AppColors.sidebarInk,
          title: const Text('IMP', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        drawer: Drawer(backgroundColor: AppColors.sidebar, width: 220, child: SafeArea(child: sidebar)),
        body: main,
      );
    }
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: Row(
          children: [
            // 198 wide like the style page (174 for the items, plus 12 on each side). The sidebar's darker color
            // sets it apart, so there is no line.
            SizedBox(width: 198, child: sidebar),
            Expanded(child: main),
          ],
        ),
      ),
    );
  }
}

/// Opens a sidebar page in place of the current one, so Back from a box goes to the list and the stack
/// doesn't grow every time the employee switches pages. Dashboard, Boxes, Accounts, Buildings, Categories, Devices,
/// Deleted Items, Audit Log, Store Settings, Preferences, and Alerts exist so far.
/// [focusSearch] puts the cursor in the Boxes search field (the Search button).
void _showSection(BuildContext context, Session session, Section section, {bool focusSearch = false}) {
  final api = ApiScope.of(context);
  final navigator = Navigator.of(context);
  final Widget page = switch (section) {
    Section.dashboard => DashboardPage(api: api, session: session),
    Section.boxes => BoxesScreen(api: api, session: session, focusSearch: focusSearch),
    Section.categories => CategoriesScreen(api: api, session: session),
    Section.accounts => AccountsScreen(api: api, session: session),
    Section.buildings => BuildingsScreen(api: api, session: session),
    Section.devices => DevicesScreen(api: api, session: session),
    Section.deleted => DeletedItemsScreen(api: api, session: session),
    Section.audit => AuditLogScreen(api: api, session: session),
    Section.storeSettings => StoreSettingsPage(api: api, session: session),
    Section.preferences => PreferencesPage(api: api, session: session),
    Section.alerts => AlertsScreen(api: api, session: session),
  };
  // On a narrow screen the sidebar is a drawer, which is a route of its own. Close it first, or it would be
  // the route that gets replaced and the old page would stay underneath.
  if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) navigator.pop();
  navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => page));
}

/// Asks to turn Master mode on, then opens the Master sign-in (D-094), the same as the Master tag and the locked
/// sidebar items. Completes with true once Master mode is on, and false if the popup or the sign-in was cancelled.
///
/// Session turns Master mode on once the server accepts the sign-in, and the screen closes itself. A refused sign-in
/// shows the server's sentence there. The screen is dark like the other sign-in screens, in the employee's own theme
/// (D-243).
Future<bool> askToTurnOnMasterMode(BuildContext context, Session session) async {
  if (session.masterMode) return true;
  final confirmed = await showConfirmPopup(
    context,
    title: 'Turn on Master mode?',
    message: 'Master mode unlocks Accounts, Buildings, Devices, Deleted Items, the Audit Log, and Store Settings on '
        'this tablet. '
        'You will sign in with the Master Account next.',
    confirmLabel: 'Turn on',
  );
  if (!confirmed || !context.mounted) return false;

  appearance.useDark();
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (pageContext) => MasterLoginPage(
        mode: MasterLoginMode.masterToggle,
        onSignIn: (email, password, _) async {
          final error = await session.turnOnMasterMode(email, password);
          if (error == null && pageContext.mounted) Navigator.of(pageContext).pop();
          return error;
        },
      ),
    ),
  );
  appearance.endDark();
  return session.masterMode;
}

class _Sidebar extends StatelessWidget {
  final Session session;
  final Section active;
  const _Sidebar({required this.session, required this.active});

  @override
  Widget build(BuildContext context) {
    // Redraws when Master mode is turned on or off.
    return ListenableBuilder(listenable: session, builder: _build);
  }

  Widget _build(BuildContext context, Widget? _) {
    // No padding at the sides, so the items reach both edges of the sidebar. The name card keeps a margin.
    return Container(
      color: AppColors.sidebar,
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          Expanded(child: _navList(context)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: _UserCard(
              session: session,
              onMasterTag: () => _toggleMasterMode(context),
              onPreferences: () => _openPreferences(context),
              onSwitchUser: () => _switchUser(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navList(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // The Rift logo in the theme's colors, 140 wide like the style page
        const Center(child: RiftLogo(width: 140)),
        const SizedBox(height: 18),
        for (final (i, item) in _mainItems.indexed)
          _NavItem(item.$2, item.$3, first: i == 0, active: active == item.$1, onTap: _tapFor(context, item.$1)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
          child: Text(
            'MASTER PAGES',
            style: TextStyle(
              fontSize: 12,
              height: 1.2,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.44,
              color: AppColors.sidebarMuted,
            ),
          ),
        ),
        // Locked while Master mode is off. Tapping a locked one offers to turn Master mode on (D-094), and opens
        // its page once Master mode is on.
        for (final (i, item) in _masterItems.indexed)
          _NavItem(
            item.$2,
            item.$3,
            first: i == 0,
            active: active == item.$1,
            locked: !session.masterMode,
            onTap: session.masterMode ? _tapFor(context, item.$1) : () => _unlockAndOpen(context, item.$1),
          ),
      ],
    );
  }

  /// What tapping an item does. Dashboard, Boxes, Categories, Accounts, Buildings, Devices, Deleted Items, Audit Log,
  /// and Store Settings (the last six Master mode only) open their pages, and the current page's item just closes the
  /// drawer. Every sidebar item is built now. A section missing from the list below gets no action.
  VoidCallback? _tapFor(BuildContext context, Section section) {
    const built = {
      Section.dashboard,
      Section.boxes,
      Section.categories,
      Section.accounts,
      Section.buildings,
      Section.devices,
      Section.deleted,
      Section.audit,
      Section.storeSettings,
    };
    if (!built.contains(section)) return null;
    return () {
      if (section != active) {
        _showSection(context, session, section);
      } else if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
        Navigator.of(context).pop();
      }
    };
  }

  /// Turns Master mode on for a locked Master-only item, then opens its page, so the employee doesn't have to tap
  /// it again.
  Future<void> _unlockAndOpen(BuildContext context, Section section) async {
    await _toggleMasterMode(context);
    if (session.masterMode && context.mounted) _tapFor(context, section)?.call();
  }

  /// Asks first, then turns Master mode the other way, through the server. Turning it on also needs the
  /// Master account to sign in (D-094), and only happens once the server accepts it. Turning it off ends
  /// as soon as the popup is confirmed and the server agrees. Cancel at any step leaves it as it was.
  Future<void> _toggleMasterMode(BuildContext context) async {
    if (!session.masterMode) {
      await askToTurnOnMasterMode(context, session);
      return;
    }
    final confirmed = await showConfirmPopup(
      context,
      title: 'Turn off Master mode?',
      message: 'Master-only pages lock again on this tablet.',
      confirmLabel: 'Turn off',
    );
    if (!confirmed) return;
    try {
      await session.turnOffMasterMode();
    } on ApiException catch (e) {
      // Master mode stays on, and the bar at the bottom says why.
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Opens Preferences, or just closes the drawer if Preferences is already open.
  void _openPreferences(BuildContext context) {
    if (active != Section.preferences) {
      _showSection(context, session, Section.preferences);
    } else if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  /// Signs the employee out on the server, then closes every page, which throws away this Session, and
  /// opens the PIN screen. The next sign-in makes a new Session, so Master mode starts off again. If signing
  /// out fails, it stays put and the bar at the bottom says why.
  Future<void> _switchUser(BuildContext context) async {
    try {
      await session.signOut();
    } on ApiException catch (e) {
      if (e.code == null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    // The PIN screen shows the default theme, not this employee's, and has nobody to sign out when idle.
    appearance.reset();
    IdleSignOut.instance?.stop();
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppShell.switchUserRoute, (_) => false);
    }
  }
}

/// The card at the bottom of the sidebar: the Master tag, then the signed-in employee, which opens Preferences, and
/// Switch user.
class _UserCard extends StatelessWidget {
  final Session session;
  final VoidCallback onMasterTag;
  final VoidCallback onPreferences;
  final VoidCallback onSwitchUser;
  const _UserCard({
    required this.session,
    required this.onMasterTag,
    required this.onPreferences,
    required this.onSwitchUser,
  });

  @override
  Widget build(BuildContext context) {
    final on = session.masterMode;
    final tagColor = on ? AppColors.onNavOn : AppColors.sidebarInk;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.userCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // Filled like the selected sidebar item when Master mode is on, outlined when it is off.
          Material(
            color: on ? AppColors.navOn : Colors.transparent,
            shape: StadiumBorder(side: BorderSide(color: on ? AppColors.navOn : AppColors.sidebarInk, width: 1.5)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onMasterTag,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Flexible lets the label wrap instead of overflowing when the system text size is large.
                    Flexible(
                      child: Text(
                        on ? 'Master on' : 'Master off',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tagColor),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(Icons.sync, size: 13, color: tagColor),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // The nameplate: tapping the picture or the name opens Preferences.
          Material(
            color: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onPreferences,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                child: Column(
                  children: [
                    Avatar(session.employeeName),
                    const SizedBox(height: 7),
                    Text(
                      session.employeeName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sidebarInk),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tune, size: 13, color: AppColors.sidebarMuted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('Preferences', style: TextStyle(fontSize: 12, color: AppColors.sidebarMuted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 29,
            child: OutlinedButton(
              onPressed: onSwitchUser,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: AppColors.sidebarInk,
                side: BorderSide(color: AppColors.sidebarInk, width: 1.5),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600),
              ),
              child: const Text('Switch user'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool locked;

  /// Makes the item a button. Null for items that don't do anything yet.
  final VoidCallback? onTap;

  /// The top item of its group, which also gets a line above it.
  final bool first;

  const _NavItem(this.label, this.icon, {required this.active, this.first = false, this.locked = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.onNavOn : (locked ? AppColors.sidebarMuted : AppColors.sidebarInk);
    final divider = BorderSide(color: AppColors.sidebarLine);
    return Material(
      // Square items the full width of the sidebar, stacked with a faint line between each. The selected item
      // is filled with navOn.
      color: active ? AppColors.navOn : Colors.transparent,
      shape: Border(top: first ? divider : BorderSide.none, bottom: divider),
      // Fills with the selected color from the center when pressed, so it turns into the selected item. The
      // text and icon turn to the selected item's color inside the same circle, so they stay readable.
      child: PressFill(
        borderRadius: BorderRadius.zero,
        color: AppColors.navOn,
        onTap: onTap,
        pressedChild: _content(AppColors.onNavOn),
        child: _content(color),
      ),
    );
  }

  /// The icon, label, and lock in [color].
  Widget _content(Color color) {
    return SizedBox(
      height: 44,
      child: Padding(
        // 16 at the sides, the same as the MASTER PAGES label above the second group
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (locked) Icon(Icons.lock_outline, size: 13, color: color),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  /// Null for buttons that don't do anything yet.
  final VoidCallback? onScan;
  final VoidCallback? onSearch;
  final VoidCallback? onAlerts;

  /// The badge on Alerts. Hidden while null (nothing loaded yet) or 0.
  final int? alertCount;

  /// Underlines Alerts while its page is the one open.
  final bool alertsOpen;

  const _BottomBar({this.onScan, this.onSearch, this.onAlerts, this.alertCount, this.alertsOpen = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 91,
      decoration: BoxDecoration(
        color: AppColors.soft,
        border: Border(top: BorderSide(color: AppColors.barLine)),
      ),
      // Three equal parts with a line between each, one per button.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _BottomButton(Icons.qr_code_scanner, 'Scan', onTap: onScan)),
          VerticalDivider(width: 1, thickness: 1, color: AppColors.barLine),
          Expanded(child: _BottomButton(Icons.search, 'Search', onTap: onSearch)),
          VerticalDivider(width: 1, thickness: 1, color: AppColors.barLine),
          Expanded(
            child: _BottomButton(Icons.notifications_none, 'Alerts', onTap: onAlerts, badge: alertCount, active: alertsOpen),
          ),
        ],
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  final IconData icon;
  final String label;

  /// Null for buttons that don't do anything yet. Those don't animate either.
  final VoidCallback? onTap;

  /// A number on the icon in the alert colors, shown when it is above 0. Over 99 shows as 99+.
  final int? badge;

  /// Bold, with a bar under the label, while this button's page is open.
  final bool active;

  const _BottomButton(this.icon, this.label, {this.onTap, this.badge, this.active = false});

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    // The whole third is the button. It darkens from the center when pressed.
    return PressFill(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 40,
            child: Center(
              // The count uses the same colors as the stored-too-long tags on the dashboard and the Box page
              child: Badge(
                isLabelVisible: count > 0,
                label: Text(count > 99 ? '99+' : '$count'),
                backgroundColor: AppColors.alert,
                textColor: AppColors.onAlert,
                largeSize: 20,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700),
                offset: const Offset(8, -6),
                child: Icon(icon, size: 28, color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
          const SizedBox(height: 4),
          // The bar under the label while this button's page is open
          Container(
            width: 32,
            height: 3,
            decoration: BoxDecoration(
              color: active ? AppColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
