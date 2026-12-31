/// Shop tab: themes, avatars and power-ups for coins
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/shop_data.dart';
import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'shell.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopItemType _type = ShopItemType.theme;

  @override
  Widget build(BuildContext context) {
    return TabPage(
      name: 'shop',
      children: [
        const PageTitle(
          'Shop',
          'Spend the coins you earn by answering questions.',
        ),
        GlassSegments(
          labels: const ['Themes', 'Avatars', 'Power-ups'],
          selected: _type.index,
          onChanged: (i) => setState(() => _type = ShopItemType.values[i]),
        ),
        const SizedBox(height: 14),
        CardGrid(
          children: [
            for (final item in shopItems.where((i) => i.type == _type))
              _ItemCard(item),
          ],
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(this.item);

  final ShopItem item;

  void _tap(BuildContext context, GameState game) {
    if (game.owns(item)) {
      if (game.isActive(item)) return;
      HapticFeedback.selectionClick();
      game.use(item);
    } else if (game.buy(item)) {
      HapticFeedback.mediumImpact();
      showNote(context, '${item.name} is yours');
    } else {
      showNote(
        context,
        '${plural(item.cost - game.coins, 'more coin')} to go',
        icon: CupertinoIcons.money_dollar_circle_fill,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    final active = game.isActive(item);
    final owned = game.owns(item);
    final count = switch (item.id) {
      'power_hint' => game.hints,
      'power_saver' => game.streakSavers,
      _ => null,
    };
    return QuestCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _tap(context, game),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          item.type == ShopItemType.theme
              ? _swatch(pal.dark)
              : IconTile(item.icon, size: 46),
          const SizedBox(height: 10),
          Text(item.name, style: T.label.copyWith(color: pal.ink)),
          Text(
            count == null
                ? item.description
                : '${item.description} You have $count.',
            style: T.small.copyWith(color: pal.muted),
          ),
          const Spacer(),
          const SizedBox(height: 10),
          if (active)
            Text(
              'In use',
              style: T.small.copyWith(
                color: pal.good,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (owned)
            Text(
              'Tap to use',
              style: T.small.copyWith(
                color: pal.accent,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            CoinText(
              '${item.cost}',
              color: game.coins >= item.cost ? pal.accent : pal.muted,
            ),
        ],
      ),
    );
  }

  /// A small preview painted in the theme's own colors
  Widget _swatch(bool dark) {
    final theme = Palette.of(item.id.replaceFirst('theme_', ''), dark: dark);
    return Container(
      height: 62,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.skyTop, theme.skyBottom],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: LinearGradient(colors: theme.hero),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(item.icon, size: 16, color: theme.accent),
          ),
        ],
      ),
    );
  }
}
