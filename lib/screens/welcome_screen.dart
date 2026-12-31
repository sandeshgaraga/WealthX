/// First launch: say hello and pick a name
library;

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _start() => context.read<GameState>().setName(_name.text);

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Backdrop(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              28,
              24,
              28,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/mark.png',
                    width: 124,
                    semanticLabel: 'MoneyQuest logo',
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'MoneyQuest',
                    style: T.title.copyWith(fontSize: 36, color: pal.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'by CapitalIQ',
                    style: T.label.copyWith(color: pal.accent),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Learn how money works,\none quest at a time.',
                    textAlign: TextAlign.center,
                    style: T.body.copyWith(fontSize: 17, color: pal.muted),
                  ),
                  const SizedBox(height: 30),
                  QuestTextField(
                    controller: _name,
                    placeholder: 'Your first name',
                    onSubmitted: (_) => _start(),
                  ),
                  const SizedBox(height: 14),
                  GlassButton(label: 'Start your quest', onPressed: _start),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QuestTextField extends StatelessWidget {
  const QuestTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.prefix,
    this.keyboardType,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;
  final String? prefix;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted, onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return CupertinoTextField(
      controller: controller,
      placeholder: placeholder,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.words,
      maxLength: 24,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      prefix: prefix == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                prefix!,
                style: T.body.copyWith(fontSize: 16, color: pal.muted),
              ),
            ),
      style: T.body.copyWith(fontSize: 16, color: pal.ink),
      placeholderStyle: T.body.copyWith(fontSize: 16, color: pal.muted),
      cursorColor: pal.accent,
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pal.line),
      ),
    );
  }
}
