/// Everything in the MoneyQuest shop
library;

import 'package:flutter/cupertino.dart';

import '../models/models.dart';

const List<ShopItem> shopItems = [
  // Themes. The part of the id after "theme_" is the palette name.
  ShopItem(
    id: 'theme_default',
    name: 'CapitalIQ Blue',
    description: 'The original look.',
    cost: 0,
    type: ShopItemType.theme,
    icon: CupertinoIcons.drop_fill,
  ),
  ShopItem(
    id: 'theme_dark',
    name: 'Midnight',
    description: 'Deep navy, always dark.',
    cost: 40,
    type: ShopItemType.theme,
    icon: CupertinoIcons.moon_stars_fill,
  ),
  ShopItem(
    id: 'theme_pastel',
    name: 'Pastel',
    description: 'Soft lilac and pink.',
    cost: 60,
    type: ShopItemType.theme,
    icon: CupertinoIcons.cloud_fill,
  ),
  ShopItem(
    id: 'theme_mint',
    name: 'Mint',
    description: 'Fresh green, like cash.',
    cost: 80,
    type: ShopItemType.theme,
    icon: CupertinoIcons.leaf_arrow_circlepath,
  ),
  ShopItem(
    id: 'theme_gold',
    name: 'Gold',
    description: 'For serious savers.',
    cost: 100,
    type: ShopItemType.theme,
    icon: CupertinoIcons.star_circle_fill,
  ),

  // Avatars
  ShopItem(
    id: 'avatar_person',
    name: 'Explorer',
    description: 'Where everyone starts.',
    cost: 0,
    type: ShopItemType.avatar,
    icon: CupertinoIcons.person_fill,
  ),
  ShopItem(
    id: 'avatar_bolt',
    name: 'Lightning',
    description: 'Quick with the answers.',
    cost: 30,
    type: ShopItemType.avatar,
    icon: CupertinoIcons.bolt_fill,
  ),
  ShopItem(
    id: 'avatar_paw',
    name: 'Money Hound',
    description: 'Sniffs out a good deal.',
    cost: 30,
    type: ShopItemType.avatar,
    icon: CupertinoIcons.paw_solid,
  ),
  ShopItem(
    id: 'avatar_game',
    name: 'Gamer',
    description: 'Here for the high score.',
    cost: 50,
    type: ShopItemType.avatar,
    icon: CupertinoIcons.gamecontroller_fill,
  ),
  ShopItem(
    id: 'avatar_rosette',
    name: 'Champion',
    description: 'Shows you mean business.',
    cost: 120,
    type: ShopItemType.avatar,
    icon: CupertinoIcons.rosette,
  ),

  // Power-ups can be bought more than once
  ShopItem(
    id: 'power_hint',
    name: '50/50 Hint',
    description: 'Removes two wrong answers.',
    cost: 15,
    type: ShopItemType.powerUp,
    icon: CupertinoIcons.lightbulb_fill,
  ),
  ShopItem(
    id: 'power_saver',
    name: 'Streak Saver',
    description: 'Covers one missed day.',
    cost: 50,
    type: ShopItemType.powerUp,
    icon: CupertinoIcons.shield_lefthalf_fill,
  ),
];

ShopItem shopItem(String id) => shopItems.firstWhere(
      (item) => item.id == id,
      orElse: () => shopItems.first,
    );
