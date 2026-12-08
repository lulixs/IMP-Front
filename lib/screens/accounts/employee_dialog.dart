import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_exception.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// The name and PIN popup (wireframe 10b), used by "Add employee" and by Edit.
///
/// It doesn't talk to the server. [onSubmit] gets the trimmed name and the PIN (null when none was typed) and
/// sends them. The app checks what it can first, so these never reach the server: a blank name, a PIN that isn't
/// 6 digits, and a Confirm PIN that doesn't match. While [onSubmit] runs the buttons wait. If it throws an
/// [ApiException] the popup stays open, shows the server's sentence above the form, and keeps what was typed,
/// so a name that is taken can be changed on the spot. When [onSubmit] returns, the popup closes with its result.
///
/// [pinRequired] is true when adding. When editing it is false: both PIN fields blank means "keep the current PIN".
///
/// An ApiException with a code means ApiClient already opened another screen (D-168), so the popup just closes.
Future<T?> showEmployeeDialog<T>(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required bool pinRequired,
  required Future<T> Function(String name, String? pin) onSubmit,
  String initialName = '',
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.overlay,
    builder: (context) => _EmployeeDialog<T>(
      title: title,
      confirmLabel: confirmLabel,
      pinRequired: pinRequired,
      onSubmit: onSubmit,
      initialName: initialName,
    ),
  );
}

class _EmployeeDialog<T> extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final bool pinRequired;
  final Future<T> Function(String name, String? pin) onSubmit;
  final String initialName;

  const _EmployeeDialog({
    required this.title,
    required this.confirmLabel,
    required this.pinRequired,
    required this.onSubmit,
    required this.initialName,
  });

  @override
  State<_EmployeeDialog<T>> createState() => _EmployeeDialogState<T>();
}

class _EmployeeDialogState<T> extends State<_EmployeeDialog<T>> {
  late final TextEditingController _name = TextEditingController(text: widget.initialName);
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // The sentence for the first thing wrong with the form, or null when it is fine to send
  String? _problem(String name, String pin, String confirm) {
    if (name.isEmpty) return 'Enter an employee name.';
    final typedAPin = pin.isNotEmpty || confirm.isNotEmpty;
    if (widget.pinRequired || typedAPin) {
      // Two different PINs are a mismatch, whatever their length. Otherwise a PIN that isn't 6 digits is the problem.
      if (pin.length != 6) {
        if (confirm.isNotEmpty && pin != confirm) return "The PINs don't match.";
        return 'Enter a 6-digit PIN.';
      }
      if (pin != confirm) return "The PINs don't match.";
    }
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    final pin = _pin.text;
    final problem = _problem(name, pin, _confirm.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(name, pin.isEmpty ? null : pin);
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
      debugPrint('Employee popup failed: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'The employee could not be saved.';
      });
    }
  }

  // A PIN box: dots, digits only, at most 6
  Widget _pinField(TextEditingController controller, {TextInputAction action = TextInputAction.next}) {
    return TextField(
      controller: controller,
      enabled: !_busy,
      obscureText: true,
      keyboardType: TextInputType.number,
      textInputAction: action,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      onSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
      decoration: const InputDecoration(counterText: ''),
    );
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
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(100)],
                  decoration: const InputDecoration(counterText: ''),
                ),
                const Hint('Shown in the sign-in dropdown'),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FieldLabel(widget.pinRequired ? '6-digit PIN' : 'New 6-digit PIN (optional)'),
                          _pinField(_pin),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FieldLabel(widget.pinRequired ? 'Confirm PIN' : 'Confirm new PIN'),
                          _pinField(_confirm, action: TextInputAction.done),
                        ],
                      ),
                    ),
                  ],
                ),
                if (!widget.pinRequired)
                  const Hint('Leave both blank to keep the current PIN. A new PIN signs the employee out of every tablet.'),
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
