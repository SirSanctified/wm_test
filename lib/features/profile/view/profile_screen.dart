import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../core/bloc/settings_cubit.dart';
import '../../../core/models/kyc/kyc_models.dart';
import '../../kyc/bloc/identity_cubit.dart';
import '../../kyc/kyc_flow.dart';

/// Profile: where identity lives once it's done (Home drops its tile after
/// verification), the light or dark switch, and the component library.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Profile',
          style: WmType.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              WmSize.lg,
              WmSize.xs,
              WmSize.lg,
              WmSize.lg,
            ),
            children: [
              const WmSection(
                title: 'Account',
                child: WmRowGroup(children: [_IdentityRow()]),
              ),
              const SizedBox(height: WmSize.lg),
              const WmSection(
                title: 'Appearance',
                child: WmRowGroup(children: [_DarkModeRow()]),
              ),
              const SizedBox(height: WmSize.lg),
              WmSection(
                title: 'Design',
                child: WmRowGroup(
                  children: [
                    WmLinkRow(
                      label: 'Component library',
                      subtitle: 'Every wm_ui colour and component, live',
                      // Inside the tab, so the bar stays.
                      onTap: () =>
                          Navigator.of(context).push(WmGallery.route()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row: the status, and the way in when there's something to do.
class _IdentityRow extends StatelessWidget {
  const _IdentityRow();

  @override
  Widget build(BuildContext context) {
    final status = context.select((IdentityCubit cubit) => cubit.state);
    final (label, detail, tone) = switch (status) {
      IdentityStatus.notStarted => (
        'Not started',
        'Needed before you can send money',
        WmTone.warning,
      ),
      IdentityStatus.inReview => (
        'In review',
        'Usually under an hour',
        WmTone.neutral,
      ),
      IdentityStatus.verified => (
        'Verified',
        'ID and liveness check done',
        WmTone.success,
      ),
      IdentityStatus.rejected => (
        'Not accepted',
        'Tap to try again',
        WmTone.error,
      ),
    };
    final canStart =
        status == IdentityStatus.notStarted ||
        status == IdentityStatus.rejected;

    return WmLinkRow(
      label: 'Identity',
      subtitle: detail,
      trailing: WmStatusPill(label: label, tone: tone),
      onTap: canStart
          ? () => unawaited(
              Navigator.of(
                context,
                rootNavigator: true,
              ).push(KycFlow.route(entry: KycEntry.home)),
            )
          : null,
    );
  }
}

/// On means dark. Until it's switched, the app follows the phone, and the
/// switch shows whichever theme that gives.
class _DarkModeRow extends StatelessWidget {
  const _DarkModeRow();

  @override
  Widget build(BuildContext context) {
    final mode = context.select((SettingsCubit cubit) => cubit.state.themeMode);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return WmSwitchRow(
      label: 'Dark mode',
      subtitle: mode == ThemeMode.system ? 'Following your phone' : null,
      value: dark,
      onChanged: (on) => context.read<SettingsCubit>().setThemeMode(
        on ? ThemeMode.dark : ThemeMode.light,
      ),
    );
  }
}
