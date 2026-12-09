import 'package:flutter/material.dart';

import '../../models/employee_account.dart';
import '../../theme.dart';
import '../../widgets/box_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';

/// Accounts (wireframes 10a and 10b): one row per employee with Edit and Deactivate or Reactivate, side by side.
///
/// It doesn't talk to the server. Connect (AccountsScreen) loads [employees] and does what the buttons ask.
///
/// - The employee signed in on this tablet can't deactivate their own account (the server answers 409), so that
///   row's Deactivate is inactive and says why.
/// - Everything here is Master only. With Master mode off the page shows only a message, since the server would
///   refuse every request.
class AccountsPage extends StatelessWidget {
  /// The latest list from the server, or null before the first answer.
  final List<EmployeeAccount>? employees;

  /// True while a request is out. The old rows stay until the new ones arrive.
  final bool loading;

  /// The server's sentence when loading the list failed, or null.
  final String? error;

  /// The server's sentence when the last Add, Edit, Deactivate or Reactivate failed, shown above the list, or null.
  final String? actionError;

  /// Whether Master mode is on right now.
  final bool masterMode;

  /// The employee signed in on this tablet, whose Deactivate is inactive.
  final int? currentEmployeeId;

  final VoidCallback onAdd;
  final void Function(EmployeeAccount employee) onEdit;
  final void Function(EmployeeAccount employee) onDeactivate;
  final void Function(EmployeeAccount employee) onReactivate;
  final VoidCallback onRetry;

  /// Called by pull to refresh. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;

  const AccountsPage({
    super.key,
    required this.employees,
    required this.loading,
    required this.error,
    required this.actionError,
    required this.masterMode,
    required this.currentEmployeeId,
    required this.onAdd,
    required this.onEdit,
    required this.onDeactivate,
    required this.onReactivate,
    required this.onRetry,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like the Boxes page
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        // Pull to refresh only in Master mode: the locked page has nothing to load
        Expanded(child: masterMode ? PullToRefresh(onRefresh: onRefresh, child: _body()) : _locked()),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          // The same name as the sidebar item
          const Expanded(child: Text('Accounts', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700))),
          const SizedBox(width: 12),
          // The round + button
          IconButton.filled(
            tooltip: 'Add employee',
            iconSize: 30,
            style: IconButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.onAccent),
            icon: const Icon(Icons.add),
            onPressed: masterMode ? onAdd : null,
          ),
        ],
      ),
    );
  }

  Widget _locked() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 36, color: AppColors.ink3),
            SizedBox(height: 12),
            Text(
              'Master mode is off. Turn it on with the Master tag in the sidebar to manage accounts.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.ink2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final list = employees;

    // The first load failed, so there is nothing to show but the problem. A set code means ApiClient already
    // opened another screen and there is no sentence, so the page just offers to try again.
    if (list == null) {
      if (loading) return const SizedBox.shrink();
      return PullableCenter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) ErrorBox(error!),
              SecondaryButton('Try again', expand: false, onPressed: onRetry),
            ],
          ),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (error != null) ...[
          ErrorBox(error!),
          Align(alignment: Alignment.centerLeft, child: SecondaryButton('Try again', expand: false, onPressed: onRetry)),
          const SizedBox(height: 14),
        ],
        if (actionError != null) ErrorBox(actionError!),
        if (list.isEmpty && !loading)
          Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(
              child: Text('No employees yet. Tap + to add one.', style: TextStyle(fontSize: 14, color: AppColors.ink2)),
            ),
          ),
        for (final e in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AccountRow(
              key: ValueKey('employee-${e.id}'),
              employee: e,
              isCurrent: e.id == currentEmployeeId,
              onEdit: () => onEdit(e),
              onDeactivate: () => onDeactivate(e),
              onReactivate: () => onReactivate(e),
            ),
          ),
      ],
    );
  }
}

/// One employee: initial, name, status line, and the two buttons.
class AccountRow extends StatelessWidget {
  final EmployeeAccount employee;

  /// True for the employee signed in on this tablet, whose Deactivate is inactive.
  final bool isCurrent;

  final VoidCallback onEdit;
  final VoidCallback onDeactivate;
  final VoidCallback onReactivate;

  const AccountRow({
    super.key,
    required this.employee,
    required this.isCurrent,
    required this.onEdit,
    required this.onDeactivate,
    required this.onReactivate,
  });

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final signIn = e.lastSignInAt == null ? 'Never signed in' : 'Last sign-in ${formatDate(e.lastSignInAt!)}';

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Row(
          children: [
            // A dot in the text color for activated, faded for deactivated
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(shape: BoxShape.circle, color: e.isActivated ? AppColors.ink : AppColors.ink4),
            ),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                e.isActivated ? 'Activated' : 'Deactivated',
                style: TextStyle(fontSize: 15, color: AppColors.ink2),
              ),
            ),
          ],
        ),
        // The sign-in on its own line, so "Last sign-in" and its date never split across two
        Text(signIn, style: TextStyle(fontSize: 15, color: AppColors.ink2)),
        if (isCurrent)
          Padding(
            padding: EdgeInsets.only(top: 3),
            child: Text(
              "You're signed in with this account",
              style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: AppColors.ink3),
            ),
          ),
      ],
    );

    // Side by side, so a row is only as tall as the name and its sign-in line
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 96,
          height: 44,
          child: OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.ink, width: 1.5),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15),
            ),
            child: const Text('Edit'),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 128, height: 44, child: _toggleButton()),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      // Buttons on the same line as the name, which fits the tablet either way up. Only a screen narrower than a
      // tablet puts them under it.
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 440) {
            return Row(
              children: [
                Avatar(e.name, size: 52),
                const SizedBox(width: 14),
                Expanded(child: text),
                const SizedBox(width: 12),
                buttons,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Avatar(e.name, size: 52),
                  const SizedBox(width: 14),
                  Expanded(child: text),
                ],
              ),
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight, child: buttons),
            ],
          );
        },
      ),
    );
  }

  // Deactivate for an activated employee, in the danger colors like Delete on the Categories page, and Reactivate
  // for a deactivated one, outlined like Edit. Grayed out like a locked Delete for your own account.
  Widget _toggleButton() {
    final activated = employee.isActivated;
    final canTap = !activated || !isCurrent;
    final button = OutlinedButton(
      onPressed: !canTap ? null : (activated ? onDeactivate : onReactivate),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.panel,
        foregroundColor: activated ? AppColors.danger : AppColors.ink,
        side: BorderSide(color: canTap ? (activated ? AppColors.dangerLine : AppColors.ink) : AppColors.line, width: 1.5),
        disabledBackgroundColor: AppColors.soft,
        disabledForegroundColor: AppColors.ink4,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: Text(activated ? 'Deactivate' : 'Reactivate'),
    );
    if (canTap) return button;
    return Tooltip(message: "You can't deactivate the account you're signed in with", child: button);
  }
}

