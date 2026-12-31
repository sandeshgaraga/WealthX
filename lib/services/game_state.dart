/// All player progress, saved on the device
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/sample_data.dart';
import '../data/shop_data.dart';
import '../models/models.dart';

enum AppearanceMode { system, light, dark }

/// Coins, XP, streaks, goals and purchases. The coins, streak,
/// purchased_items and active_theme keys match version 1, so earlier progress
/// carries over.
class GameState extends ChangeNotifier {
  GameState(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _load();
  }

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  static const xpPerCorrect = 10;
  static const xpPerCard = 3;
  static const coinsPerCorrect = 5;
  static const goalReward = 25;
  static const dailyXpTarget = 50;

  static const levelNames = [
    'Penny Finder',
    'Coin Collector',
    'Smart Saver',
    'Budget Boss',
    'Goal Getter',
    'Credit Captain',
    'Market Explorer',
    'Money Master',
  ];

  late String name;
  late int coins;
  late int xp;
  late int answerStreak;
  late int bestAnswerStreak;
  late int _dayStreak;
  late int bestDayStreak;
  late int hints;
  late int streakSavers;
  late int sortBest;
  late int quizzesDone;
  late String avatar;
  late String themeName;
  late AppearanceMode appearance;
  late bool welcomed;
  late Set<String> purchased;
  late Set<String> mastered;
  late Set<String> cardsSeen;
  late Set<String> badges;
  late List<SavingsGoal> goals;
  late Map<String, int> _activity;
  String? _dailyDone;
  String? _lastDay;

  /// Badges earned since the last time the UI showed them
  final List<String> _newBadges = [];

  void _load() {
    name = _prefs.getString('name') ?? '';
    coins = _prefs.getInt('coins') ?? 0;
    xp = _prefs.getInt('xp') ?? 0;
    answerStreak = _prefs.getInt('streak') ?? 0;
    bestAnswerStreak = max(answerStreak, _prefs.getInt('best_streak') ?? 0);
    _dayStreak = _prefs.getInt('day_streak') ?? 0;
    bestDayStreak = _prefs.getInt('best_day_streak') ?? 0;
    hints = _prefs.getInt('hints') ?? 2;
    streakSavers = _prefs.getInt('streak_savers') ?? 0;
    sortBest = _prefs.getInt('sort_best') ?? 0;
    quizzesDone = _prefs.getInt('quizzes_done') ?? 0;
    avatar = _prefs.getString('avatar') ?? 'avatar_person';
    themeName = _prefs.getString('active_theme') ?? 'default';
    appearance =
        AppearanceMode.values[(_prefs.getInt('appearance') ?? 0).clamp(0, 2)];
    welcomed = _prefs.getBool('welcomed') ?? false;
    purchased = _set('purchased_items');
    mastered = _set('mastered');
    cardsSeen = _set('cards_seen');
    badges = _set('badges');
    _dailyDone = _prefs.getString('daily_done');
    _lastDay = _prefs.getString('last_day');
    goals = [
      for (final goal in jsonDecode(_prefs.getString('goals') ?? '[]') as List)
        SavingsGoal.fromJson(goal as Map<String, dynamic>),
    ];
    _activity = (jsonDecode(_prefs.getString('activity') ?? '{}') as Map).map(
      (key, value) => MapEntry(key as String, value as int),
    );
  }

  Set<String> _set(String key) => (_prefs.getStringList(key) ?? []).toSet();

  /// Updates listeners right away and writes to disk in the background
  void _commit() {
    _prefs
      ..setString('name', name)
      ..setInt('coins', coins)
      ..setInt('xp', xp)
      ..setInt('streak', answerStreak)
      ..setInt('best_streak', bestAnswerStreak)
      ..setInt('day_streak', _dayStreak)
      ..setInt('best_day_streak', bestDayStreak)
      ..setInt('hints', hints)
      ..setInt('streak_savers', streakSavers)
      ..setInt('sort_best', sortBest)
      ..setInt('quizzes_done', quizzesDone)
      ..setString('avatar', avatar)
      ..setString('active_theme', themeName)
      ..setInt('appearance', appearance.index)
      ..setBool('welcomed', welcomed)
      ..setStringList('purchased_items', purchased.toList())
      ..setStringList('mastered', mastered.toList())
      ..setStringList('cards_seen', cardsSeen.toList())
      ..setStringList('badges', badges.toList())
      ..setString('goals', jsonEncode(goals))
      ..setString('activity', jsonEncode(_activity));
    if (_dailyDone != null) _prefs.setString('daily_done', _dailyDone!);
    if (_lastDay != null) _prefs.setString('last_day', _lastDay!);
    notifyListeners();
  }

  // --- Days -----------------------------------------------------------------

  static String _key(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  /// Whole calendar days since the last day played (safe across DST changes)
  int? get _daysSinceLast {
    if (_lastDay == null) return null;
    final last = DateTime.parse(_lastDay!);
    final now = _clock();
    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(last.year, last.month, last.day)).inDays;
  }

  /// Days played in a row, or 0 once the streak has been missed
  int get dayStreak {
    final gap = _daysSinceLast;
    if (gap == null) return 0;
    if (gap <= 1) return _dayStreak;
    return gap - 1 <= streakSavers ? _dayStreak : 0;
  }

  bool get playedToday => _daysSinceLast == 0;
  int get todayXp => _activity[_key(_clock())] ?? 0;
  bool get dailyDone => _dailyDone == _key(_clock());

  /// XP for the last seven days, oldest first
  List<(DateTime, int)> get week {
    final now = _clock();
    return [
      for (var i = 6; i >= 0; i--)
        () {
          final day = DateTime(now.year, now.month, now.day - i);
          return (day, _activity[_key(day)] ?? 0);
        }(),
    ];
  }

  void _addXp(int amount) {
    xp += amount;
    final gap = _daysSinceLast;
    if (gap != 0) {
      if (gap == 1) {
        _dayStreak++;
      } else if (gap != null && gap > 1 && gap - 1 <= streakSavers) {
        streakSavers -= gap - 1;
        _dayStreak++;
      } else {
        _dayStreak = 1;
      }
      bestDayStreak = max(bestDayStreak, _dayStreak);
      _lastDay = _key(_clock());
      if (_dayStreak >= 3) _earn('streak_3');
      if (_dayStreak >= 7) _earn('streak_7');
    }
    final today = _key(_clock());
    _activity[today] = (_activity[today] ?? 0) + amount;
  }

  // --- Levels ---------------------------------------------------------------

  /// XP needed to reach [level]: 0, 100, 250, 450, 700...
  static int xpForLevel(int level) =>
      level <= 1 ? 0 : 25 * (level - 1) * (level + 2);

  int get level {
    var level = 1;
    while (xp >= xpForLevel(level + 1)) {
      level++;
    }
    return level;
  }

  String get levelName => levelNames[min(level, levelNames.length) - 1];
  int get xpToNextLevel => xpForLevel(level + 1) - xp;
  double get levelProgress {
    final start = xpForLevel(level);
    return (xp - start) / (xpForLevel(level + 1) - start);
  }

  // --- Learning -------------------------------------------------------------

  double topicProgress(Topic topic) {
    final done =
        topic.flashCards.where((c) => cardsSeen.contains(c.id)).length +
        topic.questions.where((q) => mastered.contains(q.id)).length;
    return done / (topic.flashCards.length + topic.questions.length);
  }

  void seeCard(FlashCard card) {
    if (!cardsSeen.add(card.id)) return;
    _addXp(xpPerCard);
    _checkMastery();
    _commit();
  }

  /// Records an answer and returns the coins earned
  int answer(Question question, {required bool correct, int multiplier = 1}) {
    if (!correct) {
      answerStreak = 0;
      _addXp(2);
      _commit();
      return 0;
    }
    final earned = coinsPerCorrect * multiplier;
    coins += earned;
    answerStreak++;
    bestAnswerStreak = max(bestAnswerStreak, answerStreak);
    if (answerStreak >= 10) _earn('ten_row');
    mastered.add(question.id);
    _addXp(xpPerCorrect);
    _checkMastery();
    _commit();
    return earned;
  }

  void finishQuiz({
    required int score,
    required int total,
    bool daily = false,
  }) {
    quizzesDone++;
    _earn('first_quiz');
    if (score == total) _earn('perfect');
    if (daily) _dailyDone = _key(_clock());
    _commit();
  }

  void _checkMastery() {
    if (sampleTopics.any((t) => topicProgress(t) >= 1)) _earn('master');
  }

  /// The same five questions for everyone on a given day
  List<Question> dailyQuestions() {
    final now = _clock();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    return ([...allQuestions]..shuffle(Random(seed))).take(5).toList();
  }

  bool useHint() {
    if (hints <= 0) return false;
    hints--;
    _commit();
    return true;
  }

  /// Saves a Need or Want round and returns the coins earned
  int finishSort(int score) {
    final earned = min(score ~/ 2, 10);
    coins += earned;
    sortBest = max(sortBest, score);
    if (score >= 15) _earn('sorter');
    if (score > 0) _addXp(score);
    _commit();
    return earned;
  }

  // --- Goals ----------------------------------------------------------------

  void addGoal(SavingsGoal goal) {
    goals = [...goals, goal];
    _earn('goal_set');
    _commit();
  }

  /// Adds money to a goal. Returns true the moment it is reached.
  bool saveToGoal(String id, double amount) {
    final index = goals.indexWhere((g) => g.id == id);
    if (index < 0) return false;
    final before = goals[index];
    final after = before.withSaved(max(0, before.saved + amount));
    goals = [...goals]..[index] = after;
    final justReached = !before.reached && after.reached;
    if (justReached && purchased.add('goal_reward_$id')) {
      // The marker stops a goal from paying out twice
      coins += goalReward;
      _earn('goal_hit');
    }
    _commit();
    return justReached;
  }

  void deleteGoal(String id) {
    goals = goals.where((g) => g.id != id).toList();
    _commit();
  }

  // --- Shop -----------------------------------------------------------------

  bool owns(ShopItem item) =>
      item.type != ShopItemType.powerUp &&
      (item.cost == 0 || purchased.contains(item.id));

  bool isActive(ShopItem item) => switch (item.type) {
    ShopItemType.theme => item.id == 'theme_$themeName',
    ShopItemType.avatar => item.id == avatar,
    ShopItemType.powerUp => false,
  };

  bool buy(ShopItem item) {
    if (owns(item) || coins < item.cost) return false;
    coins -= item.cost;
    switch (item.id) {
      case 'power_hint':
        hints++;
      case 'power_saver':
        streakSavers++;
      default:
        purchased.add(item.id);
        _use(item);
    }
    _commit();
    return true;
  }

  void use(ShopItem item) {
    if (!owns(item)) return;
    _use(item);
    _commit();
  }

  void _use(ShopItem item) {
    if (item.type == ShopItemType.theme) {
      themeName = item.id.replaceFirst('theme_', '');
    } else if (item.type == ShopItemType.avatar) {
      avatar = item.id;
    }
  }

  IconData get avatarIcon => shopItem(avatar).icon;

  // --- Badges and settings --------------------------------------------------

  void _earn(String id) {
    if (badges.add(id)) _newBadges.add(id);
  }

  List<String> takeNewBadges() {
    final result = [..._newBadges];
    _newBadges.clear();
    return result;
  }

  void setAppearance(AppearanceMode mode) {
    appearance = mode;
    _commit();
  }

  void setName(String value) {
    name = value.trim();
    welcomed = true;
    _commit();
  }

  Future<void> reset() async {
    final mode = appearance;
    await _prefs.clear();
    _dailyDone = null;
    _newBadges.clear();
    _load();
    appearance = mode;
    _commit();
  }

  /// Fills in believable progress for a live demo (long-press the version
  /// number on the Me tab)
  void loadSampleProgress() {
    final now = _clock();
    final random = Random(7);
    name = name.isEmpty ? 'Alex' : name;
    welcomed = true;
    coins = 240;
    xp = 610;
    answerStreak = 4;
    bestAnswerStreak = 12;
    _dayStreak = 5;
    bestDayStreak = 5;
    hints = 3;
    streakSavers = 1;
    sortBest = 14;
    quizzesDone = 9;
    _dailyDone = null;
    _prefs.remove('daily_done');
    _lastDay = _key(DateTime(now.year, now.month, now.day - 1));
    _activity = {
      for (var i = 1; i < 6; i++)
        _key(DateTime(now.year, now.month, now.day - i)):
            40 + random.nextInt(60),
    };
    purchased = {'theme_dark', 'avatar_bolt'};
    avatar = 'avatar_bolt';
    badges = {'first_quiz', 'perfect', 'ten_row', 'streak_3', 'goal_set'};
    cardsSeen = {
      for (final t in sampleTopics.take(4)) ...t.flashCards.map((c) => c.id),
    };
    mastered = {
      ...sampleTopics[0].questions.map((q) => q.id),
      ...sampleTopics[1].questions.take(4).map((q) => q.id),
      ...sampleTopics[2].questions.take(2).map((q) => q.id),
    };
    badges.add('master');
    goals = const [
      SavingsGoal(
        id: 's1',
        name: 'Headphones',
        icon: 3,
        target: 120,
        saved: 84,
        weekly: 12,
      ),
      SavingsGoal(
        id: 's2',
        name: 'Summer trip',
        icon: 4,
        target: 400,
        saved: 90,
        weekly: 20,
      ),
    ];
    _commit();
  }
}
