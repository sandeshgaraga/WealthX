/// Topics added in MoneyQuest 2: investing, paychecks and scam safety
library;

import 'package:flutter/cupertino.dart';

import '../models/models.dart';

const List<Topic> moreTopics = [
  Topic(
    id: 'investing',
    title: 'Investing Basics',
    description: 'See how money can grow over many years.',
    icon: CupertinoIcons.graph_square_fill,
    flashCards: [
      FlashCard(
        id: 'invest_1',
        term: 'Stock',
        definition: 'A small piece of ownership in a company.',
      ),
      FlashCard(
        id: 'invest_2',
        term: 'Compound Growth',
        definition:
            'When your earnings start earning too, so money grows faster over time.',
      ),
      FlashCard(
        id: 'invest_3',
        term: 'Diversification',
        definition:
            'Spreading money across many investments so one bad pick hurts less.',
      ),
      FlashCard(
        id: 'invest_4',
        term: 'Risk',
        definition:
            'The chance that an investment loses value. Higher possible gains usually mean higher risk.',
      ),
    ],
    questions: [
      Question(
        id: 'invest_q1',
        question: 'What do you own when you buy a stock?',
        options: [
          'A small piece of a company',
          'A loan from a bank',
          'A type of savings account',
          'A promise that you will make money',
        ],
        correctAnswerIndex: 0,
        explanation:
            'A stock is a share of a company. Its price can go up or down.',
      ),
      Question(
        id: 'invest_q2',
        question: 'Why does starting to invest early help so much?',
        options: [
          'Prices are always lower for young people',
          'Your money has more years to compound',
          'Early investors can never lose money',
          'Banks give you free stocks',
        ],
        correctAnswerIndex: 1,
        explanation:
            'More time means more rounds of growth on top of earlier growth.',
      ),
      Question(
        id: 'invest_q3',
        question: 'What does diversification mean?',
        options: [
          'Putting everything in one great stock',
          'Checking prices every hour',
          'Spreading money across many investments',
          'Keeping all your cash at home',
        ],
        correctAnswerIndex: 2,
        explanation:
            'When you own many things, one of them doing badly hurts less.',
      ),
      Question(
        id: 'invest_q4',
        question:
            'Someone promises an investment that can never lose. What is it?',
        options: [
          'A smart choice',
          'A normal stock',
          'A savings bond',
          'A warning sign of a scam',
        ],
        correctAnswerIndex: 3,
        explanation:
            'Real investments carry risk. "Guaranteed" big gains are a classic scam sign.',
      ),
      Question(
        id: 'invest_q5',
        question:
            'You invest \$100 and it grows 10% each year. How much do you have after 2 years?',
        options: ['\$110', '\$120', '\$121', '\$200'],
        correctAnswerIndex: 2,
        explanation:
            'Year 1: \$110. Year 2: 10% of \$110 is \$11, so you reach \$121.',
      ),
    ],
  ),
  Topic(
    id: 'paychecks',
    title: 'Paychecks & Taxes',
    description: 'Find out where your first paycheck goes.',
    icon: CupertinoIcons.doc_text_fill,
    flashCards: [
      FlashCard(
        id: 'pay_1',
        term: 'Gross Pay',
        definition: 'Everything you earned before anything is taken out.',
      ),
      FlashCard(
        id: 'pay_2',
        term: 'Net Pay',
        definition: 'The money you take home after taxes and deductions.',
      ),
      FlashCard(
        id: 'pay_3',
        term: 'Income Tax',
        definition:
            'Money the government collects from what people earn to pay for public services.',
      ),
      FlashCard(
        id: 'pay_4',
        term: 'Direct Deposit',
        definition:
            'When an employer sends your pay straight to your bank account.',
      ),
    ],
    questions: [
      Question(
        id: 'pay_q1',
        question: 'What is net pay?',
        options: [
          'Pay before taxes',
          'The money you take home',
          'A yearly bonus',
          'Pay for working online',
        ],
        correctAnswerIndex: 1,
        explanation: 'Net pay is what is left after taxes and deductions.',
      ),
      Question(
        id: 'pay_q2',
        question: 'You work 10 hours at \$15 an hour. What is your gross pay?',
        options: ['\$15', '\$100', '\$150', '\$1,500'],
        correctAnswerIndex: 2,
        explanation: '10 hours x \$15 = \$150 before taxes.',
      ),
      Question(
        id: 'pay_q3',
        question: 'What do taxes help pay for?',
        options: [
          'Roads, schools and firefighters',
          'Your streaming subscriptions',
          'Your boss\'s vacation',
          'Nothing at all',
        ],
        correctAnswerIndex: 0,
        explanation: 'Taxes fund services that everyone shares.',
      ),
      Question(
        id: 'pay_q4',
        question: 'Which number should you use when planning your budget?',
        options: [
          'Gross pay',
          'Your friend\'s pay',
          'Your hourly rate',
          'Net pay',
        ],
        correctAnswerIndex: 3,
        explanation: 'Plan with the money that actually reaches your account.',
      ),
      Question(
        id: 'pay_q5',
        question: 'What is a good thing to do when you get a pay stub?',
        options: [
          'Throw it away',
          'Check the hours and pay are right',
          'Post a photo of it online',
          'Give it to a stranger',
        ],
        correctAnswerIndex: 1,
        explanation:
            'Mistakes happen, so check your hours and rate. Keep it private too.',
      ),
    ],
  ),
  Topic(
    id: 'scams',
    title: 'Scam Safety',
    description: 'Spot tricks and keep your money safe.',
    icon: CupertinoIcons.shield_fill,
    flashCards: [
      FlashCard(
        id: 'scam_1',
        term: 'Phishing',
        definition:
            'Fake messages that pretend to be a real company to steal your information.',
      ),
      FlashCard(
        id: 'scam_2',
        term: 'Two-Factor Login',
        definition:
            'A second step, like a code, that protects your account if your password leaks.',
      ),
      FlashCard(
        id: 'scam_3',
        term: 'Identity Theft',
        definition:
            'When someone uses your personal information to pretend to be you.',
      ),
      FlashCard(
        id: 'scam_4',
        term: 'Red Flag',
        definition:
            'A warning sign, like pressure to act fast or to pay with gift cards.',
      ),
    ],
    questions: [
      Question(
        id: 'scam_q1',
        question:
            'A text says your bank account is locked and gives a link. What should you do?',
        options: [
          'Tap the link right away',
          'Reply with your password',
          'Contact the bank using its official app or number',
          'Forward it to all your friends',
        ],
        correctAnswerIndex: 2,
        explanation:
            'Go to the bank yourself. Never trust a link in a surprise message.',
      ),
      Question(
        id: 'scam_q2',
        question: 'Who should you share a login code with?',
        options: [
          'No one',
          'Someone who says they are from support',
          'A new online friend',
          'Anyone who asks nicely',
        ],
        correctAnswerIndex: 0,
        explanation: 'Real companies do not ask you to read out your code.',
      ),
      Question(
        id: 'scam_q3',
        question: 'Someone wants you to pay a fee with gift cards. What is it?',
        options: [
          'A normal way to pay bills',
          'Almost certainly a scam',
          'A special discount',
          'A bank rule',
        ],
        correctAnswerIndex: 1,
        explanation:
            'Scammers love gift cards because the money is very hard to get back.',
      ),
      Question(
        id: 'scam_q4',
        question: 'Which password is strongest?',
        options: [
          'password123',
          'Your birthday',
          'Your pet\'s name',
          'A long mix of random words you use only once',
        ],
        correctAnswerIndex: 3,
        explanation:
            'Long, unique passwords are hard to guess and keep other accounts safe.',
      ),
      Question(
        id: 'scam_q5',
        question: 'You think you were scammed. What is the best first step?',
        options: [
          'Keep it secret',
          'Send more money to fix it',
          'Tell a trusted adult and your bank quickly',
          'Delete all your apps',
        ],
        correctAnswerIndex: 2,
        explanation:
            'Acting fast helps. It can happen to anyone, so do not be embarrassed.',
      ),
    ],
  ),
];
