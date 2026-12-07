import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_exception.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'emoji_picker_dialog.dart';

/// The name and symbol popup (wireframe 08c), used by "New category" and by Edit.
///
/// It doesn't talk to the server. [onSubmit] gets the trimmed name and the symbol (null when none is chosen) and
/// sends them. While it runs the buttons wait. If it throws an [ApiException] the popup stays open, shows the
/// server's sentence above the form, and keeps what was typed, so a name that is taken can be changed on the spot.
/// When [onSubmit] returns, the popup closes with its result.
///
/// An ApiException with a code means ApiClient already opened another screen (D-168), so the popup just closes.
Future<T?> showCategoryDialog<T>(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required Future<T> Function(String name, String? symbol) onSubmit,
  String initialName = '',
  String? initialSymbol,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.overlay,
    builder: (context) => _CategoryDialog<T>(
      title: title,
      confirmLabel: confirmLabel,
      onSubmit: onSubmit,
      initialName: initialName,
      initialSymbol: initialSymbol,
    ),
  );
}

class _CategoryDialog<T> extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final Future<T> Function(String name, String? symbol) onSubmit;
  final String initialName;
  final String? initialSymbol;

  const _CategoryDialog({
    required this.title,
    required this.confirmLabel,
    required this.onSubmit,
    required this.initialName,
    required this.initialSymbol,
  });

  @override
  State<_CategoryDialog<T>> createState() => _CategoryDialogState<T>();
}

class _CategoryDialogState<T> extends State<_CategoryDialog<T>> {
  late final TextEditingController _name = TextEditingController(text: widget.initialName);
  late String? _symbol = widget.initialSymbol;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _chooseEmoji() async {
    final emoji = await showEmojiPicker(context);
    if (emoji != null && mounted) setState(() => _symbol = emoji);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a category name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(name, _symbol);
      if (mounted) Navigator.of(context).pop(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code != null) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (e) {
      debugPrint('Category popup failed: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'The category could not be saved.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.ink, width: 2),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                if (_error != null) ErrorBox(_error!),
                const FieldLabel('Name'),
                TextField(
                  controller: _name,
                  autofocus: true,
                  enabled: !_busy,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [LengthLimitingTextInputFormatter(100)],
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(counterText: ''),
                ),
                const Hint('Must be different from every other category'),
                const SizedBox(height: 18),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Symbol', style: TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: ' (optional)', style: TextStyle(color: AppColors.ink2)),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        border: Border.all(color: AppColors.field, width: 1.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _symbol == null
                          ? Icon(Icons.emoji_emotions_outlined, color: AppColors.ink4)
                          : Text(_symbol!, style: const TextStyle(fontSize: 30)),
                    ),
                    SecondaryButton('Choose emoji', expand: false, onPressed: _busy ? null : _chooseEmoji),
                    SecondaryButton(
                      'Clear',
                      expand: false,
                      onPressed: _busy || _symbol == null ? null : () => setState(() => _symbol = null),
                    ),
                  ],
                ),
                const Hint('Shown with the category name on the dashboard and in lists'),
                const SizedBox(height: 20),
                // A Wrap, so on a narrow screen the buttons stack instead of overflowing
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SecondaryButton('Cancel', expand: false, onPressed: _busy ? null : () => Navigator.of(context).pop()),
                    PrimaryButton(widget.confirmLabel, expand: false, onPressed: _busy ? null : _submit),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
