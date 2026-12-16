import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/kyc/kyc_repository.dart';
import '../../core/models/kyc/photo_vault.dart';
import '../../services/camera_service.dart';
import '../../services/permission_service.dart';

import 'view/kyc_intro_screen.dart';
import 'bloc/kyc_flow_cubit.dart';
import 'bloc/kyc_flow_state.dart';
import 'bloc/camera_permission_cubit.dart';

export 'bloc/kyc_flow_state.dart' show KycEntry;

/// How the flow ended. Returned to whoever opened it.
enum KycOutcome { submitted, cancelled, failed }

/// The identity check. From outside it's one route; inside, its own
/// Navigator holds the steps, and the flow cubit sits above that Navigator
/// so every step shares it.
///
/// Open it on the app's Navigator so it covers the tab bar:
/// `Navigator.of(context, rootNavigator: true).push(KycFlow.route(entry: ...))`
class KycFlow extends StatefulWidget {
  const KycFlow({required this.entry, super.key});

  final KycEntry entry;

  static Route<KycOutcome> route({required KycEntry entry}) {
    return MaterialPageRoute<KycOutcome>(builder: (_) => KycFlow(entry: entry));
  }

  @override
  State<KycFlow> createState() => _KycFlowState();
}

class _KycFlowState extends State<KycFlow> {
  // A GlobalKey must survive rebuilds, so it lives in State, not build().
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final RouteObserver<ModalRoute<void>> kycRouteObserver =
      RouteObserver<ModalRoute<void>>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => KycFlowCubit(
            entry: widget.entry,
            kyc: context.read<KycRepository>(),
            vault: context.read<PhotoVault>(),
            uploadsAreCopies:
                defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS,
          ),
        ),
        BlocProvider(
          create: (context) => CameraPermissionCubit(
            permissions: context.read<PermissionService>(),
            cameras: context.read<CameraService>(),
          ),
        ),
      ],
      child: NavigatorPopHandler<Object?>(
        // System Back pops a step inside the flow first. On the first step,
        // the app's Navigator pops the whole flow.
        onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
        child: Navigator(
          key: _navigatorKey,
          observers: [kycRouteObserver],
          onGenerateInitialRoutes: (navigator, initialRoute) => [
            MaterialPageRoute<void>(builder: (_) => const KycIntroPage()),
          ],
        ),
      ),
    );
  }
}

/// Leaves the whole flow from any step, returning [outcome] to whoever
/// opened it. Inside the flow, Navigator.of(context) is the flow's own
/// Navigator; this uses the app's.
void leaveKycFlow(BuildContext context, KycOutcome outcome) {
  Navigator.of(context, rootNavigator: true).pop(outcome);
}

/// Asks before leaving, deletes the photos if the person agrees, then
/// leaves. For the close button and Back on steps that hold photos.
Future<void> confirmLeaveKycFlow(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Leave verification?'),
      content: const Text('Your photos will be deleted from this phone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Stay'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Leave'),
        ),
      ],
    ),
  );
  if (leave != true || !context.mounted) return;
  await context.read<KycFlowCubit>().cancel();
  if (context.mounted) leaveKycFlow(context, KycOutcome.cancelled);
}
