import 'package:flutter/material.dart';

import '../../models/device.dart';
import '../../theme.dart';
import '../../widgets/box_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/pull_to_refresh.dart';

/// Signed-in Devices (wireframe 12): the header and one card per tablet with its name, then Master on or off and
/// "This device" on the one showing the page, Master on or off, who is signed in, and its last activity.
///
/// The page only draws. DevicesScreen loads the list. It is view only, so there are no buttons on the cards.
/// While Master mode is off, no list shows, only a note saying to turn it on.
class DevicesPage extends StatelessWidget {
  /// The latest list from the server, sorted by name, or null before the first one arrives.
  final List<Device>? devices;

  /// True while the list is loading. The old cards stay until the new list arrives.
  final bool loading;

  /// The server's sentence when loading failed, or null.
  final String? error;

  /// The list needs Master mode on this tablet.
  final bool masterMode;

  /// Called by "Try again" under an error.
  final VoidCallback onRetry;

  /// Called by pull to refresh. The spinner shows until it finishes.
  final Future<void> Function() onRefresh;

  const DevicesPage({
    super.key,
    required this.devices,
    required this.loading,
    required this.error,
    required this.masterMode,
    required this.onRetry,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    // No Scaffold of its own: AppShell (sidebar and bottom bar) is the frame, like Deleted Items
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        // A thin bar while the server answers, without clearing the cards
        SizedBox(height: 3, child: loading ? const LinearProgressIndicator(minHeight: 3) : null),
        // Pull to refresh only in Master mode: with it off there is only a note, and nothing to load
        Expanded(child: masterMode ? PullToRefresh(onRefresh: onRefresh, child: _body()) : _body()),
      ],
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
      // The same name as the sidebar item
      child: const Text('Devices', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
    );
  }

  Widget _body() {
    final list = devices;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      children: [
        if (!masterMode)
          const NoteBox('Turn on Master mode to see the tablets.')
        else if (error != null) ...[
          ErrorBox(error!),
          Align(
            alignment: Alignment.centerLeft,
            child: SecondaryButton('Try again', expand: false, onPressed: onRetry),
          ),
        ] else if (list == null) ...[
          // Nothing has arrived yet. Only spins while a request is out (after a sign-in problem nothing is coming).
          if (loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        ] else
          for (final device in list) DeviceCard(device),
      ],
    );
  }
}

/// One tablet: on the left its name, then a line of tags (Master on or off always first, then "This device" on the
/// tablet showing the page). On the right, who is signed in, with its last activity under it.
class DeviceCard extends StatelessWidget {
  final Device device;

  const DeviceCard(this.device, {super.key});

  @override
  Widget build(BuildContext context) {
    final employee = device.activeEmployeeName;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      // Two columns with fixed shares of the card, so neither side can push the other. A long tablet name or
      // employee name wraps onto more lines inside its own column, and the card grows downward.
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: the name, with the tags under it, Master first so it sits in the same place on every card
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    device.isElevated
                        ? _Tag('Master on', fill: AppColors.navOn, ink: AppColors.onNavOn)
                        : _Tag('Master off', ink: AppColors.ink2),
                    if (device.isThisTablet) _Tag('This device', fill: AppColors.tag, ink: AppColors.onTag),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Right: who is signed in, with the last activity under it
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Field(
                  'Active employee',
                  employee ?? 'No one signed in',
                  // A name in bold, the empty case quieter, so a glance down the cards finds who is signed in
                  style: employee == null
                      ? TextStyle(fontSize: 15, color: AppColors.ink3)
                      : const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _Field(
                  'Last activity',
                  '${formatDate(device.lastActivityAt)} ${formatTime(device.lastActivityAt)}',
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small gray label over its value.
class _Field extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle style;

  const _Field(this.label, this.value, {required this.style});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13.5, color: AppColors.ink2)),
        const SizedBox(height: 4),
        Text(value, style: style),
      ],
    );
  }
}

/// A rounded tag, filled with [fill] or outlined when it is null. Master on uses the sidebar's Master on colors, so
/// the two read as one thing. "This device" uses the theme's tag color (plum in Rift), which nothing else on the card
/// uses. Master off is outlined.
class _Tag extends StatelessWidget {
  final String text;
  final Color? fill;
  final Color ink;

  const _Tag(this.text, {this.fill, required this.ink});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: fill ?? AppColors.ink3, width: 1.5),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12.5, fontWeight: fill == null ? FontWeight.w500 : FontWeight.w700, color: ink),
      ),
    );
  }
}
