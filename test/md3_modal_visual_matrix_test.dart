import 'dart:typed_data';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_challenge/engine/game_state.dart';
import 'package:math_challenge/features/cloud_save/application/cloud_save_controller.dart';
import 'package:math_challenge/features/cloud_save/application/cloud_save_service.dart';
import 'package:math_challenge/features/cloud_save/data/play_games_saved_games_transport.dart';
import 'package:math_challenge/services/audio.dart';
import 'package:math_challenge/services/settings.dart';
import 'package:math_challenge/services/storage.dart';
import 'package:math_challenge/widgets/modals.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('05G representative modal semantics expose names and states',
      (tester) async {
    _setTestView(tester, const Size(390, 844));
    final state = await _makeState(dark: true);
    try {
      state.showModal(GameModal.settings);
      await tester.pumpWidget(
        _modalHost(state, size: const Size(390, 844), textScale: 1),
      );
      await tester.pump();

      expect(find.text('Settings'), findsOneWidget);
      final darkMode = find.text('Dark Mode');
      expect(darkMode, findsOneWidget);
      final darkModeNode = tester.getSemantics(darkMode);
      expect(darkModeNode.flagsCollection.isButton, isTrue);
      expect(
        darkModeNode.flagsCollection.isToggled,
        isNot(Tristate.none),
      );
      expect(
        darkModeNode.flagsCollection.isToggled,
        Tristate.isTrue,
      );
      expect(find.text('Done'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      state.dispose();
    }
  });

  const consumers = <(GameModal, String)>[
    (GameModal.settings, 'settings'),
    (GameModal.masterIntro, 'master-intro'),
    (GameModal.dailyBoss, 'daily-boss'),
    (GameModal.dailyMentalMath, 'daily-mental-math'),
    (GameModal.stageCleared, 'stage-cleared'),
    (GameModal.win, 'win'),
    (GameModal.quitConfirm, 'quit-confirm'),
    (GameModal.highScore, 'high-score'),
    (GameModal.achievements, 'achievements'),
    (GameModal.tutorial, 'tutorial'),
    (GameModal.avatarBuilder, 'avatar-builder'),
    (GameModal.skillDashboard, 'skill-dashboard'),
    (GameModal.coinShop, 'coin-shop'),
    (GameModal.adultGate, 'adult-gate'),
    (GameModal.dailyChallenges, 'daily-challenges'),
    (GameModal.operationQuest, 'operation-quest'),
    (GameModal.weakSkillsPractice, 'weak-skills-practice'),
  ];
  const viewports = <Size>[
    Size(320, 568),
    Size(390, 844),
    Size(844, 390),
  ];
  const scales = <double>[1.0, 1.5, 2.0];

  for (final viewport in viewports) {
    for (final scale in scales) {
      for (final dark in [false, true]) {
        for (final (modal, name) in consumers) {
          testWidgets(
            '05F-03 $name at $viewport @ ${scale}x dark=$dark',
            (tester) async {
              _setTestView(tester, viewport);
              final state = await _makeState(dark: dark);
              try {
                if (modal == GameModal.weakSkillsPractice) {
                  state.goToConfig('weakSkills');
                  expect(state.setupWeakSkillsPlan, isNotNull);
                } else {
                  state.showModal(modal);
                }
                await tester.pumpWidget(
                  _modalHost(state, size: viewport, textScale: scale),
                );
                await tester.pump();

                expect(find.byType(ModalShell), findsOneWidget);
                final shell = tester.getRect(find.byType(ModalShell));
                final viewportRect = Offset.zero & viewport;
                expect(shell.left, greaterThanOrEqualTo(viewportRect.left));
                expect(shell.top, greaterThanOrEqualTo(viewportRect.top));
                expect(shell.right, lessThanOrEqualTo(viewportRect.right));
                expect(shell.bottom, lessThanOrEqualTo(viewportRect.bottom));
                expect(shell.width, lessThanOrEqualTo(viewport.width));
                expect(shell.height, lessThanOrEqualTo(viewport.height));
                expect(shell.center.dx, closeTo(viewport.width / 2, 1));
                expect(find.byType(ModalBarrier), findsWidgets);
                final actionFooter = find.byKey(
                  const ValueKey('modal-actions'),
                );
                if (actionFooter.evaluate().isNotEmpty) {
                  final actionTargets = find.descendant(
                    of: actionFooter,
                    matching: find.byType(InkWell),
                  );
                  expect(actionTargets, findsWidgets);
                  var measuredTargets = 0;
                  for (final target in actionTargets.evaluate()) {
                    final targetFinder = find.byWidget(target.widget);
                    await tester.ensureVisible(targetFinder);
                    final rect = tester.getRect(targetFinder);
                    debugPrint(
                      'MD3_HIT48 target=${target.widget.runtimeType} '
                      'width=${rect.width} height=${rect.height}',
                    );
                    // Flutter's logical geometry can represent an exact 48dp
                    // edge as 47.99999999999994; accept only that rounding
                    // residue, never a materially smaller target.
                    expect(rect.width + 1e-9, greaterThanOrEqualTo(48.0));
                    expect(rect.height + 1e-9, greaterThanOrEqualTo(48.0));
                    expect(
                      targetFinder.hitTestable(),
                      findsOneWidget,
                    );
                    measuredTargets++;
                  }
                  expect(measuredTargets, greaterThan(0));
                }
                if (modal == GameModal.weakSkillsPractice) {
                  final plan = state.setupWeakSkillsPlan!;
                  expect(
                    find.text(
                      plan.isFallback
                          ? 'Building Your Practice Profile'
                          : 'Recommended Practice',
                    ),
                    findsOneWidget,
                  );
                }
                expect(tester.takeException(), isNull);
              } finally {
                state.dispose();
              }
            },
          );
        }
      }
    }
  }
}

Future<GameState> _makeState({required bool dark}) async {
  SharedPreferences.setMockInitialValues({'mc_dark': dark});
  await Storage.init();
  final settings = SettingsService()
    ..load(
      dark: dark,
      sound: false,
      vibration: false,
      dyslexia: false,
      colorblind: false,
      lowPerf: true,
      reduceMotion: true,
      animSpeed: 1,
    );
  final state = GameState(settings: settings, audio: AudioService(settings));
  await state.load();
  state.dailyBoss = state.debugGenerateDailyBoss(DateTime.now());
  state.dailyChallengeIds = ['blitz_15', 'streak_7', 'division_10'];
  return state;
}

Widget _modalHost(
  GameState state, {
  required Size size,
  required double textScale,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<GameState>.value(value: state),
      ChangeNotifierProvider<SettingsService>.value(value: state.settings),
      ChangeNotifierProvider<CloudSaveController>(
        create: (_) => CloudSaveController(
          state: state,
          service: CloudSaveService(state: state, transport: _NoopTransport()),
          localLoad: Future.value(),
        ),
      ),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(children: [ModalRouter()]),
        ),
      ),
    ),
  );
}

void _setTestView(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _NoopTransport implements SavedGamesTransport {
  @override
  Future<SavedGamesOpenResult> open() async => SavedGamesOpenedEmpty();

  @override
  Future<SavedGamesCommitResult> commit(Uint8List bytes) async =>
      SavedGamesCommitted();

  @override
  Future<SavedGamesResolveResult> resolve(
          String handle, Uint8List bytes) async =>
      SavedGamesResolved();
}
