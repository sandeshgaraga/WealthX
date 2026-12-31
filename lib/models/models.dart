/// Data classes for MoneyQuest
library;

import 'package:flutter/widgets.dart';

/// A flash card with a term and its definition
class FlashCard {
  final String id;
  final String term;
  final String definition;

  const FlashCard({
    required this.id,
    required this.term,
    required this.definition,
  });
}

/// A multiple-choice quiz question
class Question {
  final String id;
  final String question;
  final List<String> options;
  final int correctAnswerIndex;
  final String explanation;

  const Question({
    required this.id,
    required this.question,
    required this.options,
    required this.correctAnswerIndex,
    required this.explanation,
  });
}

/// A financial literacy topic
class Topic {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<FlashCard> flashCards;
  final List<Question> questions;

  const Topic({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.flashCards,
    required this.questions,
  });
}

enum ShopItemType { theme, avatar, powerUp }

/// Something to spend coins on
class ShopItem {
  final String id;
  final String name;
  final String description;
  final int cost; // in coins
  final ShopItemType type;
  final IconData icon;

  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.type,
    required this.icon,
  });
}

/// A savings goal the player is tracking
class SavingsGoal {
  final String id;
  final String name;
  final int icon; // index into goalIcons
  final double target;
  final double saved;
  final double weekly;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.icon,
    required this.target,
    required this.weekly,
    this.saved = 0,
  });

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  bool get reached => saved >= target;

  /// Weeks left at the current weekly amount, or null if it never gets there
  int? get weeksLeft {
    if (reached) return 0;
    if (weekly <= 0) return null;
    return ((target - saved) / weekly).ceil();
  }

  SavingsGoal withSaved(double value) => SavingsGoal(
        id: id,
        name: name,
        icon: icon,
        target: target,
        weekly: weekly,
        saved: value,
      );

  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'target': target,
        'saved': saved,
        'weekly': weekly,
      };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: json['icon'] as int,
        target: (json['target'] as num).toDouble(),
        saved: (json['saved'] as num).toDouble(),
        weekly: (json['weekly'] as num).toDouble(),
      );
}

/// An achievement on the profile
class QuestBadge {
  final String id;
  final String name;
  final String how;
  final IconData icon;

  const QuestBadge(this.id, this.name, this.how, this.icon);
}

/// One card in the Need or Want game
class SortItem {
  final String name;
  final bool isNeed;
  final IconData icon;

  const SortItem(this.name, this.isNeed, this.icon);
}
