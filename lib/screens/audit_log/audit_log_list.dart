import 'package:flutter/material.dart';

import '../../models/audit_entry.dart';
import '../../theme.dart';
import '../../widgets/box_helpers.dart';
import '../../widgets/common.dart';

/// Audit Log (wireframe 14): the header, then a table with one row per entry, newest first.
/// The page only draws. AuditLogScreen loads the entries.
/// While Master mode is off, no table shows, only a note saying to turn it on.
class AuditLogList extends StatelessWidget {
  /// Every entry loaded so far, or null before the first page arrives
  final List<AuditEntry>? entries;
  final bool loading;
  final String? error;
  final bool masterMode;

  /// True while there are older entries the server hasn't sent yet
  final bool hasMore;

  /// Called when the table is scrolled near its end
  final VoidCallback onLoadMore;

  /// Called by "Try again" under an error
  final VoidCallback onRetry;

  const AuditLogList({
    super.key,
    required this.entries,
    required this.loading,
    required this.error,
    required this.masterMode,
    required this.hasMore,
    required this.onLoadMore,
    required this.onRetry,
  });

  // How wide each column is compared to the others: Timestamp, Employee, Master, Device, Action, Target
  static const _flex = [3, 3, 2, 3, 3, 3];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Audit Log', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Master only. Every change, read only.',
            style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final list = entries;
    if (!masterMode) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: const [NoteBox('Turn on Master mode to see the audit log.')],
      );
    }
    if (list == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (error != null) ..._errorWithRetry()
          else if (loading) const Center(child: CircularProgressIndicator()),
        ],
      );
    }
    // Asks for the next page when the reader is within 300 pixels of the end
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 300 && hasMore && !loading && error == null) onLoadMore();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        // One extra at the top for the column names, and one at the bottom for the footer
        itemCount: list.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) return _columnNames();
          if (i == list.length + 1) return _footer(list.isEmpty);
          return _row(list[i - 1], striped: i.isEven);
        },
      ),
    );
  }

  Widget _columnNames() {
    const names = ['Timestamp', 'Employee', 'Master', 'Device', 'Action', 'Target'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.ink, width: 2))),
      child: Row(
        children: [
          for (var c = 0; c < names.length; c++)
            Expanded(
              flex: _flex[c],
              child: Text(names[c], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Widget _row(AuditEntry e, {required bool striped}) {
    final cells = [
      '${formatDate(e.timestamp)}\n${_time(e.timestamp)}',
      e.employeeName,
      e.isElevated ? 'Yes' : 'No',
      e.deviceName,
      e.actionText,
      e.targetText,
    ];
    return Container(
      color: striped ? AppColors.soft : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < cells.length; c++)
            Expanded(
              flex: _flex[c],
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(cells[c], style: const TextStyle(fontSize: 15)),
              ),
            ),
        ],
      ),
    );
  }

  /// Under the last row: a wheel while the next page loads, an error with Try again, or the closing note
  Widget _footer(bool empty) {
    if (error != null) {
      return Padding(padding: const EdgeInsets.only(top: 12), child: Column(children: _errorWithRetry()));
    }
    if (hasMore) {
      return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        empty ? 'No entries yet.' : 'Entries cannot be edited or deleted.',
        style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.ink2),
      ),
    );
  }

  List<Widget> _errorWithRetry() {
    return [
      ErrorBox(error!),
      Align(
        alignment: Alignment.centerLeft,
        child: SecondaryButton('Try again', expand: false, onPressed: onRetry),
      ),
    ];
  }

  /// 2:41 PM, in the tablet's time zone
  static String _time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
  }
}