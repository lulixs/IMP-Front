import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/common.dart';

/// The frame shared by the first-time setup steps (wireframes 01c to 01e, plus
/// Confirmation): a large logo, the title, the list of steps, and a card for the
/// step's form, all in the dark signed-out colors.
class SetupLayout extends StatelessWidget {
  static const steps = ['Master', 'Device', 'Employee', 'Confirm'];

  final int step; // 1 to steps.length
  final Widget child;

  const SetupLayout({super.key, required this.step, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
            child: Column(
              children: [
                const Logo(width: 480, heightShare: 0.255),
                const SizedBox(height: 24),
                const Text('Set up RIFT', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 22,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 1; i <= steps.length; i++)
                      Text(
                        '$i. ${steps[i - 1]}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: i == step ? AppColors.ink : AppColors.ink2,
                          fontWeight: i == step ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 26),
                Container(
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Back and Next side by side, for every setup step after the first. Back returns
/// to the previous step, which still has its fields filled in.
class SetupButtons extends StatelessWidget {
  final String nextLabel;
  final VoidCallback? onNext;

  const SetupButtons({super.key, this.nextLabel = 'Next', required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: SecondaryButton('Back', onPressed: () => Navigator.of(context).pop())),
        const SizedBox(width: 12),
        Expanded(child: PrimaryButton(nextLabel, onPressed: onNext)),
      ],
    );
  }
}
