/// Goals tab: things the player is saving up for
library;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/game_data.dart';
import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'shell.dart';
import 'welcome_screen.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

String goalForecast(SavingsGoal goal, DateTime now) {
  if (goal.reached) return 'You did it!';
  final weeks = goal.weeksLeft;
  if (weeks == null) return '${money(goal.target - goal.saved)} to go';
  final date = now.add(Duration(days: weeks * 7));
  return 'Saving ${money(goal.weekly)} a week gets you there by '
      '${_months[date.month - 1]} ${date.year}.';
}

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final pal = context.pal;
    return TabPage(
      name: 'goals',
      children: [
        const PageTitle(
          'Goals',
          'Pick something to save for and watch it get closer.',
        ),
        if (game.goals.isEmpty)
          QuestCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const IconTile(CupertinoIcons.scope, size: 58),
                const SizedBox(height: 14),
                Text(
                  'What are you saving for?',
                  style: T.heading.copyWith(color: pal.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Reach a goal and earn ${GameState.goalReward} coins.',
                  textAlign: TextAlign.center,
                  style: T.body.copyWith(color: pal.muted),
                ),
              ],
            ),
          )
        else
          CardGrid(
            minWidth: 280,
            children: [for (final goal in game.goals) _GoalCard(goal)],
          ),
        const SizedBox(height: 16),
        GlassButton(
          label: 'New goal',
          icon: CupertinoIcons.add,
          symbol: 'plus',
          onPressed: () => _openSheet(context),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            'MoneyQuest keeps track for you. Your real money stays where you keep it.',
            textAlign: TextAlign.center,
            style: T.small.copyWith(color: pal.muted),
          ),
        ),
      ],
    );
  }

  void _openSheet(BuildContext context) => CNBottomSheet.show<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.pal.skyBottom,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (_) => const _NewGoalSheet(),
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.goal);

  final SavingsGoal goal;

  Future<void> _add(BuildContext context) async {
    final result = await CNAlert.show<bool>(
      context: context,
      title: 'Add to ${goal.name}',
      message: 'How much did you save?',
      textFields: const [CNAlertTextField(placeholder: 'Amount in dollars')],
      actions: const [
        CNAlertAction(label: 'Cancel', value: false, isCancel: true),
        CNAlertAction(label: 'Add', value: true, isDefault: true),
      ],
    );
    if (result?.value != true || !context.mounted) return;
    final amount = parseAmount(result!.textFields.firstOrNull ?? '');
    if (amount == null) {
      showNote(
        context,
        'Type an amount above zero',
        icon: CupertinoIcons.info_circle_fill,
      );
      return;
    }
    _save(context, amount);
  }

  void _save(BuildContext context, double amount) {
    HapticFeedback.mediumImpact();
    if (context.read<GameState>().saveToGoal(goal.id, amount)) {
      showNote(
        context,
        'Goal reached: ${goal.name}',
        icon: CupertinoIcons.checkmark_seal_fill,
      );
    }
    showNewBadges(context);
  }

  Future<void> _delete(BuildContext context) async {
    final result = await CNAlert.show<bool>(
      context: context,
      title: 'Delete ${goal.name}?',
      message: 'Its progress will be removed.',
      actions: const [
        CNAlertAction(label: 'Cancel', value: false, isCancel: true),
        CNAlertAction(label: 'Delete', value: true, isDestructive: true),
      ],
    );
    if (result?.value == true && context.mounted) {
      context.read<GameState>().deleteGoal(goal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return QuestCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProgressRing(
                value: goal.progress,
                size: 54,
                stroke: 6,
                color: goal.reached ? pal.good : null,
                child: Icon(goalIcons[goal.icon], size: 21, color: pal.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name, style: T.label.copyWith(color: pal.ink)),
                    Text(
                      '${money(goal.saved)} of ${money(goal.target)}',
                      style: T.small.copyWith(color: pal.muted),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                padding: const EdgeInsets.all(8),
                onPressed: () => _delete(context),
                child: Icon(
                  CupertinoIcons.trash,
                  size: 18,
                  color: pal.muted,
                  semanticLabel: 'Delete ${goal.name}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            goalForecast(goal, DateTime.now()),
            style: T.small.copyWith(color: pal.muted),
          ),
          if (!goal.reached) ...[
            const Spacer(),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final (i, amount) in [5, 10, 25].indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _chip(
                      pal,
                      '+\$$amount',
                      () => _save(context, amount.toDouble()),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(child: _chip(pal, 'Other', () => _add(context))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(Palette pal, String label, VoidCallback onTap) => Pressable(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pal.soft,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: T.small.copyWith(color: pal.accent, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// A positive dollar amount from typed text, or null
double? parseAmount(String text) {
  final value = double.tryParse(text.replaceAll(RegExp(r'[\s$,]'), ''));
  return value == null || !value.isFinite || value <= 0 || value > 10000000
      ? null
      : value;
}

class _NewGoalSheet extends StatefulWidget {
  const _NewGoalSheet();

  @override
  State<_NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends State<_NewGoalSheet> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _weekly = TextEditingController();
  int _icon = 0;

  bool get _ready =>
      _name.text.trim().isNotEmpty && parseAmount(_target.text) != null;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _weekly.dispose();
    super.dispose();
  }

  void _create() {
    final game = context.read<GameState>();
    game.addGoal(
      SavingsGoal(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        icon: _icon,
        target: parseAmount(_target.text)!,
        weekly: parseAmount(_weekly.text) ?? 0,
      ),
    );
    showNewBadges(context);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    const number = TextInputType.numberWithOptions(decimal: true);
    void refresh(String _) => setState(() {});
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'New goal',
            style: T.title.copyWith(fontSize: 23, color: pal.ink),
          ),
          const SizedBox(height: 16),
          QuestTextField(
            controller: _name,
            placeholder: 'What is it?',
            onChanged: refresh,
          ),
          const SizedBox(height: 10),
          QuestTextField(
            controller: _target,
            placeholder: 'How much does it cost?',
            prefix: '\$',
            keyboardType: number,
            onChanged: refresh,
          ),
          const SizedBox(height: 10),
          QuestTextField(
            controller: _weekly,
            placeholder: 'Save each week (optional)',
            prefix: '\$',
            keyboardType: number,
            onChanged: refresh,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final (i, icon) in goalIcons.indexed)
                Semantics(
                  selected: i == _icon,
                  label: 'Icon ${i + 1}',
                  child: Pressable(
                    onTap: () => setState(() => _icon = i),
                    child: IconTile(icon, size: 40, filled: i == _icon),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          GlassButton(label: 'Add goal', onPressed: _ready ? _create : null),
        ],
      ),
    );
  }
}
