import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

/// Back button and progress bars, shared by every sign-up step.
/// Swap OtpPage's _Header for `OnboardingHeader(step: 2)`.
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({required this.step, this.showBack = true, super.key});

  static const int totalSteps = 4;

  final int step;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: WmSize.xs,
      children: [
        // An empty 48 dp gap keeps the bars in the same place without a back button.
        if (showBack) const BackButton(),

        Expanded(
          child: ExcludeSemantics(
            child: WmStepIndicator(total: totalSteps, current: step),
          ),
        ),
      ],
    );
  }
}

/// "Step 3 of 4": the text a screen reader hears instead of the bars.
class OnboardingStepLabel extends StatelessWidget {
  const OnboardingStepLabel({required this.step, super.key});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Step $step of ${OnboardingHeader.totalSteps}',
      style: WmType.body.copyWith(
        fontWeight: FontWeight.w800,
        color: WmTokens.of(context).primary,
      ),
    );
  }
}
