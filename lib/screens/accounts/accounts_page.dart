import 'package:flutter/material.dart';

import '../../models/employee_account.dart';
import '../../theme.dart';
import '../../widgets/box_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/dashed_note.dart';

/// Account Management (wireframes 10a and 10b): a Store settings card that opens the Settings page, then one row
/// per employee with Edit and Deactivate or Reactivate.
///
/// It doesn't talk to the server. Connect (AccountsScreen) loads [employees] and does what the buttons ask.
///
/// - The store settings (alert threshold, idle sign-out, session length, and tablet sign-in) live on the Settings
///   page. The card here only points there, so the values are never shown in two places.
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

  /// Opens the Settings page, for the store settings.
  final VoidCallback onOpenSettings;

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
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like the Boxes page
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: masterMode ? _body() : _locked()),
      ],
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account Management', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text(
                  'Master only. Manage employee accounts.',
                  style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
                ),
              ],
            ),
          ),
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
      return Center(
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
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        if (error != null) ...[
          ErrorBox(error!),
          Align(alignment: Alignment.centerLeft, child: SecondaryButton('Try again', expand: false, onPressed: onRetry)),
          const SizedBox(height: 14),
        ],
        if (actionError != null) ErrorBox(actionError!),
        _StoreSettingsCard(onOpen: onOpenSettings),
        const SizedBox(height: 12),
        const DashedNote(
          'Every employee account has the same access. Accounts are deactivated, not deleted. Edit changes the name '
          'or PIN.',
        ),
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
                '${e.isActivated ? 'Activated' : 'Deactivated'} · $signIn',
                style: TextStyle(fontSize: 15, color: AppColors.ink2),
              ),
            ),
          ],
        ),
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

    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 170,
          height: 46,
          child: OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.ink, width: 1.5),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontSize: 15),
            ),
            child: const Text('Edit'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(width: 170, height: 46, child: _toggleButton()),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      // Buttons beside the text when there is room, under it on a narrow screen
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 520) {
            return Row(
              children: [
                Avatar(e.name, size: 64),
                const SizedBox(width: 18),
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
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: Text(activated ? 'Deactivate' : 'Reactivate'),
    );
    if (canTap) return button;
    return Tooltip(message: "You can't deactivate the account you're signed in with", child: button);
  }
}

/// Points to the Settings page, where the alert threshold, idle sign-out, session length, and tablet sign-in are
/// changed, so the Master doesn't look for them here.
class _StoreSettingsCard extends StatelessWidget {
  final VoidCallback onOpen;

  const _StoreSettingsCard({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Store settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'The alert threshold, idle sign-out, session length, and tablet sign-in are on the Settings page.',
                  style: TextStyle(fontSize: 14, color: AppColors.ink2, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          OutlinedButton(
            onPressed: onOpen,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(150, 46),
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.ink, width: 1.5),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontSize: 15),
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
