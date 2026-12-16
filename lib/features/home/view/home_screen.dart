import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_test/core/bloc/home/home_cubit.dart';
import 'package:wm_test/core/bloc/settings_cubit.dart';
import 'package:wm_test/core/models/activity/transaction_repository.dart';
import 'package:wm_test/core/models/format/formats.dart';
import 'package:wm_test/core/models/kyc/kyc_models.dart';
import 'package:wm_test/core/models/wallet/wallet.dart';
import 'package:wm_test/core/models/wallet/wallet_repository.dart';
import 'package:wm_test/core/ui/app_tabs.dart';
import 'package:wm_test/features/activity/activity.dart';
import 'package:wm_test/features/card/bloc/card_cubit.dart';
import 'package:wm_test/features/card/view/card_page.dart';
import 'package:wm_test/features/kyc/bloc/identity_cubit.dart';
import 'package:wm_test/features/kyc/kyc_flow.dart';
import 'package:wm_ui/wm_ui.dart';

/// The radius the designs use for tiles and quick-action squares.
const double _tileRadius = 18;

/// Home: the balance, quick actions, the identity tile (until verified),
/// the card tile, and the newest transactions.
///
/// It lives in the Home tab, which the shell keeps alive, so the cubit is
/// created once and survives tab switches.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HomeCubit(
        wallets: context.read<WalletRepository>(),
        transactions: context.read<TransactionRepository>(),
      )..load(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (previous, current) =>
          current.refreshFailures > previous.refreshFailures,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Couldn’t refresh. You’re seeing the last update.'),
            ),
          );
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          // .adaptive: Material's spinner on Android, Cupertino's on iOS.
          child: RefreshIndicator.adaptive(
            onRefresh: () => context.read<HomeCubit>().refresh(),
            child: BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) => switch (state.status) {
                HomeStatus.loading => const _Skeleton(),
                HomeStatus.failed => const _Failed(),
                HomeStatus.loaded => _Loaded(
                  wallet: state.wallet!,
                  recent: state.recent,
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The scroll view every state uses. Always scrollable, so pull to refresh
/// works even when the content is shorter than the screen.
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        WmSize.screen,
        WmSize.sm,
        WmSize.screen,
        WmSize.lg,
      ),
      children: children,
    );
  }
}

// ---------------------------------------------------------------------------
// Loaded

class _Loaded extends StatelessWidget {
  const _Loaded({required this.wallet, required this.recent});

  final Wallet wallet;
  final List<TransactionRow> recent;

  @override
  Widget build(BuildContext context) {
    final summary = <Widget>[
      _BalanceCard(wallet: wallet),
      const SizedBox(height: WmSize.md),
      const SizedBox(height: WmSize.md),
      _StatusTiles(cardLast4: wallet.cardLast4),
    ];
    final activity = _RecentActivity(rows: recent);

    // From 600 dp (a tablet, or a phone in landscape) the money and the
    // activity sit side by side; below that, one column.

    return _Page(
      children: [
        _Header(wallet: wallet),
        const SizedBox(height: WmSize.md),
        ...[...summary, const SizedBox(height: WmSize.md), activity],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  /// Without a [wallet] (the error page), only the greeting shows.
  const _Header({this.wallet});

  final Wallet? wallet;

  static String _greeting(DateTime now) => switch (now.hour) {
    < 12 => 'Good morning',
    < 18 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final wallet = this.wallet;

    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.primaryTint,
              shape: BoxShape.circle,
            ),
            child: wallet == null
                ? Icon(
                    Icons.person_outline,
                    size: 22,
                    color: tokens.onPrimaryTint,
                  )
                : Text(
                    wallet.initials,
                    textScaler: TextScaler.noScaling,
                    style: WmType.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.onPrimaryTint,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: WmSize.sm),
        Expanded(
          // One heading, read as "Good morning, Tendai".
          child: MergeSemantics(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _greeting(DateTime.now()),
                    style: WmType.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.text,
                    ),
                  ),
                  if (wallet != null)
                    Text(
                      wallet.holderFirstName,
                      style: WmType.title.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {},
          style: IconButton.styleFrom(
            fixedSize: const Size.square(44),
            backgroundColor: tokens.surface,
            shape: CircleBorder(side: BorderSide(color: tokens.line)),
          ),
          icon: Icon(
            Icons.notifications_none_rounded,
            size: 20,
            color: tokens.text,
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    // select: this card rebuilds when hideBalance changes, not when the
    // theme mode does.
    final hidden = context.select(
      (SettingsCubit cubit) => cubit.state.hideBalance,
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.brand,
        borderRadius: BorderRadius.circular(WmRadius.card),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -18,
            child: ExcludeSemantics(
              child: CustomPaint(size: const Size(250, 150)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              WmSize.screen,
              18,
              WmSize.screen,
              18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'USD balance',
                      style: WmType.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.onBrandMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Scales down rather than wrapping at large text sizes: a
                // balance split over two lines is harder to read.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: WmMotion.of(context),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      hidden ? r'$••••••' : Formats.usd(wallet.balanceCents),
                      key: ValueKey(hidden),
                      semanticsLabel: hidden ? 'Balance hidden' : null,
                      style: WmType.display.copyWith(color: tokens.onBrand),
                    ),
                  ),
                ),
                // No rate line: the wallet holds dollars and sends dollars,
                // so there's nothing to convert.
                const SizedBox(height: WmSize.sm),
              ],
            ),
          ),
          // Centred on the "USD balance" line, and 44 dp, so it's easy to hit.
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              tooltip: hidden ? 'Show balance' : 'Hide balance',
              onPressed: context.read<SettingsCubit>().toggleHideBalance,
              style: IconButton.styleFrom(fixedSize: const Size.square(44)),
              icon: Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: tokens.onBrandMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTiles extends StatelessWidget {
  const _StatusTiles({required this.cardLast4});

  final String cardLast4;

  @override
  Widget build(BuildContext context) {
    final verified = context.select(
      (IdentityCubit cubit) => cubit.state == IdentityStatus.verified,
    );
    // Once verified there's nothing left to do about identity, so the tile
    // goes and Profile shows the status as a row.
    if (verified) return _CardTile(last4: cardLast4);

    // IntrinsicHeight + stretch: both tiles take the taller one's height
    // when a label wraps at large text sizes.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: _IdentityTile()),
          const SizedBox(width: 10),
          Expanded(child: _CardTile(last4: cardLast4)),
        ],
      ),
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final status = context.select((IdentityCubit cubit) => cubit.state);

    final (label, detail, tone) = switch (status) {
      IdentityStatus.notStarted => (
        'Not started',
        'Needed before sending',
        WmTone.warning,
      ),
      IdentityStatus.inReview => (
        'In review',
        'Usually under an hour',
        WmTone.neutral,
      ),
      IdentityStatus.verified => (
        'Verified',
        'ID and liveness done',
        WmTone.success,
      ),
      IdentityStatus.rejected => (
        'Not accepted',
        'Tap to try again',
        WmTone.error,
      ),
    };
    final VoidCallback? onTap = switch (status) {
      IdentityStatus.notStarted ||
      IdentityStatus.rejected => () => _startVerification(context),
      // Not shown once verified (see _StatusTiles).
      IdentityStatus.verified => null,
      IdentityStatus.inReview => null,
    };

    return _Tile(
      onTap: onTap,
      semanticsLabel: 'Identity, $label. $detail',
      leading: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: tokens.primaryTint,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.verified_user_outlined,
          size: 16,
          color: tokens.primaryText,
        ),
      ),
      pill: WmStatusPill(label: label, tone: tone),
      title: 'Identity',
      detail: detail,
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.last4});

  final String last4;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    // A record, so the tile rebuilds only when one of the three changes.
    final (ready, status, frozen) = context.select(
      (CardCubit cubit) => (
        cubit.state.load == CardLoad.ready,
        cubit.state.walletStatus,
        cubit.state.card?.frozen ?? false,
      ),
    );

    return _Tile(
      // Card left the tab bar for Send, so it opens inside the Home tab.
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const CardPage())),
      semanticsLabel: [
        'Wiremit Visa card ending $last4',
        if (frozen) 'frozen' else if (ready) 'active',
      ].join('. '),
      // A small copy of the card face: the brand colour in both themes, with
      // the amber chip greyed while frozen.
      leading: Container(
        width: 36,
        height: 24,
        decoration: BoxDecoration(
          color: tokens.brand,
          borderRadius: BorderRadius.circular(5),
        ),
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.only(left: 5, bottom: 5),
        child: Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: frozen ? tokens.onBrandMuted : tokens.warning,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
      pill: switch ((ready, frozen)) {
        (false, _) => const SizedBox.shrink(),
        (true, true) => const WmStatusPill(
          label: 'Frozen',
          tone: WmTone.neutral,
        ),
        (true, false) => const WmStatusPill(
          label: 'Active',
          tone: WmTone.success,
        ),
      },
      title: 'Wiremit Visa',
      detail: frozen ? 'Frozen · •• $last4' : 'Debit •• $last4',
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.leading,
    required this.pill,
    required this.title,
    required this.detail,
    required this.semanticsLabel,
    this.onTap,
  });

  final Widget leading;
  final Widget pill;
  final String title;
  final String detail;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final content = Padding(
      padding: const EdgeInsets.all(WmSize.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              leading,
              const SizedBox(width: 6),
              Expanded(
                child: Align(alignment: Alignment.centerRight, child: pill),
              ),
            ],
          ),
          const SizedBox(height: WmSize.xs),
          Text(title, style: WmType.body.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            detail,
            style: WmType.caption.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticsLabel,
      child: Material(
        color: tokens.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_tileRadius),
          side: BorderSide(color: tokens.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: ExcludeSemantics(child: content),
        ),
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.rows});

  final List<TransactionRow> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Recent activity',
                  style: WmType.title.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            TextButton(
              onPressed: () => AppTabs.go(context, AppTab.activity),
              child: const Text('See all', semanticsLabel: 'See all activity'),
            ),
          ],
        ),
        const SizedBox(height: WmSize.xxs),
        // A Material, not a DecoratedBox: the rows' ripples are painted on
        // the nearest Material, and a coloured box would hide them.
        Material(
          color: tokens.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WmRadius.card),
            side: BorderSide(color: tokens.line),
          ),
          child: rows.isEmpty
              ? const _NoActivity()
              : Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                          color: tokens.line,
                        ),
                      TransactionTile(
                        row: rows[i],
                        // Inside the tap area, so the ripple fills the row.
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        onTap: () {},
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _NoActivity extends StatelessWidget {
  const _NoActivity();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: WmSize.screen,
      ),
      child: Column(
        children: [
          Text(
            'No activity yet',
            style: WmType.body.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WmSize.xxs),
          Text(
            'Money you send or add shows up here.',
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading and failed

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    // Bars on the page use `skeleton`; bars inside white cards use
    // `disabledFill`; bars on the dark balance block are a shade deeper.
    final onBlock = Color.alphaBlend(
      tokens.text.withValues(alpha: 0.06),
      tokens.skeleton,
    );

    Widget bar(double width, double height, {Color? color, double? radius}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color ?? tokens.skeleton,
            borderRadius: BorderRadius.circular(radius ?? height / 2),
          ),
        );

    BoxDecoration card(double radius) => BoxDecoration(
      color: tokens.surface,
      border: Border.all(color: tokens.line),
      borderRadius: BorderRadius.circular(radius),
    );

    Widget tile(double leadWidth, double leadHeight) => Container(
      height: 100,
      padding: const EdgeInsets.all(WmSize.sm),
      decoration: card(_tileRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              bar(leadWidth, leadHeight, color: tokens.disabledFill, radius: 6),
              bar(64, 20, color: tokens.disabledFill),
            ],
          ),
          bar(84, 12, color: tokens.disabledFill),
        ],
      ),
    );

    Widget row() => SizedBox(
      height: 63,
      child: Row(
        children: [
          bar(40, 40, color: tokens.disabledFill),
          const SizedBox(width: WmSize.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(140, 12, color: tokens.disabledFill),
                const SizedBox(height: WmSize.xs),
                bar(96, 10, color: tokens.disabledFill),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bar(64, 12, color: tokens.disabledFill),
              const SizedBox(height: WmSize.xs),
              bar(56, 18, color: tokens.disabledFill),
            ],
          ),
        ],
      ),
    );

    return _Page(
      children: [
        // One announcement for the whole skeleton; the bars themselves are
        // hidden from screen readers.
        Semantics(
          container: true,
          liveRegion: true,
          label: 'Loading your dashboard',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    bar(44, 44),
                    const SizedBox(width: WmSize.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(72, 10),
                        const SizedBox(height: WmSize.xs),
                        bar(104, 16),
                      ],
                    ),
                    const Spacer(),
                    bar(44, 44),
                  ],
                ),
                const SizedBox(height: WmSize.md),
                Container(
                  height: 176,
                  padding: const EdgeInsets.all(WmSize.screen),
                  decoration: BoxDecoration(
                    color: tokens.skeleton,
                    borderRadius: BorderRadius.circular(WmRadius.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      bar(92, 12, color: onBlock),
                      bar(196, 38, color: onBlock, radius: 10),
                      bar(150, 12, color: onBlock),
                      bar(140, 26, color: onBlock),
                    ],
                  ),
                ),
                const SizedBox(height: WmSize.md),
                Row(
                  children: [
                    for (final width in const [44.0, 56.0, 56.0, 52.0])
                      Expanded(
                        child: Column(
                          children: [
                            bar(52, 52, radius: _tileRadius),
                            const SizedBox(height: 10),
                            bar(width, 10),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: WmSize.md),
                Row(
                  children: [
                    Expanded(child: tile(28, 28)),
                    const SizedBox(width: 10),
                    Expanded(child: tile(36, 24)),
                  ],
                ),
                const SizedBox(height: WmSize.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [bar(130, 16), bar(48, 12)],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: card(WmRadius.card),
                  child: Column(
                    children: [
                      row(),
                      Divider(height: 1, color: tokens.line),
                      row(),
                      Divider(height: 1, color: tokens.line),
                      row(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return _Page(
      children: [
        const _Header(),
        const SizedBox(height: 64),
        Container(
          padding: const EdgeInsets.fromLTRB(
            WmSize.screen,
            28,
            WmSize.screen,
            WmSize.lg,
          ),
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.line),
            borderRadius: BorderRadius.circular(WmRadius.card),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: tokens.errorTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 28,
                  color: tokens.errorText,
                ),
              ),
              const SizedBox(height: WmSize.md),
              // liveRegion: a screen reader announces the failure as soon
              // as it replaces the skeleton.
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  'We couldn’t load your dashboard',
                  textAlign: TextAlign.center,
                  style: WmType.title.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(height: WmSize.xs),
              Text(
                'Check your connection and try again. Your money is safe, and '
                'nothing in your account has changed.',
                textAlign: TextAlign.center,
                style: WmType.body.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: WmSize.screen),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.read<HomeCubit>().load(),
                  child: const Text('Try again'),
                ),
              ),
              const SizedBox(height: WmSize.sm),
              Text(
                'Pulling down to refresh works too.',
                textAlign: TextAlign.center,
                style: WmType.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.text,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void _startVerification(BuildContext context) {
  unawaited(
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(KycFlow.route(entry: KycEntry.home)),
  );
}
