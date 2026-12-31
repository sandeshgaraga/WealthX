/// Badges, goal icons and the Need or Want game cards
library;

import 'package:flutter/cupertino.dart';

import '../models/models.dart';

const List<QuestBadge> questBadges = [
  QuestBadge(
    'first_quiz',
    'First Steps',
    'Finish a quiz',
    CupertinoIcons.flag_fill,
  ),
  QuestBadge(
    'perfect',
    'Perfect Score',
    'Get every question right',
    CupertinoIcons.star_fill,
  ),
  QuestBadge(
    'ten_row',
    'On Fire',
    '10 right in a row',
    CupertinoIcons.flame_fill,
  ),
  QuestBadge(
    'streak_3',
    'Regular',
    'Play 3 days in a row',
    CupertinoIcons.calendar,
  ),
  QuestBadge(
    'streak_7',
    'Full Week',
    'Play 7 days in a row',
    CupertinoIcons.calendar_badge_plus,
  ),
  QuestBadge(
    'sorter',
    'Sharp Sorter',
    'Sort 15 in Need or Want',
    CupertinoIcons.arrow_right_arrow_left,
  ),
  QuestBadge(
    'goal_set',
    'Planner',
    'Create a savings goal',
    CupertinoIcons.scope,
  ),
  QuestBadge(
    'goal_hit',
    'Goal Getter',
    'Reach a savings goal',
    CupertinoIcons.checkmark_seal_fill,
  ),
  QuestBadge(
    'master',
    'Topic Master',
    'Finish a whole topic',
    CupertinoIcons.rosette,
  ),
];

const List<IconData> goalIcons = [
  CupertinoIcons.gift_fill,
  CupertinoIcons.device_phone_portrait,
  CupertinoIcons.gamecontroller_fill,
  CupertinoIcons.headphones,
  CupertinoIcons.airplane,
  CupertinoIcons.car_fill,
  CupertinoIcons.book_fill,
  CupertinoIcons.shield_fill,
];

const List<SortItem> sortItems = [
  SortItem('Groceries', true, CupertinoIcons.cart_fill),
  SortItem('Rent', true, CupertinoIcons.house_fill),
  SortItem('Winter coat', true, CupertinoIcons.snow),
  SortItem('Electricity bill', true, CupertinoIcons.bolt_fill),
  SortItem('Medicine', true, CupertinoIcons.bandage_fill),
  SortItem('School supplies', true, CupertinoIcons.pencil),
  SortItem('Water bill', true, CupertinoIcons.drop_fill),
  SortItem('Bus fare to school', true, CupertinoIcons.bus),
  SortItem('Soap and toothpaste', true, CupertinoIcons.sparkles),
  SortItem('Doctor visit', true, CupertinoIcons.heart_fill),
  SortItem('Heating in winter', true, CupertinoIcons.flame_fill),
  SortItem('Car insurance to drive', true, CupertinoIcons.car_fill),
  SortItem('Concert tickets', false, CupertinoIcons.music_note_2),
  SortItem('New game skin', false, CupertinoIcons.gamecontroller_fill),
  SortItem('Movie streaming', false, CupertinoIcons.play_rectangle_fill),
  SortItem('Designer sneakers', false, CupertinoIcons.tag_fill),
  SortItem('Latest phone upgrade', false, CupertinoIcons.device_phone_portrait),
  SortItem('Candy', false, CupertinoIcons.gift_fill),
  SortItem('Theme park trip', false, CupertinoIcons.ticket_fill),
  SortItem('Second pair of headphones', false, CupertinoIcons.headphones),
  SortItem('Beach vacation', false, CupertinoIcons.sun_max_fill),
  SortItem('Fancy camera', false, CupertinoIcons.camera_fill),
  SortItem('Bigger TV', false, CupertinoIcons.tv_fill),
  SortItem('Video game console', false, CupertinoIcons.game_controller_solid),
];
