import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/navigation/app_navigator.dart';
import '../models/wish.dart';
import '../providers/wish_provider.dart';
import '../widgets/account_sheet.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_ui.dart';
import '../widgets/coin_balance_chip.dart';
import '../widgets/life_nav.dart';
import '../widgets/wish_widgets.dart';
import 'daily_stars_screen.dart';
import 'plan_screen.dart';
import 'memory_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _tab = 1;
  WishLane _lane = WishLane.someday;

  @override
  void initState() {
    super.initState();
    AppTabs.tabIndex.value = _tab;
    AppTabs.tabIndex.addListener(_syncTab);
  }

  @override
  void dispose() {
    AppTabs.tabIndex.removeListener(_syncTab);
    super.dispose();
  }

  void _syncTab() {
    if (!mounted) return;
    setState(() => _tab = AppTabs.tabIndex.value.clamp(0, 3));
  }

  void _selectTab(int index) {
    AppTabs.tabIndex.value = index;
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    return FtrScaffold(
      extendBody: false,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            _HomeTab(onOpenBoard: () => _selectTab(1), onAdd: () => _addWish(context)),
            _BoardTab(lane: _lane, onLane: (lane) => setState(() => _lane = lane), onAdd: () => _addWish(context)),
            const _JournalTab(),
            const _MoreTab(),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBannerSlot(),
          LifeBottomNav(index: _tab, onTap: _selectTab),
        ],
      ),
    );
  }

  Future<void> _addWish(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _AddWishSheet(),
    );
    if (added == true && context.mounted) {
      setState(() {
        _selectTab(1);
        _lane = WishLane.someday;
      });
    }
  }
}

class _HomeTab extends StatelessWidget {
  final VoidCallback onOpenBoard;
  final VoidCallback onAdd;

  const _HomeTab({required this.onOpenBoard, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final wishes = context.watch<WishProvider>();
    final month = wishes.lane(WishLane.month);
    final next = month.expand((wish) => wish.steps.where((step) => !step.done).map((step) => (wish, step))).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        const Row(
          children: [
            Expanded(child: _Wordmark()),
            CoinBalanceChip(variant: CoinChipVariant.header),
          ],
        ),
        const SizedBox(height: 18),
        Text(AppStrings.t(context, 'homeHello'), style: AppTypography.title(size: 26, context: context)),
        const SizedBox(height: 6),
        Text(AppStrings.t(context, 'homeHint'), style: AppTypography.body(context: context)),
        const SizedBox(height: 12),
        const DailyStarsLink(),
        if (wishes.reviewDue) ...[
          const SizedBox(height: 16),
          Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.t(context, 'reviewTitle'), style: AppTypography.title(size: 18, context: context)),
                  const SizedBox(height: 4),
                  Text(AppStrings.t(context, 'reviewBody'), style: AppTypography.body(context: context)),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => context.read<WishProvider>().markReviewed(),
                    child: Text(AppStrings.t(context, 'reviewDone')),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Text(AppStrings.t(context, 'thisMonth'), style: AppTypography.title(size: 18, context: context)),
            const Spacer(),
            TextButton(onPressed: onOpenBoard, child: Text(AppStrings.t(context, 'seeAll'))),
          ],
        ),
        if (month.isEmpty)
          Text(AppStrings.t(context, 'thisMonthEmpty'), style: AppTypography.body(context: context))
        else
          SizedBox(
            height: 248,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: month.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, index) => SizedBox(
                width: 168,
                child: WishTile(
                  wish: month[index],
                  onFavorite: () => context.read<WishProvider>().toggleFavorite(month[index].id),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlanScreen(wishId: month[index].id))),
                ),
              ),
            ),
          ),
        if (next.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(AppStrings.t(context, 'nextStep'), style: AppTypography.title(size: 16, context: context)),
          const SizedBox(height: 4),
          Text('${next.first.$1.title}: ${next.first.$2.text}', style: AppTypography.body(context: context)),
        ],
        const SizedBox(height: 20),
        _AddButton(onPressed: onAdd),
      ],
    );
  }
}

class _BoardTab extends StatelessWidget {
  final WishLane lane;
  final ValueChanged<WishLane> onLane;
  final VoidCallback onAdd;

  const _BoardTab({required this.lane, required this.onLane, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<WishProvider>().lane(lane);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(AppStrings.t(context, 'myWishes'), style: AppTypography.title(size: 32, context: context).copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.32),
                    child: const AccountButton(),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.t(context, 'myWishesHint'),
                style: AppTypography.body(size: 14, context: context).copyWith(fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  _LaneChip(label: AppStrings.t(context, 'laneSomeday'), selected: lane == WishLane.someday, onTap: () => onLane(WishLane.someday)),
                  const SizedBox(width: 8),
                  _LaneChip(label: AppStrings.t(context, 'laneMonth'), selected: lane == WishLane.month, onTap: () => onLane(WishLane.month)),
                  const SizedBox(width: 8),
                  _LaneChip(label: AppStrings.t(context, 'laneDone'), selected: lane == WishLane.done, onTap: () => onLane(WishLane.done)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Stack(
            children: [
              items.isEmpty
                  ? Center(child: Text(AppStrings.t(context, 'laneEmpty'), style: AppTypography.body(context: context)))
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 72),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final wish = items[index];
                        return WishTile(
                          wish: wish,
                          expandPhoto: true,
                          onFavorite: () => context.read<WishProvider>().toggleFavorite(wish.id),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => wish.lane == WishLane.done ? MemoryScreen(wishId: wish.id) : PlanScreen(wishId: wish.id),
                            ),
                          ),
                        );
                      },
                    ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 8,
                child: _AddButton(onPressed: onAdd),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JournalTab extends StatelessWidget {
  const _JournalTab();

  @override
  Widget build(BuildContext context) {
    final done = context.watch<WishProvider>().lane(WishLane.done);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(AppStrings.t(context, 'journal'), style: AppTypography.title(size: 28, context: context)),
        const SizedBox(height: 4),
        Text(AppStrings.t(context, 'journalHint'), style: AppTypography.body(context: context)),
        const SizedBox(height: 16),
        if (done.isEmpty)
          Text(AppStrings.t(context, 'journalEmpty'), style: AppTypography.body(context: context))
        else
          for (final wish in done)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WishTile(
                wish: wish,
                onFavorite: () => context.read<WishProvider>().toggleFavorite(wish.id),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemoryScreen(wishId: wish.id))),
              ),
            ),
      ],
    );
  }
}

class _MoreTab extends StatelessWidget {
  const _MoreTab();

  @override
  Widget build(BuildContext context) {
    final wishes = context.watch<WishProvider>();
    final days = [
      (DateTime.monday, 'Monday'),
      (DateTime.tuesday, 'Tuesday'),
      (DateTime.wednesday, 'Wednesday'),
      (DateTime.thursday, 'Thursday'),
      (DateTime.friday, 'Friday'),
      (DateTime.saturday, 'Saturday'),
      (DateTime.sunday, 'Sunday'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            Expanded(child: Text(AppStrings.t(context, 'tabMore'), style: AppTypography.title(size: 28, context: context))),
            const Flexible(child: AccountButton()),
          ],
        ),
        const SizedBox(height: 12),
        const DailyStarsLink(),
        ListTile(
          leading: const Icon(Icons.confirmation_number_outlined),
          title: Text('Referral code', style: AppTypography.title(size: 17, context: context)),
          subtitle: const Text('Enter a friend’s code or share yours.'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyStarsScreen())),
        ),
        const SizedBox(height: 20),
        Text(AppStrings.t(context, 'reviewDay'), style: AppTypography.title(size: 16, context: context)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final day in days)
              ChoiceChip(
                label: Text(day.$2),
                selected: wishes.reviewWeekday == day.$1,
                onSelected: (_) => context.read<WishProvider>().setReviewWeekday(day.$1),
              ),
          ],
        ),
        const SizedBox(height: 16),
        ListTile(
          title: Text(AppStrings.t(context, 'shop')),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: AppTabs.goShop,
        ),
        ListTile(
          title: Text(AppStrings.t(context, 'settings')),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: AppTabs.goSettings,
        ),
        ListTile(
          title: Text(AppStrings.t(context, 'privacyPolicy')),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.pushNamed(context, '/privacy'),
        ),
      ],
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.inkOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(AppStrings.t(context, 'appName'), style: AppTypography.title(size: 26, color: ink, context: context)),
            const SizedBox(width: 4),
            const Icon(Icons.spa_rounded, color: Color(0xFF6E8B6A), size: 22),
          ],
        ),
        Text(
          AppStrings.t(context, 'appTagline').toUpperCase(),
          style: AppTypography.labelBold(size: 10, color: AppColors.mutedInk(context)).copyWith(letterSpacing: 1.1),
        ),
      ],
    );
  }
}

class _LaneChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LaneChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF3E5344) : Colors.white,
      elevation: selected ? 0 : 1,
      shadowColor: const Color(0x14000000),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: AppTypography.labelBold(
              size: 13,
              color: selected ? Colors.white : const Color(0xFF2A332C),
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.add_rounded),
        label: Text(AppStrings.t(context, 'addWish')),
      ),
    );
  }
}

class _AddWishSheet extends StatefulWidget {
  const _AddWishSheet();

  @override
  State<_AddWishSheet> createState() => _AddWishSheetState();
}

class _AddWishSheetState extends State<_AddWishSheet> {
  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _why = TextEditingController();
  final _step = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _why.dispose();
    _step.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t(context, 'addWish'), style: AppTypography.title(size: 22, context: context)),
          const SizedBox(height: 12),
          TextField(controller: _title, decoration: InputDecoration(labelText: AppStrings.t(context, 'fieldTitle'))),
          TextField(controller: _subtitle, decoration: InputDecoration(labelText: AppStrings.t(context, 'fieldSubtitle'))),
          TextField(controller: _why, maxLines: 3, decoration: InputDecoration(labelText: AppStrings.t(context, 'whyTitle'))),
          TextField(controller: _step, decoration: InputDecoration(labelText: AppStrings.t(context, 'firstStep'))),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(AppStrings.t(context, 'save')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final ok = await context.read<WishProvider>().add(
          title: _title.text,
          subtitle: _subtitle.text,
          why: _why.text,
          firstStep: _step.text,
        );
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
      AppToast.show(context, title: AppStrings.t(context, 'wishLimit'));
      return;
    }
    Navigator.pop(context, true);
  }
}
