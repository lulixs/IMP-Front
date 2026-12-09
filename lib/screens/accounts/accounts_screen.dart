import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/employee_account.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import '../../widgets/common.dart';
import 'accounts_page.dart';
import 'employee_actions.dart';

/// The Accounts page connected to the server (IMP-Back docs/api/accounts.md). Every request here is Master only.
///
/// - On start it loads `GET /api/employees`, unless Master mode is off, when the server would only say no. It
///   loads as soon as Master mode is turned on. A slow answer to an older request is thrown away.
/// - The + button opens the Add employee popup (`POST /api/employees`), and Edit opens the same popup filled in
///   (`PUT /api/employees/{id}`). The list reloads after each.
/// - Deactivate and Reactivate send `POST /api/employees/{id}/deactivate` and `/reactivate`, then reload. A loading
///   wheel covers the page while they wait. If the server says no, the page shows its sentence. A 404 also
///   reloads, since the list on screen was out of date.
///
/// Editing your own PIN, or deactivating anyone you are not, signs people out on the server. If that is this
/// tablet's employee, the reload gets a sessionEnded code and ApiClient opens the PIN screen by itself.
class AccountsScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. Its Master mode setting decides what the page shows.
  final Session session;

  const AccountsScreen({super.key, required this.api, required this.session});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> with PullToRefreshState {
  static const _screen = 'Accounts';

  List<EmployeeAccount>? _employees;
  bool _loading = false;
  String? _error;
  String? _actionError;

  // True while a deactivate or reactivate is waiting for the server, which shows the loading wheel
  bool _waiting = false;

  // Counts requests, so only the newest answer is used
  int _requestId = 0;

  // Master mode as of the last change, to notice when it is turned on. Set in initState: a late initializer
  // would only run at the first change, when Master mode is already on, and the load would never start.
  bool _wasMaster = false;

  @override
  void initState() {
    super.initState();
    _wasMaster = widget.session.masterMode;
    widget.session.addListener(_onSession);
    if (widget.session.masterMode) _load();
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    super.dispose();
  }

  // Turning Master mode on loads the list. Turning it off just hides it, which the page does itself.
  void _onSession() {
    final master = widget.session.masterMode;
    if (master && !_wasMaster) _load();
    _wasMaster = master;
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await widget.api.get('/api/employees', screen: _screen) as Map<String, dynamic>;
      final employees = [
        for (final e in json['employees'] as List) EmployeeAccount.fromJson(e as Map<String, dynamic>),
      ];
      if (!mounted || id != _requestId) return;
      setState(() {
        _employees = employees;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(id, e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading bar would never stop.
      debugPrint('Accounts load failed: $e');
      _failed(id, 'The employees could not be read.');
    }
  }

  void _failed(int id, String? message) {
    if (!mounted || id != _requestId) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  Future<void> _add() async {
    setState(() => _actionError = null);
    final added = await showAddEmployee(context, widget.api, screen: _screen);
    if (added != null && mounted) _load();
  }

  Future<void> _edit(EmployeeAccount employee) async {
    setState(() => _actionError = null);
    final saved = await showEditEmployee(context, widget.api, employee, screen: _screen);
    if (saved != null && mounted) _load();
  }

  Future<void> _setActivated(EmployeeAccount employee, {required bool activate}) async {
    final action = activate ? 'reactivate' : 'deactivate';
    // A plain yes or no first, since deactivating signs the employee out of every tablet
    final confirmed = await showConfirmPopup(
      context,
      title: 'Are you sure you want to $action ${employee.name}?',
      confirmLabel: 'Yes',
      cancelLabel: 'No',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _actionError = null;
      _waiting = true;
    });
    bool reload = true;
    try {
      await widget.api.post('/api/employees/${employee.id}/$action', screen: _screen);
    } on ApiException catch (e) {
      // 404 means the list was out of date. The other refusals (403 Master mode, 409 your own account) leave it as is.
      reload = e.statusCode == 404;
      if (mounted && e.code == null) setState(() => _actionError = e.message);
    } catch (e) {
      debugPrint('Employee $action failed: $e');
      reload = false;
      if (mounted) {
        setState(() => _actionError = 'The employee could not be ${activate ? 'reactivated' : 'deactivated'}.');
      }
    } finally {
      if (mounted) setState(() => _waiting = false);
    }
    if (mounted && reload) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.accounts,
      // Listening to the session keeps the page in step when Master mode is turned on or off from the sidebar
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => Stack(
          children: [
            AccountsPage(
              employees: _employees,
              loading: _loading && !pulling,
              error: _error,
              actionError: _actionError,
              masterMode: widget.session.masterMode,
              currentEmployeeId: widget.session.employeeId,
              onAdd: _add,
              onEdit: _edit,
              onDeactivate: (e) => _setActivated(e, activate: false),
              onReactivate: (e) => _setActivated(e, activate: true),
              onRetry: _load,
              onRefresh: () => pull(_load),
            ),
            // The loading wheel, which also stops taps until the server answers
            if (_waiting) ...[
              Positioned.fill(child: ModalBarrier(dismissible: false, color: AppColors.overlay)),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}
