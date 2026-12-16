import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/services/rewarded_video.dart';
import '../core/services/trip_api.dart';
import '../models/daily_stars.dart';
import '../providers/account_provider.dart';
import '../providers/shop_provider.dart';
import '../widgets/account_sheet.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_ui.dart';

const _gold = Color(0xFFFFD379);
const _focusOptions = {
  'PLAN': 'Plan a new wish',
  'STEP': 'Take one small step',
  'REFLECT': 'Look back at a memory',
};

class DailyStarsLink extends StatelessWidget {
  const DailyStarsLink({super.key, this.showReferral = false});
  final bool showReferral;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    void openStars() => Navigator.push(
        context, MaterialPageRoute(builder: (_) => const DailyStarsScreen()));
    final task = ListTile(
      leading: const CircleAvatar(
          backgroundColor: Color(0xFF394E41),
          child: Icon(Icons.star_rounded, color: _gold)),
      title: Text('Daily Stars',
          style: AppTypography.title(size: 17, context: context)),
      subtitle: Text(showReferral
          ? 'Check in and set today’s focus.'
          : 'Check in, set a focus or use a referral code.'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: openStars,
    );
    return Material(
      color: Color.lerp(colors.surface, colors.primary, .05),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: !showReferral
          ? task
          : Column(children: [
              task,
              Divider(
                  indent: 72,
                  endIndent: 18,
                  height: 1,
                  color: colors.primary.withValues(alpha: .16)),
              ListTile(
                leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF6DFC6),
                    child: Icon(Icons.confirmation_number_outlined,
                        color: Color(0xFF8C5325))),
                title: Text('Referral code',
                    style: AppTypography.title(size: 17, context: context)),
                subtitle: const Text('Enter a friend’s code or share yours.'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: openStars,
              ),
            ]),
    );
  }
}

class DailyStarsScreen extends StatelessWidget {
  const DailyStarsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final email = context.select<AccountProvider, String>((p) => p.email);
    return FtrScaffold(
      appBar: AppBar(title: const Text('Daily Stars')),
      body: _StarPage(key: ValueKey(email), signedIn: email.isNotEmpty),
    );
  }
}

class _StarPage extends StatefulWidget {
  const _StarPage({super.key, required this.signedIn});
  final bool signedIn;
  @override
  State<_StarPage> createState() => _StarPageState();
}

class _StarPageState extends State<_StarPage> with WidgetsBindingObserver {
  DailyStars? _data;
  bool _busy = false;
  String? _error;
  Timer? _reset;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.signedIn) _load();
  }

  @override
  void dispose() {
    _reset?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.signedIn) _load();
  }

  Future<void> _load([String? action, Map<String, dynamic>? body]) async {
    if (_busy || !widget.signedIn) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await context
          .read<AccountProvider>()
          .dailyStars(action: action, body: body);
      if (!mounted) return;
      final gain = data.stars - (_data?.stars ?? data.stars);
      setState(() => _data = data);
      final nextDay = DateTime.parse('${data.today}T00:00:00+07:00')
          .add(const Duration(days: 1));
      _reset?.cancel();
      final now = DateTime.now();
      final expiry = data.inviteExpiresAt;
      final refreshAt = data.canEnterCode &&
              expiry != null &&
              expiry.isAfter(now) &&
              expiry.isBefore(nextDay)
          ? expiry
          : nextDay;
      _reset = Timer(
          Duration(
              seconds: refreshAt
                      .difference(now)
                      .inSeconds
                      .clamp(refreshAt == nextDay ? 30 : 0, 86400) +
                  1),
          () => _load());
      if (action == 'invite') {
        AppToast.show(context,
            title: data.welcomeStars > 0
                ? 'Code accepted · +${data.welcomeStars} Stars'
                : 'Invitation accepted');
      } else if (action != null && gain > 0) {
        AppToast.show(context, title: '+$gain Stars', icon: Icons.star_rounded);
      }
    } catch (e) {
      if (!mounted) return;
      if (e is TripError && e.status == 404) {
        setState(() {
          _data = null;
          _error =
              'Daily Stars and referral codes are currently unavailable for LifePages.';
        });
        return;
      }
      final issue = e is TripError
          ? e.message
          : 'Could not load Daily Stars. Please try again later.';
      if (action != null) {
        AppToast.show(context, title: issue, icon: Icons.info_outline);
      } else {
        setState(() => _error = issue);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _focus() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
              child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text('What will you focus on today?',
                  style: AppTypography.title(size: 22, context: ctx))),
          for (final item in _focusOptions.entries)
            ListTile(
                title: Text(item.value),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () => Navigator.pop(ctx, item.key)),
          const SizedBox(height: 12),
        ],
      ))),
    );
    if (choice != null && mounted) await _load('focus', {'focus': choice});
  }

  Future<void> _invite() async {
    final code = await showDialog<String>(
        context: context, builder: (_) => const _InviteDialog());
    if (code != null && mounted) await _load('invite', {'code': code});
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final colors = Theme.of(context).colorScheme;
    final text = AppTypography.body(context: context);
    final canAccept = data != null && data.canEnterCode;
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            20, 10, 20, MediaQuery.paddingOf(context).bottom + 24),
        children: [
          Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: const Color(0xFF334D40)),
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.signedIn ? 'YOUR COLLECTION' : 'DAILY PRACTICE',
                        style: AppTypography.labelBold(color: _gold, size: 12)
                            .copyWith(letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Text(
                        data == null
                            ? (widget.signedIn ? '— Stars' : 'Collect Stars')
                            : '${NumberFormat.decimalPattern('en').format(data.stars)} Stars',
                        style:
                            AppTypography.title(size: 30, color: Colors.white)),
                    const SizedBox(height: 5),
                    Text(
                        data == null
                            ? 'Small steps for your wishes.'
                            : "${data.checkIns} ${data.checkIns == 1 ? 'check-in' : 'check-ins'}  ·  ${data.referrals} ${data.referrals == 1 ? 'referral' : 'referrals'}",
                        style:
                            AppTypography.body(color: const Color(0xFFE4EDDF))),
                  ])),
              const SizedBox(width: 8),
              const RotationTransition(
                  turns: AlwaysStoppedAnimation(.04),
                  child: Icon(Icons.stars_rounded, size: 65, color: _gold)),
            ]),
          ),
          if (_busy)
            const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2)),
          const SizedBox(height: 18),
          Text('Referral code',
              style: AppTypography.title(size: 21, context: context)),
          const SizedBox(height: 8),
          if (!widget.signedIn) ...[
            Text('Sign in to see your code or use a friend’s referral code.',
                style: text),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () => showAccountSheet(context),
                child: const Text('Sign in')),
          ],
          if (_error != null) ...[
            Text(_error!, style: text),
            OutlinedButton(
                onPressed: _busy ? null : () => _load(),
                child: const Text('Retry')),
          ],
          if (data != null) ...[
            if (canAccept) ...[
              OutlinedButton.icon(
                  onPressed: _busy ? null : _invite,
                  icon: const Icon(Icons.confirmation_number_outlined),
                  label: const Text('Enter a friend’s code')),
              const SizedBox(height: 4),
              if (data.splitReferral) ...[
                Text(
                    'Get ${data.welcomeStars} Stars now and ${data.completionStars} more after ${data.qualifyingDays} check-in days.',
                    style: text),
                const SizedBox(height: 4),
                Text(
                    data.inviteExpiresAt == null
                        ? 'Use one code within 24 hours of signing up.'
                        : 'Use one code within 24 hours of signing up. Ends ${MaterialLocalizations.of(context).formatShortMonthDay(data.inviteExpiresAt!)} at ${TimeOfDay.fromDateTime(data.inviteExpiresAt!).format(context)}.',
                    style: AppTypography.body(context: context, size: 13)),
              ] else
                Text('Enter it once, before your first check-in.', style: text),
              const SizedBox(height: 12),
            ],
            if (data.hasInviter) ...[
              Text(
                  data.checkIns < data.qualifyingDays
                      ? 'Invitation accepted  ·  ${data.checkIns} of ${data.qualifyingDays} days'
                      : 'Referral completed',
                  style: text),
              if (data.inviteCompletionStars > 0 &&
                  data.checkIns < data.qualifyingDays) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: data.checkIns / data.qualifyingDays,
                  semanticsLabel: 'Referral check-ins',
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Text(
                    'Earn ${data.inviteCompletionStars} more Stars on check-in day ${data.qualifyingDays}.',
                    style: text),
              ],
              const SizedBox(height: 10),
            ],
            if (!data.hasInviter && !canAccept) ...[
              Text(
                  data.splitReferral
                      ? 'Your 24-hour window to enter a friend’s code has ended.'
                      : 'You can only enter a friend’s code before your first check-in.',
                  style: text),
              const SizedBox(height: 10),
            ],
            Text('Your code', style: AppTypography.labelBold(context: context)),
            const SizedBox(height: 6),
            Material(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                    child: Row(children: [
                      Expanded(
                          child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(data.code,
                                      style: AppTypography.labelBold(
                                              size: 18, context: context)
                                          .copyWith(letterSpacing: 2))))),
                      if (data.checkIns == 0)
                        const Padding(
                            padding: EdgeInsets.all(12),
                            child: Icon(Icons.lock_outline_rounded,
                                semanticLabel: 'Sharing locked'))
                      else ...[
                        IconButton(
                            tooltip: 'Copy code',
                            icon: const Icon(Icons.copy_rounded),
                            onPressed: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: data.code));
                              if (context.mounted) {
                                AppToast.show(context, title: 'Code copied');
                              }
                            }),
                        Builder(
                            builder: (ctx) => IconButton(
                                tooltip: 'Share code',
                                icon: const Icon(Icons.ios_share_rounded),
                                onPressed: () {
                                  final box =
                                      ctx.findRenderObject()! as RenderBox;
                                  Share.share(
                                      data.splitReferral
                                          ? 'Join me on LifePages! Enter ${data.code} in More → Referral code within 24 hours of signing up to get ${data.welcomeStars} Stars.'
                                          : 'Join me on LifePages! Enter ${data.code} in More → Referral code before your first check-in.',
                                      sharePositionOrigin:
                                          box.localToGlobal(Offset.zero) &
                                              box.size);
                                })),
                      ],
                    ]))),
            const SizedBox(height: 6),
            Text(
                data.checkIns == 0
                    ? 'Check in once to activate your code and share it.'
                    : data.splitReferral && data.referralStart > 0
                        ? 'Earn ${data.referralStart} Stars when a friend uses your code and ${data.referralBonus - data.referralStart} more when they check in on ${data.qualifyingDays} different days.'
                        : 'Earn ${data.referralBonus} Stars when a friend uses your code and checks in on ${data.qualifyingDays} different days.',
                style: text),
            const SizedBox(height: 20),
            Text('Today',
                style: AppTypography.title(size: 22, context: context)),
            Text('Resets at midnight in Vietnam.', style: text),
            const SizedBox(height: 10),
            _Task(
                icon: Icons.calendar_today_outlined,
                title: 'Daily check-in',
                bonus: data.dailyBonus,
                done: data.checkedIn,
                action: 'Check in',
                tap: _busy ? null : () => _load('check-in')),
            const Divider(height: 1),
            _Task(
                icon: Icons.flag_outlined,
                title: _focusOptions[data.focus] ?? 'Set today’s focus',
                bonus: data.focusBonus,
                done: data.focus != null,
                action: 'Choose',
                tap: _busy ? null : _focus),
            if (data.history.isNotEmpty) ...[
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Recent Stars'),
                children: [
                  for (final row in data.history)
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(switch (row.kind) {
                          'CHECK_IN' => 'Daily check-in',
                          'FOCUS' => 'Daily focus',
                          'REFERRAL' => 'Friend completed check-ins',
                          'REFERRAL_START' => 'Friend used your code',
                          'INVITE_ACCEPTED' => 'Referral welcome bonus',
                          'INVITE_COMPLETE' => 'Referral check-ins completed',
                          _ => 'Star adjustment'
                        }),
                        subtitle: Text(MaterialLocalizations.of(context)
                            .formatMediumDate(row.time)),
                        trailing: Text(
                            '${row.stars > 0 ? '+' : ''}${row.stars} ★',
                            style: AppTypography.labelBold(context: context)))
                ],
              ),
            ],
          ],
          const _VideoReward(),
          if (defaultTargetPlatform == TargetPlatform.android)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('Rate LifePages on Google Play'),
                subtitle: const Text('Optional · no reward'),
                onTap: () async {
                  try {
                    if (await launchUrl(
                        Uri.https('play.google.com', '/store/apps/details',
                            {'id': 'com.LifePagesMNG.LifePages'}),
                        mode: LaunchMode.externalApplication)) {
                      return;
                    }
                  } catch (_) {}
                  if (context.mounted) {
                    AppToast.show(context, title: 'Could not open Google Play');
                  }
                }),
        ],
      ),
    );
  }
}

class _Task extends StatelessWidget {
  const _Task(
      {required this.icon,
      required this.title,
      required this.bonus,
      required this.done,
      required this.action,
      required this.tap});
  final IconData icon;
  final String title, action;
  final int bonus;
  final bool done;
  final VoidCallback? tap;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title:
            Text(title, style: AppTypography.title(size: 16, context: context)),
        subtitle: Text('+$bonus Stars'),
        trailing: done
            ? const Icon(Icons.check_circle_rounded, semanticLabel: 'Completed')
            : FilledButton(onPressed: tap, child: Text(action)),
      );
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  String code = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Enter a friend’s code'),
        content: TextField(
            autofocus: true,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: '10-character code'),
            onChanged: (value) =>
                setState(() => code = value.trim().toUpperCase())),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: RegExp(r'^[0-9A-F]{10}$').hasMatch(code)
                  ? () => Navigator.pop(context, code)
                  : null,
              child: const Text('Apply')),
        ],
      );
}

class _VideoReward extends StatefulWidget {
  const _VideoReward();
  @override
  State<_VideoReward> createState() => _VideoRewardState();
}

class _VideoRewardState extends State<_VideoReward> {
  bool _busy = false;
  Future<void> _watch(ShopProvider shop) async {
    setState(() => _busy = true);
    var shown = false;
    try {
      shown = await RewardedVideo.show(
        canShow: () =>
            mounted &&
            ModalRoute.of(context)?.isCurrent == true &&
            shop.videosToday < ShopProvider.videoLimit,
        earn: shop.creditRewardedVideo,
      );
    } catch (_) {
      shown = false;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (!shown) {
          AppToast.show(context,
              title: 'No video available. Please try again later.');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    if (!RewardedVideo.supported || shop.hasRemoveAds) {
      return const SizedBox.shrink();
    }
    final left = ShopProvider.videoLimit - shop.videosToday;
    return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Shop coins',
                style: AppTypography.title(size: 20, context: context)),
            const SizedBox(height: 6),
            Text(
                'Finish a video for ${ShopProvider.videoBonus} coins to use in the shop. $left of ${ShopProvider.videoLimit} videos left today.',
                style: AppTypography.body(context: context)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
                icon: const Icon(Icons.play_circle_outline_rounded),
                onPressed: _busy || left <= 0 ? null : () => _watch(shop),
                label: Text(_busy
                    ? 'Loading…'
                    : left == 0
                        ? 'Done for today'
                        : kDebugMode
                            ? 'Watch test ad'
                            : 'Watch ad')),
          ],
        ));
  }
}
