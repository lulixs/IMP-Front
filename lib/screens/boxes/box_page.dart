import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../appearance.dart';
import '../../api/api_exception.dart';
import '../../labels/box_label.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

import '../../models/box.dart';
import '../../models/box_changes.dart';
import '../../models/building.dart';
import '../../models/category.dart';

// Box Screen
class BoxPage extends StatefulWidget {
  final Box box;
  final List<Category> categories;
  final List<Building> buildings;

  /// Called with the form's values when Save changes is tapped. Connect sends them to the server.
  /// If it throws an ApiException, the page shows the message and keeps the employee's edits.
  final Future<void> Function(BoxChanges changes) onSave;

  /// Called after the employee confirms Delete box. Connect deletes the box and leaves the page.
  final Future<void> Function() onDelete;

  /// Called when Print label is tapped. openBox, which opens this page, prints the label with printBoxLabel.
  final VoidCallback onPrint;

  const BoxPage({
    super.key,
    required this.box,
    required this.categories,
    required this.buildings,
    required this.onSave,
    required this.onDelete,
    required this.onPrint,
  });

  @override
  State<BoxPage> createState() {
    return _BoxPageState();
  }
}

class _BoxPageState extends State<BoxPage> {
  // The form's memory: what each field shows right now. They start as the box's values,
  // and change as the employee edits. Nothing is sent anywhere until Save (bullet 4).
  late int _buildingId;
  late int _categoryId;
  late int _shelfLevel;
  late Fullness _fullness;
  late bool _isRacked;
  late final TextEditingController _shelfLetter;
  late final TextEditingController _notes;

  // resets storage timer on rack reset
  bool _resetRackedSince = false;

  // true while waiting for save button
  bool _saving = false;

  // True once the employee chose to leave, so the unsaved changes popup doesn't stop them
  bool _leaving = false;

  // latest values become loaded or saved
  late BoxChanges _baseline;

  @override
  void initState() {
    super.initState();
    _shelfLetter = TextEditingController();
    _notes = TextEditingController();
    _loadFrom(widget.box);
  }

  // When Connect hands the page a new box (after a save, or a reload), start the form over from it.
  @override
  void didUpdateWidget(BoxPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.box != oldWidget.box) {
      _loadFrom(widget.box);
    }
  }

  // Copies a box's values into the form, and remembers them as the starting point.
  void _loadFrom(Box box) {
    _buildingId = box.building.id;
    _categoryId = box.category.id;
    _shelfLevel = box.shelfLevel;
    _fullness = box.fullness;
    _isRacked = box.isRacked;
    _shelfLetter.text = box.shelfLetter;
    _notes.text = box.notes ?? '';
    _resetRackedSince = false;
    _baseline = _current();
  }

  // The form's values right now, in the shape onSave takes. Blank notes become null.
  BoxChanges _current() {
    final notes = _notes.text.trim();
    return BoxChanges(
      categoryId: _categoryId,
      buildingId: _buildingId,
      shelfLetter: _shelfLetter.text,
      shelfLevel: _shelfLevel,
      fullness: _fullness,
      notes: notes.isEmpty ? null : notes,
      isRacked: _isRacked,
      resetRackedSince: _resetRackedSince,
      lastUpdatedAt: widget.box.lastUpdatedAt,
    );
  }

  // Did the employee change anything since the box was loaded or saved?
  bool get _hasChanges {
    final now = _current();
    final was = _baseline;
    return now.categoryId != was.categoryId ||
        now.buildingId != was.buildingId ||
        now.shelfLetter != was.shelfLetter ||
        now.shelfLevel != was.shelfLevel ||
        now.fullness != was.fullness ||
        now.notes != was.notes ||
        now.isRacked != was.isRacked;
  }

  // Save changes is black only when something changed, the shelf letter isn't blank, and no save is running.
  bool get _canSave => _hasChanges && _shelfLetter.text.isNotEmpty && !_saving;

  // Sends the form through onSave. Returns true if it worked.
  Future<bool> _save() async {
    if (!_canSave) return false;
    final changes = _current();
    setState(() => _saving = true);
    try {
      await widget.onSave(changes);
      if (!mounted) return true;
      setState(() {
        _baseline = changes;
        _resetRackedSince = false;
      });
      return true;
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168)
      if (e.code == null) _showMessage(e.message);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Delete box: ask first (06e), then hand it to onDelete.
  Future<void> _delete() async {
    final confirmed = await showConfirmPopup(
      context,
      title: 'Delete Box ${boxNumber(widget.box.id)}?',
      message: 'The box is hidden from search, the dashboard, and alerts. Only the Master account '
          'can restore it or delete it permanently from Deleted Items.',
      confirmLabel: 'Delete box',
    );
    if (!confirmed) return;
    try {
      await widget.onDelete();
    } on ApiException catch (e) {
      if (e.code == null) _showMessage(e.message);
    }
  }

  // Unrack box: only changes the form. Save changes sends it.
  void _unrack() {
    setState(() {
      _isRacked = false;
      _resetRackedSince = false;
    });
  }

  // Re-rack box: where is it going (06c), then reset the storage timer or not (06f).
  // Cancel on the first popup changes nothing. Save changes sends the result.
  Future<void> _rerack() async {
    final location = await showDialog<_Location>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (context) => _RerackPopup(
        boxId: widget.box.id,
        buildings: widget.buildings,
        start: (buildingId: _buildingId, shelfLetter: _shelfLetter.text, shelfLevel: _shelfLevel),
      ),
    );
    if (location == null || !mounted) return;

    final reset = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.overlay,
      barrierDismissible: false,
      builder: (context) => _TimerPopup(box: widget.box),
    );
    if (reset == null || !mounted) return;

    setState(() {
      _buildingId = location.buildingId;
      _shelfLetter.text = location.shelfLetter;
      _shelfLevel = location.shelfLevel;
      _isRacked = true;
      _resetRackedSince = reset;
    });
  }

  // Leaving with unsaved changes (06d): Discard, Keep editing, or Save.
  Future<void> _confirmLeave() async {
    final choice = await showDialog<_LeaveChoice>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (context) => _PopupFrame(
        title: 'Save changes to Box ${boxNumber(widget.box.id)}?',
        content: const [
          Text('You changed this box but did not save. If you leave now, the changes are lost.', style: _popupText),
        ],
        actions: [
          SecondaryButton('Discard', expand: false, onPressed: () => Navigator.of(context).pop(_LeaveChoice.discard)),
          SecondaryButton('Keep editing', expand: false, onPressed: () => Navigator.of(context).pop()),
          PrimaryButton('Save', expand: false, onPressed: () => Navigator.of(context).pop(_LeaveChoice.save)),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == _LeaveChoice.save && !await _save()) return;
    if (!mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Runs once, when the page closes: text controllers must be thrown away by hand.
  @override
  void dispose() {
    _shelfLetter.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // PopScope catches the back arrow and the tablet's back button while there are unsaved changes.
    return PopScope(
      canPop: !_hasChanges || _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: _page(context),
    );
  }

  // The page itself: header, cards, record, and the bottom bar.
  Widget _page(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                // back button
                // back button: a 52 circle, like the style page
                IconButton.outlined(
                  icon: const Icon(Icons.arrow_back, size: 22),
                  onPressed: () => Navigator.maybePop(context),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(52, 52),
                    backgroundColor: AppColors.card,
                    side: BorderSide(color: AppColors.line, width: 1.5),
                  ),
                ),
                const SizedBox(width: 16),

                // title and subtitle stack. Expanded, so on a narrow tablet the title wraps instead of pushing
                // Print label and the QR code off the screen.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // box title and number
                      Text(
                        'Box ${boxNumber(widget.box.id)}',
                        style: const TextStyle(fontSize: 34, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.34),
                      ),
                      const SizedBox(height: 4),
                      // Wrap, not Row: the tags move to a second line when the title has little room
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 7,
                        runSpacing: 6,
                        children: [

                          // box name
                          Text(widget.box.category.name, style: TextStyle(fontSize: 13, color: AppColors.ink2)),

                          // box for labeling: racked or unracked
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _isRacked ? AppColors.accent : AppColors.panel,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              _isRacked ? 'Racked' : 'Unracked',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _isRacked ? AppColors.onAccent : AppColors.ink,
                              ),
                            ),
                          ),

                          // shows only while something is changed and not saved
                          if (_hasChanges) const _OutlineTag('Unsaved changes'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // print button, then the box's QR code like wireframe 06a
                OutlinedButton.icon(
                  onPressed: widget.onPrint,
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print label'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    backgroundColor: AppColors.card,
                    side: BorderSide(color: AppColors.line, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 16),
                _QrCard(boxId: widget.box.id),
              ],
            ),
          ),
          // Everything under the header scrolls, so it fits on a small tablet too
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Row 1: Location | Category
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _locationCard()),
                        const SizedBox(width: 12),
                        Expanded(child: _categoryCard()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Row 2: Fullness | Rack status
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _fullnessCard()),
                        const SizedBox(width: 12),
                        Expanded(child: _rackCard()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Row 3: Notes, full width
                  _CardBox(
                    label: 'Notes',
                    children: [
                      TextField(
                        controller: _notes,
                        onChanged: (_) => setState(() {}),
                        // 84 tall like the style page: 3 lines of 18.2, with 15 above and below
                        minLines: 3,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 14, height: 1.3),
                        decoration: const InputDecoration(
                          hintText: 'No notes',
                          contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _record(),
                ],
              ),
            ),
          ),

          // Bottom bar: Delete box, and Save changes (gray until something changes)
          Container(
            height: 91,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: AppColors.soft,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 152,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _saving ? null : _delete,
                    style: _boxButton(foreground: AppColors.danger, line: AppColors.dangerLine),
                    child: const Text('Delete box'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: FilledButton(
                      onPressed: _canSave ? _save : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.onAccent,
                        // Gray until something changes, like the style page
                        disabledBackgroundColor: Colors.transparent,
                        disabledForegroundColor: AppColors.ink2,
                        side: _canSave ? null : BorderSide(color: AppColors.line, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      child: Text(_saving ? 'Saving...' : 'Save changes'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Location card: building dropdown, shelf letter, shelf level
  Widget _locationCard() {
    return _CardBox(
      label: 'Location',
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey('building-$_buildingId'),
          isExpanded: true,
          style: _fieldText,
          decoration: _dropdownBox,
          initialValue: _buildingId,
          items: [
            for (final b in widget.buildings) DropdownMenuItem(value: b.id, child: Text(b.name)),
          ],
          onChanged: (id) => setState(() => _buildingId = id!),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Label('Shelf letter', small: true),
                  TextField(
                    controller: _shelfLetter,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: _shelfLetterRules,
                    style: _fieldText,
                    decoration: InputDecoration(errorText: _shelfLetter.text.isEmpty ? 'Enter 1 to 3 letters' : null),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Label('Shelf level', small: true),
                  SegmentedButton<int>(
                    // fills the column, like the style page
                    expandedInsets: EdgeInsets.zero,
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1')),
                      ButtonSegment(value: 2, label: Text('2')),
                      ButtonSegment(value: 3, label: Text('3')),
                    ],
                    selected: {_shelfLevel},
                    onSelectionChanged: (picked) => setState(() => _shelfLevel = picked.first),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Category card: category dropdown, days stored, and the "stored too long" tag
  Widget _categoryCard() {
    final box = widget.box;
    return _CardBox(
      label: 'Category',
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey('category-$_categoryId'),
          isExpanded: true,
          style: _fieldText,
          decoration: _dropdownBox,
          initialValue: _categoryId,
          items: [
            for (final c in widget.categories)
              DropdownMenuItem(value: c.id, child: Text(c.symbol == null ? c.name : '${c.symbol} ${c.name}')),
          ],
          onChanged: (id) => setState(() => _categoryId = id!),
        ),
        const SizedBox(height: 14),
        const _Label('Days stored'),
        // Wrap, not Row: on a narrow tablet the tag moves under the number instead of running off the card
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${box.daysStored}', style: const TextStyle(fontSize: 64, height: 1, fontWeight: FontWeight.w700)),
            if (box.storedTooLong) const _Tag('Stored too long'),
          ],
        ),
        _CardHint('In storage since ${_date(box.rackedSince)}. Re-racking can reset it.'),
      ],
    );
  }

  // Fullness card: Empty | Half | Full
  Widget _fullnessCard() {
    return _CardBox(
      label: 'Fullness',
      children: [
        SegmentedButton<Fullness>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: Fullness.empty, label: Text('Empty')),
            ButtonSegment(value: Fullness.half, label: Text('Half')),
            ButtonSegment(value: Fullness.full, label: Text('Full')),
          ],
          selected: {_fullness},
          onSelectionChanged: (picked) => setState(() => _fullness = picked.first),
        ),
      ],
    );
  }

  // Rack status card: Racked or Unracked, and the button that flips it.
  // Unrack only changes the form. Re-rack asks where the box is going first.
  Widget _rackCard() {
    return _CardBox(
      label: 'Rack status',
      children: [
        Text(_isRacked ? 'Racked' : 'Unracked', style: const TextStyle(fontSize: 24, height: 1.1, fontWeight: FontWeight.w700)),
        if (!_isRacked) const _CardHint('Not counted on the dashboard or in alerts'),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: _isRacked ? _unrack : _rerack,
            style: _boxButton(foreground: AppColors.ink, line: AppColors.line, fill: AppColors.button),
            child: Text(_isRacked ? 'Unrack box' : 'Re-rack box'),
          ),
        ),
      ],
    );
  }

  // Record: who created the box and who last edited it (read only)
  Widget _record() {
    final box = widget.box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4, bottom: 8),
          child: Text('Record', style: TextStyle(fontSize: 17, height: 1.2, fontWeight: FontWeight.w700)),
        ),
        _RecordRow('Created ${_date(box.createdAt)} by ${box.createdBy.name}'),
        if (box.lastUpdatedAt != null && box.lastUpdatedBy != null)
          _RecordRow('Last edited ${_date(box.lastUpdatedAt!)} by ${box.lastUpdatedBy!.name}'),
      ],
    );
  }
}

/// A date as MM/DD/YY in the tablet's time zone, like the wireframes (01/14/26).
String _date(DateTime d) {
  final local = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.month)}/${two(local.day)}/${two(local.year % 100)}';
}

/// One rounded card on the Box page: a gray label on top, then its contents.
class _CardBox extends StatelessWidget {
  final String label;
  final List<Widget> children;

  const _CardBox({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_Label(label), ...children],
      ),
    );
  }
}

/// The small gray words at the top of a card, like "Location", in semibold. [small] is the plainer label
/// above a single field, like "Shelf letter".
class _Label extends StatelessWidget {
  final String text;
  final bool small;

  const _Label(this.text, {this.small = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: small ? 6 : 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          height: small ? 1.3 : 1.2,
          fontWeight: small ? FontWeight.w400 : FontWeight.w600,
          color: AppColors.ink2,
        ),
      ),
    );
  }
}

/// A small tag in the alert color, like "Stored too long".
class _Tag extends StatelessWidget {
  final String text;

  const _Tag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.alert, borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(color: AppColors.onAlert, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

/// One line in the Record section. Every other line is shaded, like the wireframe.
class _RecordRow extends StatelessWidget {
  final String text;

  const _RecordRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}

/// The Box page's dropdowns are 48 tall, like the shelf letter field. A dropdown adds 4 more than a text field
/// for the same padding, so this takes 2 off each side.
const _dropdownBox = InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12));

/// Text in the Box page's dropdowns and shelf letter field: 15 point bold, like the style page.
TextStyle get _fieldText => TextStyle(fontFamily: 'Inter', fontSize: 15, height: 1.3, fontWeight: FontWeight.w700, color: AppColors.ink);

/// A small gray note under something in a card, like the storage date under Days stored.
class _CardHint extends StatelessWidget {
  final String text;

  const _CardHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: TextStyle(fontSize: 11.5, color: AppColors.ink2)),
    );
  }
}

/// The Box page's outlined buttons (Unrack box, Delete box): 50 tall with corners of 10, in the given colors.
ButtonStyle _boxButton({required Color foreground, required Color line, Color fill = Colors.transparent}) {
  return OutlinedButton.styleFrom(
    foregroundColor: foreground,
    backgroundColor: fill,
    side: BorderSide(color: line, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
  );
}

/// The shelf letter's typing rules, used on the page and in the re-rack popup:
/// letters only, at most 3, turned into capitals.
final _shelfLetterRules = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
  LengthLimitingTextInputFormatter(3),
  _UpperCase(),
];

/// A building and shelf, the answer from the re-rack popup.
typedef _Location = ({int buildingId, String shelfLetter, int shelfLevel});

/// The three answers in the unsaved changes popup. Keep editing is no answer (null).
enum _LeaveChoice { discard, save }

const _popupText = TextStyle(fontSize: 14, height: 1.5);
const _popupNote = TextStyle(fontSize: 14, height: 1.5, fontStyle: FontStyle.italic);

/// The look of every popup on this page, the same as showConfirmPopup in common.dart:
/// dark border, rounded corners, a title, the contents, then the buttons on the right.
class _PopupFrame extends StatelessWidget {
  final String title;
  final List<Widget> content;
  final List<Widget> actions;

  const _PopupFrame({required this.title, required this.content, required this.actions});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.ink, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              ...content,
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Re-rack popup (06c): where the box is going, filled in from its last location.
class _RerackPopup extends StatefulWidget {
  final int boxId;
  final List<Building> buildings;
  final _Location start;

  const _RerackPopup({required this.boxId, required this.buildings, required this.start});

  @override
  State<_RerackPopup> createState() => _RerackPopupState();
}

class _RerackPopupState extends State<_RerackPopup> {
  late int _buildingId = widget.start.buildingId;
  late int _shelfLevel = widget.start.shelfLevel;
  late final _shelfLetter = TextEditingController(text: widget.start.shelfLetter);

  @override
  void dispose() {
    _shelfLetter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PopupFrame(
      title: 'Re-rack Box ${boxNumber(widget.boxId)}',
      content: [
        const Text('Confirm where the box is going. These are filled in from its last location.', style: _popupText),
        const SizedBox(height: 16),
        const FieldLabel('Building'),
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: _buildingId,
          items: [
            for (final b in widget.buildings) DropdownMenuItem(value: b.id, child: Text(b.name)),
          ],
          onChanged: (id) => setState(() => _buildingId = id!),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Shelf letter'),
                  TextField(
                    controller: _shelfLetter,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: _shelfLetterRules,
                    decoration: InputDecoration(errorText: _shelfLetter.text.isEmpty ? 'Enter 1 to 3 letters' : null),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('Shelf level'),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1')),
                      ButtonSegment(value: 2, label: Text('2')),
                      ButtonSegment(value: 3, label: Text('3')),
                    ],
                    selected: {_shelfLevel},
                    onSelectionChanged: (picked) => setState(() => _shelfLevel = picked.first),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Next, you choose whether to reset the storage timer. The change is kept when you tap '
          'Save changes on the box page.',
          style: _popupNote,
        ),
      ],
      actions: [
        SecondaryButton('Cancel', expand: false, onPressed: () => Navigator.of(context).pop()),
        PrimaryButton(
          'Next',
          expand: false,
          onPressed: _shelfLetter.text.isEmpty
              ? null
              : () => Navigator.of(context).pop<_Location>(
                    (buildingId: _buildingId, shelfLetter: _shelfLetter.text, shelfLevel: _shelfLevel),
                  ),
        ),
      ],
    );
  }
}

/// Storage timer popup (06f), right after re-racking: true resets it to today, false keeps the date.
class _TimerPopup extends StatelessWidget {
  final Box box;

  const _TimerPopup({required this.box});

  @override
  Widget build(BuildContext context) {
    final since = _date(box.rackedSince);
    final days = box.daysStored == 1 ? '1 day' : '${box.daysStored} days';
    return _PopupFrame(
      title: 'Reset the storage timer?',
      content: [
        Text(
          'The storage timer for Box ${boxNumber(box.id)} started on $since, $days ago. Reset it if the box is going '
          'back into storage as new. Keep the date if the box was only out for a short time.',
          style: _popupText,
        ),
        const SizedBox(height: 14),
        const Text(
          'Storage time and alerts count from this date. The change is kept when you tap Save changes '
          'on the box page.',
          style: _popupNote,
        ),
      ],
      actions: [
        SecondaryButton('Keep $since', expand: false, onPressed: () => Navigator.of(context).pop(false)),
        PrimaryButton('Reset to today', expand: false, onPressed: () => Navigator.of(context).pop(true)),
      ],
    );
  }
}

/// The box's QR code and number in the header (06a). It holds the same code as the printed label, so the scanner
/// can read it straight off another tablet's screen.
class _QrCard extends StatelessWidget {
  final int boxId;

  const _QrCard({required this.boxId});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      // Always black on white, whatever the theme, so the code scans like the printed label.
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(
            data: labelCode(boxId),
            size: 82,
            padding: EdgeInsets.zero,
            // White in every theme: the code is drawn in black, which a dark card would hide.
            backgroundColor: Colors.white,
            semanticsLabel: 'QR code ${labelCode(boxId)}',
          ),
          Text(boxNumber(boxId), style: const TextStyle(fontSize: 11, height: 1.4, fontWeight: FontWeight.w700, color: Colors.black)),
        ],
      ),
    );
  }
}

/// A small outlined tag, like "Unsaved changes" in the header.
class _OutlineTag extends StatelessWidget {
  final String text;

  const _OutlineTag(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.field),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(fontSize: 12.5, color: AppColors.ink2)),
    );
  }
}

/// Turns typed shelf letters into capitals as they are typed.
class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}