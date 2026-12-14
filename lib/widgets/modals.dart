import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../engine/game_state.dart';
import '../features/cloud_save/application/cloud_save_controller.dart';
import '../features/cloud_save/application/cloud_save_service.dart';
import '../features/cloud_save/domain/cloud_progress_document.dart';
import '../features/modals/presentation/widgets/avatar_builder_tab_label.dart';
import '../features/modals/presentation/widgets/skill_dashboard_header.dart';
import '../features/operation_quest/domain/operation_quest.dart';
import '../features/gameplay/domain/question_mechanic.dart';
import '../features/modals/presentation/widgets/skill_dashboard_cards.dart';
import '../features/weak_skills/domain/weak_skills_policy.dart';
import '../game_config.dart';
import '../models/enums.dart';
import '../models/game_data.dart';
import '../models/player.dart';
import '../services/iap.dart';
import '../services/link_launcher.dart';
import '../services/play_games.dart';
import '../services/settings.dart';
import '../widgets/common.dart';
import 'setup_word_fit_text.dart';

/// Container for all modal dialogs. Routed by [GameState.currentModal].
bool _compactResultLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
  return size.height <= 600 || (size.width <= 400 && scale > 1.3);
}

class ModalRouter extends StatefulWidget {
  const ModalRouter({super.key});

  @override
  State<ModalRouter> createState() => _ModalRouterState();
}

class _ModalRouterState extends State<ModalRouter> {
  late final FocusScopeNode _focusScopeNode;
  GameModal _lastModal = GameModal.none;

  @override
  void initState() {
    super.initState();
    _focusScopeNode = FocusScopeNode(
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
    );
  }

  @override
  void dispose() {
    _focusScopeNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final s = context.watch<SettingsService>();
    final enteringModal =
        _lastModal != gs.currentModal && gs.currentModal != GameModal.none;
    final enteredModal = gs.currentModal;
    _lastModal = gs.currentModal;
    if (enteringModal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            gs.currentModal == enteredModal &&
            _lastModal == enteredModal) {
          _focusScopeNode.requestFocus();
        }
      });
    }
    if (gs.currentModal == GameModal.none) return const SizedBox.shrink();
    return FocusScope(
      node: _focusScopeNode,
      autofocus: true,
      child: Actions(
        actions: {
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              _dismissModalForEscape(gs);
              return null;
            },
          ),
        },
        child: Stack(
          children: [
            ModalBarrier(
              color: s.dark
                  ? Colors.black.withValues(alpha: 0.65)
                  : const Color(0xFF1E140A).withValues(alpha: 0.45),
              dismissible: false,
            ),
            Padding(
              // padding is the unconsumed safe area; viewInsets covers the
              // obscured area. Their sum avoids counting a keyboard twice.
              padding: MediaQuery.paddingOf(context) +
                  MediaQuery.viewInsetsOf(context),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final margin = gs.currentModal == GameModal.win &&
                          _compactResultLayout(context)
                      ? 12.0
                      : 24.0;
                  return Center(
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 480,
                        maxHeight: 720,
                      ),
                      margin: EdgeInsets.symmetric(
                        horizontal: math.min(margin, constraints.maxWidth / 12),
                        vertical: constraints.maxHeight < 260
                            ? math.min(margin, constraints.maxHeight / 20)
                            : margin,
                      ),
                      child: _pickModal(gs, context),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickModal(GameState gs, BuildContext context) {
    switch (gs.currentModal) {
      case GameModal.settings:
        return SettingsModal(gs: gs);
      case GameModal.masterIntro:
        return MasterIntroModal(gs: gs);
      case GameModal.dailyBoss:
        return DailyBossModal(gs: gs);
      case GameModal.dailyMentalMath:
        return DailyMentalMathModal(gs: gs);
      case GameModal.stageCleared:
        return StageClearedModal(gs: gs);
      case GameModal.win:
        return WinModal(gs: gs);
      case GameModal.quitConfirm:
        return QuitConfirmModal(gs: gs);
      case GameModal.highScore:
        return HighScoreModal(gs: gs);
      case GameModal.achievements:
        return AchievementsModal(gs: gs);
      case GameModal.tutorial:
        return TutorialModal(gs: gs);
      case GameModal.avatarBuilder:
        return AvatarBuilderModal(gs: gs);
      case GameModal.skillDashboard:
        return SkillDashboardModal(gs: gs);
      case GameModal.coinShop:
        return CoinShopModal(key: const ValueKey('coinShopModal'), gs: gs);
      case GameModal.adultGate:
        return AdultGateModal(gs: gs);
      case GameModal.dailyChallenges:
        return DailyChallengesModal(gs: gs);
      case GameModal.operationQuest:
        return OperationQuestModal(gs: gs);
      case GameModal.weakSkillsPractice:
        return WeakSkillsPracticeModal(gs: gs);
      case GameModal.none:
        return const SizedBox.shrink();
    }
  }
}

void _dismissModalForEscape(GameState gs) {
  switch (gs.currentModal) {
    case GameModal.stageCleared || GameModal.win:
      return;
    case GameModal.masterIntro:
      _cancelMasterIntro(gs);
    default:
      gs.closeModal();
  }
}

void _cancelMasterIntro(GameState gs) {
  gs.closeModal();
  gs.showScreen(GameScreen.menu);
}

class WeakSkillsPracticeModal extends StatelessWidget {
  const WeakSkillsPracticeModal({super.key, required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final plan = gs.setupWeakSkillsPlan;
    if (plan == null) return const SizedBox.shrink();
    final s = context.watch<SettingsService>();

    return ModalShell(
      icon: plan.isFallback ? '🧠' : '🎯',
      title: 'TRAINING ARENA',
      subtitle: plan.isFallback
          ? 'Building Your Practice Profile'
          : 'Recommended Practice',
      actions: [
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: GameConfig.coral,
          onPressed: gs.cancelWeakSkillsSetup,
        ),
        NeoButton(
          label: 'Continue',
          color: GameConfig.coral,
          onPressed: gs.continueWeakSkillsSetup,
        ),
      ],
      child: plan.isFallback
          ? _WeakSkillsFallbackCard(settings: s)
          : _WeakSkillsFocusCard(
              settings: s,
              focusedOperations: plan.focusedOperations,
            ),
    );
  }
}

class _WeakSkillsFocusCard extends StatelessWidget {
  const _WeakSkillsFocusCard({
    required this.settings,
    required this.focusedOperations,
  });

  final SettingsService settings;
  final List<Operation> focusedOperations;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(GameConfig.coral).withValues(alpha: 0.10),
                const Color(GameConfig.mango).withValues(alpha: 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(GameConfig.coral).withValues(alpha: 0.18),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.coral).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('🎯', style: TextStyle(fontSize: 23)),
              ),
              const SizedBox(height: 8),
              Text(
                'Practice areas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: settings.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < focusedOperations.length; i++) ...[
                _WeakSkillOperationTile(
                  operation: focusedOperations[i],
                ),
                if (i < focusedOperations.length - 1) const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: settings.surface2.withValues(
              alpha: settings.dark ? 0.80 : 0.58,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: settings.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.82),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 20,
                color: Color(GameConfig.sky),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Based on your practice history.',
                  style: TextStyle(
                    color: settings.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeakSkillsFallbackCard extends StatelessWidget {
  const _WeakSkillsFallbackCard({required this.settings});

  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(GameConfig.sky).withValues(alpha: 0.10),
                const Color(GameConfig.mint).withValues(alpha: 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(GameConfig.sky).withValues(alpha: 0.18),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.sky).withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text('🧠', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(height: 9),
              Text(
                'Keep practicing',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: settings.text,
                  fontFamily: AppFonts.headFor(settings),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Math Challenge is still learning where practice will help you most.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: settings.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: settings.surface2.withValues(
              alpha: settings.dark ? 0.82 : 0.60,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: settings.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.82),
            ),
          ),
          child: Column(
            children: [
              Text(
                'This round will include all four operations.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: settings.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: const [
                  Expanded(
                    child: _WeakSkillSymbolTile(
                      symbol: '➕',
                      label: 'Addition',
                      color: GameConfig.mint,
                    ),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: _WeakSkillSymbolTile(
                      symbol: '➖',
                      label: 'Subtraction',
                      color: GameConfig.coral,
                    ),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: _WeakSkillSymbolTile(
                      symbol: '✖',
                      label: 'Multiplication',
                      color: GameConfig.mango,
                    ),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: _WeakSkillSymbolTile(
                      symbol: '➗',
                      label: 'Division',
                      color: GameConfig.sky,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeakSkillOperationTile extends StatelessWidget {
  const _WeakSkillOperationTile({required this.operation});

  final Operation operation;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final symbol = switch (operation) {
      Operation.addition => '➕',
      Operation.subtraction => '➖',
      Operation.multiplication => '✖',
      Operation.division => '➗',
      _ => '🧠',
    };
    final label = operation == Operation.multiplication
        ? 'Multiplication'
        : operation.label;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: s.surface.withValues(alpha: s.dark ? 0.54 : 0.72),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.white.withValues(alpha: s.dark ? 0.08 : 0.72),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(GameConfig.coral).withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(symbol, style: const TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: s.text,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.headFor(s),
              ),
            ),
          ),
          const Icon(
            Icons.lock_clock_rounded,
            size: 18,
            color: Color(GameConfig.coral),
          ),
        ],
      ),
    );
  }
}

class _WeakSkillSymbolTile extends StatelessWidget {
  const _WeakSkillSymbolTile({
    required this.symbol,
    required this.label,
    required this.color,
  });

  final String symbol;
  final String label;
  final int color;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accent = Color(color);

    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: s.dark ? 0.09 : 0.06),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(symbol, style: const TextStyle(fontSize: 19, height: 1)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: s.text,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OperationQuestModal extends StatelessWidget {
  const OperationQuestModal({super.key, required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      icon: '🗺️',
      title: 'Operation Quest',
      subtitle: 'Master every operation, one trail at a time',
      maxHeight: 650,
      actions: [
        NeoButton(
          label: 'Close',
          autofocus: true,
          outlined: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _OperationQuestIntroCard(),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '➕ Addition Trail',
            stages: operationQuestStagesFor(Operation.addition),
            gs: gs,
            accent: GameConfig.mint,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '➖ Subtraction Trail',
            stages: operationQuestStagesFor(Operation.subtraction),
            gs: gs,
            accent: GameConfig.coral,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '✖️ Multiplication Trail',
            stages: operationQuestStagesFor(Operation.multiplication),
            gs: gs,
            accent: GameConfig.mango,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '➗ Division Trail',
            stages: operationQuestStagesFor(Operation.division),
            gs: gs,
            accent: GameConfig.sky,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '🧮 Mixed Operations Trail',
            stages: operationQuestStages
                .where((stage) =>
                    stage.operation == Operation.mixed &&
                    stage.questionMechanic == QuestionMechanic.standard &&
                    stage.answerStyle == AnswerStyle.choice4 &&
                    stage.numberType == NumberType.natural)
                .toList(),
            gs: gs,
            accent: GameConfig.grape,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '❔ Missing Operation Trail',
            stages: operationQuestStages
                .where((stage) =>
                    stage.questionMechanic == QuestionMechanic.missingOperation)
                .toList(),
            gs: gs,
            accent: GameConfig.coral,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '🔢 Missing Number Trail',
            stages: operationQuestStages
                .where((stage) =>
                    stage.questionMechanic == QuestionMechanic.missingNumber)
                .toList(),
            gs: gs,
            accent: GameConfig.sky,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '✅ True / False Quest',
            stages: operationQuestStages
                .where((stage) => stage.answerStyle == AnswerStyle.trueFalse)
                .toList(),
            gs: gs,
            accent: GameConfig.mint,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '🔢 Integer Quest',
            stages: operationQuestStages
                .where((stage) => stage.integerQuest)
                .toList(),
            gs: gs,
            accent: GameConfig.grape,
          ),
          const SizedBox(height: 14),
          _OperationQuestTrail(
            heading: '💧 Decimal Quest',
            stages: operationQuestStages
                .where((stage) => stage.decimalQuest)
                .toList(),
            gs: gs,
            accent: GameConfig.sky,
          ),
        ],
      ),
    );
  }
}

class _OperationQuestIntroCard extends StatelessWidget {
  const _OperationQuestIntroCard();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.mango)
                .withValues(alpha: s.dark ? 0.13 : 0.11),
            const Color(GameConfig.coral)
                .withValues(alpha: s.dark ? 0.09 : 0.07),
            const Color(GameConfig.sky).withValues(alpha: s.dark ? 0.09 : 0.07),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(GameConfig.mango).withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: s.dark ? 0.07 : 0.62),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text('🧭', style: TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose your next trail',
                  style: TextStyle(
                    color: s.text,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Earn stars to unlock the next stage and keep moving forward.',
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OperationQuestTrail extends StatelessWidget {
  const _OperationQuestTrail({
    required this.heading,
    required this.stages,
    required this.gs,
    required this.accent,
  });

  final String heading;
  final List<OperationQuestStage> stages;
  final GameState gs;
  final int accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accentColor = Color(accent);
    final earnedStars = stages.fold<int>(
      0,
      (total, stage) => total + gs.operationQuestProgress.bestStars(stage.id),
    );
    final possibleStars = stages.length * 3;
    final clearedStages = stages
        .where((stage) => gs.operationQuestProgress.bestStars(stage.id) > 0)
        .length;

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.82 : 0.58),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 290 ||
                  MediaQuery.textScalerOf(context).scale(16) >= 24;
              final headingText = Text(
                heading,
                maxLines: stacked ? 2 : 1,
                softWrap: stacked,
                overflow: stacked ? TextOverflow.visible : TextOverflow.ellipsis,
                style: TextStyle(
                  color: s.text,
                  fontFamily: AppFonts.headFor(s),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              );
              final progress = _OperationQuestTrailProgress(
                clearedStages: clearedStages,
                stageCount: stages.length,
                earnedStars: earnedStars,
                possibleStars: possibleStars,
                accent: accentColor,
              );
              return stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        headingText,
                        const SizedBox(height: 6),
                        Align(alignment: Alignment.centerLeft, child: progress),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: headingText),
                        const SizedBox(width: 8),
                        progress,
                      ],
                    );
            },
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < stages.length; i++) ...[
            _OperationQuestStageCard(
              number: i + 1,
              stage: stages[i],
              stars: gs.operationQuestProgress.bestStars(stages[i].id),
              unlocked: gs.operationQuestProgress.isUnlocked(stages[i].id),
              onTap: () => gs.startOperationQuestStage(stages[i].id),
              accent: accentColor,
            ),
            if (i < stages.length - 1)
              _OperationQuestConnector(
                completed:
                    gs.operationQuestProgress.bestStars(stages[i].id) > 0,
                accent: accentColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _OperationQuestTrailProgress extends StatelessWidget {
  const _OperationQuestTrailProgress({
    required this.clearedStages,
    required this.stageCount,
    required this.earnedStars,
    required this.possibleStars,
    required this.accent,
  });

  final int clearedStages;
  final int stageCount;
  final int earnedStars;
  final int possibleStars;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Text(
        '$clearedStages/$stageCount  •  $earnedStars/$possibleStars ★',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: s.dark ? accent.withValues(alpha: 0.95) : accent,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _OperationQuestConnector extends StatelessWidget {
  const _OperationQuestConnector({
    required this.completed,
    required this.accent,
  });

  final bool completed;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final color = completed
        ? accent.withValues(alpha: 0.55)
        : s.border.withValues(alpha: 0.8);

    return Padding(
      padding: const EdgeInsets.only(left: 24),
      child: SizedBox(
        height: 13,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 2,
            height: 13,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ),
    );
  }
}

class _OperationQuestStageCard extends StatelessWidget {
  const _OperationQuestStageCard({
    required this.number,
    required this.stage,
    required this.stars,
    required this.unlocked,
    required this.onTap,
    required this.accent,
  });

  final int number;
  final OperationQuestStage stage;
  final int stars;
  final bool unlocked;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final isCleared = stars > 0;
    final stageAccent = unlocked ? accent : s.muted;

    return Material(
      key: Key('operation-quest-stage-${stage.id.storageId}'),
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: unlocked ? onTap : null,
        child: AnimatedContainer(
          duration: s.duration(160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            gradient: unlocked
                ? LinearGradient(
                    colors: [
                      stageAccent.withValues(
                        alpha: isCleared ? 0.10 : 0.06,
                      ),
                      s.surface.withValues(alpha: s.dark ? 0.48 : 0.68),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: unlocked
                ? null
                : s.surface.withValues(alpha: s.dark ? 0.28 : 0.42),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: unlocked
                  ? stageAccent.withValues(alpha: isCleared ? 0.30 : 0.20)
                  : s.border.withValues(alpha: 0.75),
              width: isCleared ? 1.5 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: unlocked
                      ? stageAccent.withValues(alpha: isCleared ? 0.16 : 0.09)
                      : s.surface2.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: unlocked
                        ? stageAccent.withValues(alpha: 0.32)
                        : s.border,
                  ),
                ),
                child: unlocked
                    ? Text(
                        '$number',
                        style: TextStyle(
                          color: stageAccent,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: AppFonts.headFor(s),
                        ),
                      )
                    : const Text('🔒', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stage.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: unlocked ? s.text : s.muted,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        fontFamily: AppFonts.headFor(s),
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stage.difficulty.label} • ${stage.operation.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    List.generate(3, (i) => i < stars ? '★' : '☆').join(),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: unlocked ? stageAccent : s.muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Icon(
                    unlocked
                        ? (isCleared
                            ? Icons.check_circle_rounded
                            : Icons.play_circle_outline_rounded)
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color: unlocked
                        ? stageAccent.withValues(alpha: 0.90)
                        : s.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Base modal shell with icon + title + content + actions.
class ModalShell extends StatefulWidget {
  const ModalShell({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.actions = const [],
    this.maxHeight,
    this.iconWidget,
    this.header,
    this.scrollChild = true,
    this.wholeShellScrollWhenConstrained = false,
    this.ownedBodyScrollKey,
    this.subtitle,
    this.compact = false,
  });

  final String icon;
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double? maxHeight;
  final Widget? iconWidget;
  final Widget? header;
  final bool scrollChild;
  /// Allows a bounded outer shell scroll for widgets with an internal scrollable.
  final bool wholeShellScrollWhenConstrained;
  // Opt-in key for a body that owns its scroll view when the shell becomes
  // the outer viewport. This keeps a single vertical scroll owner.
  final Key? ownedBodyScrollKey;
  final String? subtitle;
  final bool compact;

  @override
  State<ModalShell> createState() => _ModalShellState();
}

class _ModalShellState extends State<ModalShell> {
  // Keep the same header, body, scroll position and actions when an inset
  // moves the shell between the pinned and whole-shell scrolling layouts.
  final _headerKey = GlobalKey();
  final _bodyKey = GlobalKey();
  final _actionsKey = GlobalKey();

  Size _measure(BuildContext context, String text, TextStyle style,
      {double maxWidth = double.infinity}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: math.max(1.0, maxWidth));
    final size = painter.size;
    painter.dispose();
    return size;
  }

  // Estimate a conservative pinned-chrome budget from the same text styles
  // and width as the header/footer. The fallback is a single bounded scroll
  // view, not an unbounded Column containing another scroll view.
  double _pinnedHeight(BuildContext context, SettingsService s, double width) {
    final compact = widget.compact;
    final gap = compact ? 6.0 : 14.0;
    double headerHeight;
    if (widget.header != null) {
      // The existing SkillDashboardHeader uses a 44sp icon and 30sp title.
      // Keep that custom widget intact.
      headerHeight = MediaQuery.textScalerOf(context).scale(44) * 1.25;
    } else {
      final textWidth = width - (compact ? 62 : 90);
      final titleHeight = _measure(
        context,
        widget.title,
        _ModalDefaultHeader.titleStyle(s, compact),
        maxWidth: textWidth,
      ).height;
      final subtitle = widget.subtitle;
      final subtitleHeight = subtitle == null || subtitle.isEmpty
          ? 0.0
          : (compact ? 2.0 : 4.0) +
              _measure(context, subtitle, _ModalDefaultHeader.subtitleStyle(s),
                      maxWidth: textWidth)
                  .height;
      headerHeight =
          math.max(compact ? 38.0 : 54.0, titleHeight + subtitleHeight) +
              (compact ? 16 : 24);
    }
    if (widget.actions.isEmpty) return headerHeight + gap;
    double runWidth = 0;
    double runHeight = 0;
    double actionsHeight = 0;
    for (final action in widget.actions) {
      final button = action is NeoButton ? action : null;
      final padding = button?.padding ??
          const EdgeInsets.symmetric(horizontal: 28, vertical: 13);
      final labelSize = _measure(
        context,
        button?.label ?? '',
        TextStyle(
          fontSize: button?.fontSize ?? 16,
          fontFamily: AppFonts.headFor(s),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          height: 1.05,
        ),
      );
      final buttonWidth = button == null
          ? width
          : math.min(
              width,
              labelSize.width +
                  padding.horizontal +
                  3 +
                  (button.icon == null ? 0 : button.fontSize + 10),
            );
      final buttonHeight = math.max(
        compact ? 48.0 : 0.0,
        math.max(
                labelSize.height,
                MediaQuery.textScalerOf(context).scale(button?.fontSize ?? 16) *
                    1.15) +
            padding.vertical +
            3,
      );
      if (!compact && runWidth > 0 && runWidth + 10 + buttonWidth > width) {
        actionsHeight += runHeight + 10;
        runWidth = 0;
        runHeight = 0;
      }
      runWidth += (runWidth == 0 ? 0 : 10) + buttonWidth;
      runHeight = math.max(runHeight, buttonHeight);
    }
    return headerHeight +
        gap * 2 +
        actionsHeight +
        runHeight +
        (compact ? 7 : 13);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final compact = widget.compact;
    final radius = BorderRadius.circular(28);
    final modal = Container(
      decoration: BoxDecoration(
        color: s.dark ? const Color(0xF01B1815) : const Color(0xF7FFFFFF),
        borderRadius: radius,
        border: Border.all(
          color: s.dark
              ? Colors.white.withValues(alpha: 0.11)
              : Colors.white.withValues(alpha: 0.96),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: s.dark ? 0.28 : 0.16),
            blurRadius: 56,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight ?? 600),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(GameConfig.coral),
                      Color(GameConfig.mango),
                      Color(GameConfig.sky),
                      Color(GameConfig.mint),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(12, 12, 12, 10)
                  : const EdgeInsets.fromLTRB(16, 18, 16, 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gap = compact ? 6.0 : 14.0;
                  final ownsBodyScroll = !widget.scrollChild &&
                      widget.ownedBodyScrollKey != null;
                  final highTextScale =
                      MediaQuery.textScalerOf(context).scale(16) >= 28;
                  final needsOwnedBodyFallback = ownsBodyScroll &&
                      highTextScale &&
                      constraints.maxHeight < 520;
                  final ownedBodyNeedsScroll = ownsBodyScroll &&
                      (needsOwnedBodyFallback ||
                          MediaQuery.sizeOf(context).height <= 568);
                  final shellNeedsScroll = widget.scrollChild ||
                      widget.wholeShellScrollWhenConstrained;
                  final wholeShellScroll = constraints.hasBoundedHeight &&
                      ((shellNeedsScroll &&
                              constraints.maxHeight <
                                  _pinnedHeight(
                                          context, s, constraints.maxWidth) +
                                      48) ||
                          ownedBodyNeedsScroll);
                  final modalHeader = KeyedSubtree(
                    key: _headerKey,
                    child: widget.header ??
                        _ModalDefaultHeader(
                          icon: widget.icon,
                          title: widget.title,
                          subtitle: widget.subtitle,
                          iconWidget: widget.iconWidget,
                          settings: s,
                          compact: compact,
                        ),
                  );
                  final modalBody = KeyedSubtree(
                    key: _bodyKey,
                    child: widget.child,
                  );
                  final modalActions = widget.actions.isEmpty
                      ? null
                      : KeyedSubtree(
                          key: _actionsKey,
                          child: Container(
                            key: const ValueKey('modal-actions'),
                            width: double.infinity,
                            padding: EdgeInsets.only(top: compact ? 6 : 12),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                  color: s.border.withValues(alpha: 0.62),
                                ),
                              ),
                            ),
                            child: compact
                                ? Row(
                                    children: [
                                      for (var i = 0;
                                          i < widget.actions.length;
                                          i++) ...[
                                        if (i > 0) const SizedBox(width: 8),
                                        Expanded(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minHeight: 48,
                                            ),
                                            child: widget.actions[i],
                                          ),
                                        ),
                                      ],
                                    ],
                                  )
                                : Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      for (final action in widget.actions)
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          child: action,
                                        ),
                                    ],
                                  ),
                          ),
                        );

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!wholeShellScroll) ...[
                        modalHeader,
                        SizedBox(height: gap),
                      ],
                      Flexible(
                        key: const ValueKey('modal-body-flex'),
                        fit: widget.scrollChild ? FlexFit.loose : FlexFit.tight,
                        child: wholeShellScroll
                            ? SingleChildScrollView(
                                key: wholeShellScroll && ownsBodyScroll
                                    ? widget.ownedBodyScrollKey
                                    : null,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    modalHeader,
                                    SizedBox(height: gap),
                                    modalBody,
                                    if (modalActions != null && !ownsBodyScroll) ...[
                                      SizedBox(height: gap),
                                      modalActions,
                                    ],
                                  ],
                                ),
                              )
                            : widget.scrollChild
                                ? SingleChildScrollView(child: modalBody)
                                : modalBody,
                      ),
                      if (!wholeShellScroll && modalActions != null) ...[
                        SizedBox(height: gap),
                        modalActions,
                      ],
                      if (wholeShellScroll && ownsBodyScroll &&
                          modalActions != null) ...[
                        SizedBox(height: gap),
                        modalActions,
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: s.lowPerf ? 0 : 24,
          sigmaY: s.lowPerf ? 0 : 24,
        ),
        child: modal,
      ),
    );
  }
}

class _ModalDefaultHeader extends StatelessWidget {
  const _ModalDefaultHeader({
    required this.icon,
    required this.title,
    required this.settings,
    this.subtitle,
    this.iconWidget,
    this.compact = false,
  });

  final String icon;
  final String title;
  final String? subtitle;
  final Widget? iconWidget;
  final SettingsService settings;
  final bool compact;

  static TextStyle titleStyle(SettingsService settings, bool compact) =>
      TextStyle(
        color: settings.text,
        fontSize: compact ? 18 : 21,
        fontWeight: FontWeight.w900,
        fontFamily: AppFonts.headFor(settings),
        height: 1.0,
      );

  static TextStyle subtitleStyle(SettingsService settings) => TextStyle(
        color: settings.muted,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );

  @override
  Widget build(BuildContext context) {
    const accent = Color(GameConfig.coral);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 7 : 11),
      decoration: BoxDecoration(
        color: settings.surface2.withValues(
          alpha: settings.dark ? 0.76 : 0.62,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: settings.dark ? 0.20 : 0.16),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 38 : 54,
            height: compact ? 38 : 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: accent.withValues(alpha: settings.dark ? 0.16 : 0.11),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: accent.withValues(alpha: 0.20),
                ),
              ),
              child: Center(
                child: iconWidget == null
                    ? (compact
                        ? MediaQuery.withNoTextScaling(
                            child: Text(
                              icon,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 23, height: 1),
                            ),
                          )
                        : Text(
                            icon,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 27, height: 1),
                          ))
                    : Padding(
                        padding: const EdgeInsets.all(2),
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: iconWidget!,
                        ),
                      ),
              ),
            ),
          ),
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: titleStyle(settings, compact),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  SizedBox(height: compact ? 2 : 4),
                  Text(
                    subtitle!,
                    softWrap: true,
                    style: subtitleStyle(settings),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Settings Modal
// ═══════════════════════════════════════════════════════════════
class SettingsModal extends StatelessWidget {
  const SettingsModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsService>(
      builder: (context, s, _) {
        final cloud = context.watch<CloudSaveController>();
        return ModalShell(
          icon: '⚙️',
          title: 'Settings',
          subtitle: 'Make Math Challenge yours',
          actions: [
            NeoButton(
              label: 'Done',
              autofocus: true,
              color: GameConfig.coral,
              onPressed: gs.closeModal,
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingsSectionLabel(
                icon: Icons.person_rounded,
                label: 'Player Avatar',
                s: s,
              ),
              const SizedBox(height: 8),
              _AvatarSettingsTile(gs: gs),
              const SizedBox(height: 18),
              _SettingsSectionLabel(
                icon: Icons.tune_rounded,
                label: 'Display & Audio',
                s: s,
              ),
              const SizedBox(height: 8),
              _SettingsCard(
                s: s,
                child: Column(
                  children: [
                    _TrioBtn(
                      icon: '🌓',
                      label: 'Dark Mode',
                      state: s.dark ? 'ON' : 'OFF',
                      active: s.dark,
                      onTap: s.toggleDark,
                    ),
                    _SettingsDivider(s: s),
                    _TrioBtn(
                      icon: '🔊',
                      label: 'Sound',
                      state: s.sound ? 'ON' : 'OFF',
                      active: s.sound,
                      onTap: s.toggleSound,
                    ),
                    _SettingsDivider(s: s),
                    _TrioBtn(
                      icon: '📳',
                      label: 'Vibration',
                      state: s.vibration ? 'ON' : 'OFF',
                      active: s.vibration,
                      onTap: s.toggleVibration,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _SettingsSectionLabel(
                icon: Icons.accessibility_new_rounded,
                label: 'Accessibility',
                s: s,
              ),
              const SizedBox(height: 8),
              _AccessibilityPanel(s: s),
              const SizedBox(height: 18),
              _SettingsSectionLabel(
                icon: Icons.more_horiz_rounded,
                label: 'More',
                s: s,
              ),
              const SizedBox(height: 8),
              _SettingsCard(
                s: s,
                child: Column(
                  children: [
                    _SettingsActionTile(
                      icon: Icons.help_outline_rounded,
                      title: '❓ How to Play',
                      subtitle:
                          'Review rules, modes, hearts, coins, and power-ups',
                      color: GameConfig.sky,
                      onTap: () {
                        gs.closeModal();
                        gs.showModal(GameModal.tutorial);
                      },
                    ),
                    _SettingsDivider(s: s),
                    if (gs.isPlayGamesEligible) ...[
                      _PlayGamesSettingsTile(controller: cloud, state: gs),
                      _SettingsDivider(s: s),
                      _CloudSaveSettingsTile(controller: cloud, state: gs),
                      _SettingsDivider(s: s),
                    ],
                    _ResetEverywhereSettingsTile(
                      controller: cloud,
                      state: gs,
                    ),
                    _SettingsDivider(s: s),
                    _SettingsActionTile(
                      icon: Icons.restore_rounded,
                      title: 'Restore Purchases',
                      subtitle: 'Check this account for previous purchases',
                      color: GameConfig.sky,
                      onTap: gs.restorePurchases,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _SettingsSectionLabel(
                icon: Icons.support_agent_rounded,
                label: 'Support / About',
                s: s,
              ),
              const SizedBox(height: 8),
              _SupportLinkTile(
                icon: '✉️',
                label: 'Email',
                value: 'support@mathchallenge.me',
                onTap: () => _openSupportLink(
                  gs,
                  'mailto:support@mathchallenge.me',
                ),
              ),
              const SizedBox(height: 8),
              _SupportLinkTile(
                icon: '🌐',
                label: 'Website',
                value: 'mathchallenge.me',
                onTap: () => _openSupportLink(
                  gs,
                  'https://mathchallenge.me',
                ),
              ),
              const SizedBox(height: 8),
              _SupportLinkTile(
                icon: '🔒',
                label: 'Privacy Policy',
                value: 'mathchallenge.me/privacy/',
                onTap: () => _openSupportLink(
                  gs,
                  'https://mathchallenge.me/privacy/',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openSupportLink(GameState gs, String url) async {
    if (await LinkLauncher.open(url)) return;
    gs.showToast('Could not open link.');
  }
}

class _PlayGamesSettingsTile extends StatefulWidget {
  const _PlayGamesSettingsTile({required this.controller, required this.state});

  final CloudSaveController controller;
  final GameState state;

  @override
  State<_PlayGamesSettingsTile> createState() => _PlayGamesSettingsTileState();
}

class _PlayGamesSettingsTileState extends State<_PlayGamesSettingsTile> {
  bool _busy = false;

  Future<void> _connect() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.controller.connectThenSync();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connection = widget.state.playGamesConnectionState;
    final canConnect = !_busy &&
        (connection == PlayGamesConnectionState.disconnected ||
            connection == PlayGamesConnectionState.unavailable);
    return _SettingsActionTile(
      icon: Icons.sports_esports_rounded,
      title: 'Play Games',
      subtitle: _busy || connection == PlayGamesConnectionState.checking
          ? 'Checking...'
          : connection == PlayGamesConnectionState.connected
              ? ''
              : 'Not connected',
      actionLabel: connection == PlayGamesConnectionState.connected
          ? 'Connected'
          : canConnect
              ? 'Connect'
              : null,
      color: GameConfig.sky,
      onTap: canConnect ? _connect : null,
    );
  }
}

class _CloudSaveSettingsTile extends StatelessWidget {
  const _CloudSaveSettingsTile({required this.controller, required this.state});

  final CloudSaveController controller;
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final connected =
        state.playGamesConnectionState == PlayGamesConnectionState.connected;
    final pending = controller.pendingChoice != null;
    final blocked = state.cloudResetRecoveryBlocked;
    final unsafe = !controller.canSyncFromSettings;
    final busy = controller.isBusy;
    final status = controller.effectiveStatus;
    final retry = !blocked &&
        switch (status) {
          CloudSaveStatus.offlineOrTransportFailure ||
          CloudSaveStatus.changedLocalState ||
          CloudSaveStatus.resyncRequired ||
          CloudSaveStatus.requiresAttention =>
            true,
          _ => false,
        };
    final enabled = connected && !busy && !pending && !unsafe;
    final canReview = pending && !busy && !unsafe;
    final subtitle = busy
        ? 'Syncing…'
        : pending
            ? 'Cloud save needs review'
            : !connected
                ? 'Connect Play Games to sync'
                : blocked
                    ? 'Reset recovery required'
                    : unsafe
                        ? 'Sync available from Main Menu'
                        : switch (status) {
                            CloudSaveStatus.neverAttempted => 'Ready to sync',
                            CloudSaveStatus.changesPendingLocally =>
                              'Changes waiting to sync',
                            CloudSaveStatus.upToDate => 'Up to date',
                            CloudSaveStatus.uploaded => 'Sync accepted',
                            CloudSaveStatus.restoredFromCloud =>
                              'Progress restored',
                            CloudSaveStatus.automaticallyMerged ||
                            CloudSaveStatus.userChoiceResolved =>
                              'Progress merged',
                            CloudSaveStatus.offlineOrTransportFailure =>
                              'Couldn’t sync',
                            CloudSaveStatus.changedLocalState ||
                            CloudSaveStatus.resyncRequired =>
                              'Sync again to use the latest progress',
                            CloudSaveStatus.requiresAttention =>
                              'Cloud save needs attention',
                            CloudSaveStatus.notAuthenticated =>
                              'Connect Play Games to sync',
                            CloudSaveStatus.syncing => 'Syncing…',
                            CloudSaveStatus.needsOrdinaryChoice ||
                            CloudSaveStatus.needsNativeCloudChoice =>
                              'Cloud save needs review',
                          };
    return _SettingsActionTile(
      icon: Icons.cloud_sync_rounded,
      title: 'Cloud Save',
      subtitle: subtitle,
      color: GameConfig.sky,
      actionLabel: busy
          ? 'SYNC NOW'
          : blocked
              ? null
              : pending
                  ? 'REVIEW'
                  : !connected
                      ? null
                      : retry
                          ? 'TRY AGAIN'
                          : 'SYNC NOW',
      onTap: canReview
          ? () {
              final capturedPending = controller.pendingChoice;
              if (capturedPending == null) return;
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => _CloudSaveConflictReviewDialog(
                  controller: controller,
                  state: state,
                  pending: capturedPending,
                ),
              );
            }
          : enabled
              ? controller.syncFromSettings
              : null,
    );
  }
}

class _ResetEverywhereSettingsTile extends StatelessWidget {
  const _ResetEverywhereSettingsTile(
      {required this.controller, required this.state});

  final CloudSaveController controller;
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final syncResetToCloud = state.isPlayGamesEligible;
    final enabled = state.currentScreen == GameScreen.menu &&
        !state.rt.gameActive &&
        !controller.isResetting;
    return _SettingsActionTile(
      icon: Icons.cloud_off_rounded,
      title: 'RESTART GAME PROGRESS',
      subtitle: syncResetToCloud
          ? 'Erase game progress on this device and all connected devices. Settings and purchases will be kept.'
          : 'Erase game progress on this device. Settings, purchases, and age eligibility will be kept.',
      color: GameConfig.punch,
      destructive: true,
      onTap: !enabled
          ? null
          : () {
              final submitted = ValueNotifier(false);
              Navigator.of(context).push(
                _ResetEverywhereDialogRoute(
                  context: context,
                  controller: controller,
                  confirmationMessage: syncResetToCloud
                      ? 'Coins, scores, mastery, achievements, player names, avatars, and Quest progress will be erased. Older cloud saves will not restore them. Settings and purchases will remain. This can’t be undone.'
                      : 'Coins, scores, mastery, achievements, player names, avatars, and Quest progress will be erased from this device. Settings, purchases, and age eligibility will remain. This can’t be undone.',
                  submitted: submitted,
                ),
              );
            },
    );
  }
}

class _ResetEverywhereDialogRoute extends DialogRoute<void> {
  _ResetEverywhereDialogRoute({
    required super.context,
    required CloudSaveController controller,
    required String confirmationMessage,
    required this.submitted,
  }) : super(
          barrierDismissible: true,
          builder: (_) => _ResetEverywhereDialog(
            controller: controller,
            confirmationMessage: confirmationMessage,
            submitted: submitted,
          ),
        ) {
    submitted.addListener(changedInternalState);
  }

  final ValueNotifier<bool> submitted;

  @override
  bool get barrierDismissible => !submitted.value;

  @override
  void dispose() {
    submitted
      ..removeListener(changedInternalState)
      ..dispose();
    super.dispose();
  }
}

class _ResetEverywhereDialog extends StatefulWidget {
  const _ResetEverywhereDialog({
    required this.controller,
    required this.confirmationMessage,
    required this.submitted,
  });

  final CloudSaveController controller;
  final String confirmationMessage;
  final ValueNotifier<bool> submitted;

  @override
  State<_ResetEverywhereDialog> createState() => _ResetEverywhereDialogState();
}

class _ResetEverywhereDialogState extends State<_ResetEverywhereDialog> {
  bool _submitted = false;

  Future<void> _reset() async {
    if (_submitted) return;
    setState(() {
      _submitted = true;
      widget.submitted.value = true;
    });
    await widget.controller.resetEverywhere();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_submitted,
        child: AlertDialog(
          title: const Text('Restart Game Progress?'),
          content: Text(_submitted
              ? widget.controller.isBusy
                  ? 'Resetting progress…'
                  : 'Reset queued'
              : widget.confirmationMessage),
          actions: [
            TextButton(
              onPressed: _submitted ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: _submitted ? null : _reset,
              child: const Text('Restart Progress'),
            ),
          ],
        ),
      );
}

class _CloudSaveConflictReviewDialog extends StatefulWidget {
  const _CloudSaveConflictReviewDialog({
    required this.controller,
    required this.state,
    required this.pending,
  });

  final CloudSaveController controller;
  final GameState state;
  final CloudSyncNeedsUserChoice pending;

  @override
  State<_CloudSaveConflictReviewDialog> createState() =>
      _CloudSaveConflictReviewDialogState();
}

class _CloudSaveConflictReviewDialogState
    extends State<_CloudSaveConflictReviewDialog> {
  bool _resolving = false;
  bool _routeClosing = false;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_closeWhenSettingsCloses);
  }

  @override
  void dispose() {
    widget.state.removeListener(_closeWhenSettingsCloses);
    super.dispose();
  }

  void _closeWhenSettingsCloses() {
    if (widget.state.currentModal != GameModal.settings) _removeDialogRoute();
  }

  void _closeFromUserAction() {
    if (!mounted || _routeClosing || _resolving) return;
    _routeClosing = true;
    Navigator.of(context).pop();
  }

  void _removeDialogRoute() {
    if (!mounted || _routeClosing) return;
    _routeClosing = true;
    Navigator.of(context).removeRoute(ModalRoute.of(context)!);
  }

  bool get _safe =>
      widget.state.currentScreen == GameScreen.menu &&
      !widget.state.rt.gameActive;

  Future<void> _resolve(CloudSyncChoice choice) async {
    if (_resolving ||
        !mounted ||
        !_safe ||
        widget.controller.isBusy ||
        !identical(widget.controller.pendingChoice, widget.pending)) {
      if (mounted &&
          !identical(widget.controller.pendingChoice, widget.pending)) {
        _removeDialogRoute();
      }
      return;
    }
    setState(() => _resolving = true);
    await widget.controller.resolvePendingChoice(choice);
    if (!mounted) return;
    if (!identical(widget.controller.pendingChoice, widget.pending)) {
      _removeDialogRoute();
    } else {
      setState(() => _resolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final pendingIsCurrent =
        identical(widget.controller.pendingChoice, widget.pending);
    if (!pendingIsCurrent && !_resolving) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _removeDialogRoute();
      });
    }
    final disabled =
        _resolving || !pendingIsCurrent || !_safe || widget.controller.isBusy;
    final (
      firstLabel,
      firstProgress,
      firstChoice,
      secondLabel,
      secondProgress,
      secondChoice
    ) = switch (widget.pending) {
      CloudSyncDeviceCloudChoice(
        :final keepThisDeviceCandidate,
        :final useCloudCandidate
      ) =>
        (
          'This Device',
          keepThisDeviceCandidate,
          CloudSyncChoice.keepThisDevice,
          'Cloud Progress',
          useCloudCandidate,
          CloudSyncChoice.useCloud,
        ),
      CloudSyncNativeCloudChoice(
        :final primaryCloudCandidate,
        :final conflictingCloudCandidate
      ) =>
        (
          'Version 1',
          primaryCloudCandidate,
          CloudSyncChoice.primaryCloud,
          'Version 2',
          conflictingCloudCandidate,
          CloudSyncChoice.conflictingCloud,
        ),
    };
    final ordinary = widget.pending is CloudSyncDeviceCloudChoice;
    return Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) {
            if (!_resolving) _closeFromUserAction();
            return null;
          },
        ),
      },
      child: PopScope(
        canPop: !_resolving,
        child: Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ModalShell(
              icon: '☁️',
              title: 'Review Cloud Save',
              subtitle: 'Two progress versions need your choice',
              maxHeight: 640,
              actions: [
                Opacity(
                  opacity: disabled ? 0.5 : 1,
                  child: IgnorePointer(
                    ignoring: disabled,
                    child: NeoButton(
                      label: ordinary ? 'Keep This Device' : 'Use Version 1',
                      color: GameConfig.coral,
                      onPressed: () => _resolve(firstChoice),
                    ),
                  ),
                ),
                Opacity(
                  opacity: disabled ? 0.5 : 1,
                  child: IgnorePointer(
                    ignoring: disabled,
                    child: NeoButton(
                      label: ordinary ? 'Use Cloud Progress' : 'Use Version 2',
                      color: GameConfig.sky,
                      onPressed: () => _resolve(secondChoice),
                    ),
                  ),
                ),
                Opacity(
                  opacity: _resolving ? 0.5 : 1,
                  child: IgnorePointer(
                    ignoring: _resolving,
                    child: NeoButton(
                      label: 'Close',
                      autofocus: true,
                      outlined: true,
                      color: GameConfig.coral,
                      onPressed: _closeFromUserAction,
                    ),
                  ),
                ),
              ],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_resolving) ...[
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 8),
                    Text('Resolving your choice…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: s.muted, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                  ],
                  _CloudProgressSummary(
                      label: firstLabel, progress: firstProgress),
                  const SizedBox(height: 10),
                  _CloudProgressSummary(
                      label: secondLabel, progress: secondProgress),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloudProgressSummary extends StatelessWidget {
  const _CloudProgressSummary({required this.label, required this.progress});

  final String label;
  final CloudProgress progress;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final achievements =
        progress.achievements.values.where((value) => value).length;
    final stars = progress.operationQuestStars.values
        .fold<int>(0, (sum, value) => sum + value);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: s.surface2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: s.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(color: s.text, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('${progress.coins} coins • ${progress.gamesPlayed} games played',
            style: TextStyle(
                color: s.muted, fontSize: 12, fontWeight: FontWeight.w700)),
        Text(
            '$achievements achievements • $stars Quest stars • ${progress.highScores.length} high scores',
            style: TextStyle(
                color: s.muted, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel({
    required this.icon,
    required this.label,
    required this.s,
  });

  final IconData icon;
  final String label;
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final accent = Color(GameConfig.coral);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: accent, size: 16),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: s.text,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              fontFamily: AppFonts.headFor(s),
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.s,
    required this.child,
  });

  final SettingsService s;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.84 : 0.58),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: s.dark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.82),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider({required this.s});

  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 58,
      color: s.border.withValues(alpha: 0.52),
    );
  }
}

class _SupportLinkTile extends StatelessWidget {
  const _SupportLinkTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Material(
      color: s.surface2.withValues(alpha: s.dark ? 0.84 : 0.58),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: s.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.82),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.sky).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 19)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: s.text,
                        fontWeight: FontWeight.w900,
                        fontFamily: AppFonts.bodyFor(s),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: AppFonts.bodyFor(s),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new_rounded, size: 18, color: s.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessibilityPanel extends StatelessWidget {
  const _AccessibilityPanel({required this.s});

  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      s: s,
      child: Column(
        children: [
          _CheckTile(
            icon: Icons.text_fields_rounded,
            label: 'Dyslexia-friendly font',
            value: s.dyslexia,
            onChanged: (_) => s.toggleDyslexia(),
          ),
          _SettingsDivider(s: s),
          _CheckTile(
            icon: Icons.palette_outlined,
            label: 'Color-blind safe palette',
            value: s.colorblind,
            onChanged: (_) => s.toggleColorblind(),
          ),
          _SettingsDivider(s: s),
          _CheckTile(
            icon: Icons.speed_rounded,
            label: 'Performance mode',
            detail: 'faster on all devices',
            value: s.lowPerf,
            onChanged: (_) => s.toggleLowPerf(),
          ),
          _SettingsDivider(s: s),
          _CheckTile(
            icon: Icons.motion_photos_off_outlined,
            label: 'Reduce motion',
            value: s.manualReduceMotion,
            onChanged: (_) => s.toggleReduceMotion(),
          ),
          _SettingsDivider(s: s),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color:
                        const Color(GameConfig.coral).withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.animation_rounded,
                    size: 19,
                    color: Color(GameConfig.coral),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anim speed:',
                        style: TextStyle(
                          color: s.text,
                          fontWeight: FontWeight.w800,
                          fontFamily: AppFonts.bodyFor(s),
                        ),
                      ),
                      Slider(
                        min: 0.3,
                        max: 2.0,
                        divisions: 17,
                        value: s.animSpeed,
                        activeColor: s.accent(GameConfig.coral),
                        onChanged: s.setAnimSpeed,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(minWidth: 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color:
                        const Color(GameConfig.coral).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${s.animSpeed.toStringAsFixed(1)}x',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: s.text,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar selector tile used inside SettingsModal.
/// Opens the full AvatarPickerDialog with ~50 emojis.
class _AvatarSettingsTile extends StatelessWidget {
  const _AvatarSettingsTile({required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final p1 = gs.p[1];
    final currentAvatar = p1.avatar.storageEmoji;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          final selected = await showDialog<String>(
            context: context,
            builder: (_) => AvatarPickerDialog(
              currentAvatar: currentAvatar,
              availableAvatars: gs.availableAvatarBases,
            ),
          );
          if (selected != null && selected != currentAvatar) {
            gs.pickAvatar(1, selected);
            await gs.save();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: s.surface2.withValues(alpha: s.dark ? 0.88 : 0.64),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(GameConfig.coral).withValues(alpha: 0.22),
              width: 1.25,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.coral).withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color:
                        const Color(GameConfig.coral).withValues(alpha: 0.18),
                  ),
                ),
                child: Center(
                  child: AvatarWidget(avatar: p1.avatar, size: 36),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Default Avatar',
                      style: TextStyle(
                        color: s.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        fontFamily: AppFonts.bodyFor(s),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap to change',
                      style: TextStyle(
                        color: s.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.coral).withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(GameConfig.coral),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrioBtn extends StatelessWidget {
  const _TrioBtn({
    required this.icon,
    required this.label,
    required this.state,
    required this.active,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String state;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    const accent = Color(GameConfig.coral);

    return Semantics(
      button: true,
      toggled: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active
                      ? accent.withValues(alpha: 0.13)
                      : s.surface.withValues(alpha: s.dark ? 0.40 : 0.62),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 19)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: s.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    fontFamily: AppFonts.bodyFor(s),
                  ),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 48),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: active
                      ? accent
                      : s.surface.withValues(alpha: s.dark ? 0.72 : 0.82),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: active ? accent : s.border.withValues(alpha: 0.72),
                  ),
                ),
                child: Text(
                  state,
                  style: TextStyle(
                    color: active ? Colors.white : s.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.destructive = false,
    this.actionLabel,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int color;
  final VoidCallback? onTap;
  final bool destructive;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accent = Color(color);

    final content = InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: destructive ? accent : s.text,
                      fontWeight: FontWeight.w900,
                      fontFamily: AppFonts.bodyFor(s),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: s.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            if (actionLabel case final label?)
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              )
            else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: destructive ? accent : s.muted,
              ),
          ],
        ),
      ),
    );

    if (!destructive) return content;

    return Material(
      color: accent.withValues(alpha: s.dark ? 0.08 : 0.055),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.24)),
        ),
        child: content,
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final bool value;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(GameConfig.coral).withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 19,
                color: const Color(GameConfig.coral),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: detail == null
                  ? Text(
                      label,
                      style: TextStyle(
                        color: s.text,
                        fontWeight: FontWeight.w700,
                        fontFamily: AppFonts.bodyFor(s),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            color: s.text,
                            fontWeight: FontWeight.w700,
                            fontFamily: AppFonts.bodyFor(s),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          detail!,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: s.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            fontFamily: AppFonts.bodyFor(s),
                          ),
                        ),
                      ],
                    ),
            ),
            Checkbox(
              value: value,
              activeColor: const Color(GameConfig.coral),
              visualDensity: VisualDensity.compact,
              onChanged: (v) => onChanged(v ?? false),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Master Intro Modal
// ═══════════════════════════════════════════════════════════════
class MasterIntroModal extends StatelessWidget {
  const MasterIntroModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return ModalShell(
      icon: '🏆🗺️',
      title: 'The Master Challenge',
      subtitle: 'Conquer five stages and defeat every boss',
      compact: MediaQuery.sizeOf(context).width < 360 ||
          MediaQuery.textScalerOf(context).scale(16) >= 28,
      actions: [
        NeoButton(
          label: 'I am Ready! 🗡️',
          color: GameConfig.coral,
          onPressed: gs.startMasterMode,
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.muted.toARGB32(),
          onPressed: () {
            _cancelMasterIntro(gs);
          },
        ),
      ],
      child: const _MasterIntroCopy(),
    );
  }
}

class _MasterIntroCopy extends StatelessWidget {
  const _MasterIntroCopy();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final stages = GameConfig.masterLevels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(GameConfig.mango).withValues(alpha: 0.16),
                const Color(GameConfig.mint).withValues(alpha: 0.10),
                const Color(GameConfig.sky).withValues(alpha: 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(GameConfig.mango).withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.mango).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('🏆', style: TextStyle(fontSize: 22)),
              ),
              const SizedBox(height: 8),
              Text(
                'Adventure Briefing',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.text,
                  fontFamily: AppFonts.headFor(s),
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Cross the map, defeat every boss, and unlock the treasure vault.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.text2,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 330 ||
                MediaQuery.textScalerOf(context).scale(16) >= 28;
            final stats = [
              const _MasterBriefStat(
                icon: '🗺️',
                label: 'Journey',
                value: '5 stages',
                color: GameConfig.sky,
              ),
              const _MasterBriefStat(
                icon: '⚔️',
                label: 'Quest',
                value: 'Beat each boss',
                color: GameConfig.mango,
              ),
              const _MasterBriefStat(
                icon: '♥',
                label: 'Lives',
                value: '3 hearts',
                color: GameConfig.coral,
              ),
            ];
            return stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < stats.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        stats[i],
                      ],
                    ],
                  )
                : Row(
                    children: [
                      for (var i = 0; i < stats.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: stats[i]),
                      ],
                    ],
                  );
          },
        ),
        const SizedBox(height: 14),
        _ModalSectionLabel(
          icon: Icons.route_rounded,
          label: 'BOSS ROUTE',
          color: GameConfig.coral,
          settings: s,
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: s.surface2.withValues(alpha: s.dark ? 0.80 : 0.58),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: s.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.82),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compactRoute = constraints.maxWidth < 330 ||
                  MediaQuery.textScalerOf(context).scale(16) >= 28;
              final chips = [
                for (var i = 0; i < stages.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: s.muted,
                        size: 18,
                      ),
                    ),
                  _StageChip(index: i + 1, boss: stages[i].boss),
                ],
              ];
              return compactRoute
                  ? Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 2,
                      runSpacing: 6,
                      children: chips,
                    )
                  : SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: chips,
                        ),
                      ),
                    );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(GameConfig.coral)
                .withValues(alpha: s.dark ? 0.10 : 0.065),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(GameConfig.coral).withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.favorite_rounded,
                size: 20,
                color: Color(GameConfig.coral),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Answer enough questions before your hearts run out.',
                  style: TextStyle(
                    color: s.text2,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MasterBriefStat extends StatelessWidget {
  const _MasterBriefStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final String icon;
  final String label;
  final String value;
  final int color;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accent = Color(color);

    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: s.dark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22, height: 1)),
          const SizedBox(height: 6),
          Text(
            '$label:',
            maxLines: 2,
            softWrap: true,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: label == 'Lives' ? accent : s.text,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.bodyFor(s),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageChip extends StatelessWidget {
  const _StageChip({required this.index, required this.boss});

  final int index;
  final String boss;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(GameConfig.coral)
            .withValues(alpha: s.dark ? 0.11 : 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(GameConfig.coral).withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        '$index $boss',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: s.text,
          fontSize: 14,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Daily Boss Modal
// ═══════════════════════════════════════════════════════════════
class DailyBossModal extends StatelessWidget {
  const DailyBossModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final b = gs.dailyBoss;
    if (b == null) return const SizedBox.shrink();
    final s = context.watch<SettingsService>();

    return ModalShell(
      icon: b.icon,
      title: b.name,
      subtitle: "Today's challenge",
      actions: [
        NeoButton(
          label: "Fight Today's Boss",
          color: GameConfig.coral,
          onPressed: gs.startDailyBoss,
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.muted.toARGB32(),
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(GameConfig.coral)
                      .withValues(alpha: s.dark ? 0.11 : 0.07),
                  const Color(GameConfig.mango)
                      .withValues(alpha: s.dark ? 0.08 : 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: const Color(GameConfig.coral).withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        const Color(GameConfig.coral).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text(b.icon, style: const TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    b.desc,
                    style: TextStyle(
                      color: s.text2,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ModalSectionLabel(
            icon: Icons.flag_rounded,
            label: 'Mission',
            color: GameConfig.sky,
            settings: s,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.calculate_rounded,
                  label: 'Operation',
                  value: _bossTypeLabel(b.type),
                  color: GameConfig.sky,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Difficulty',
                  value: _titleCase(b.diff),
                  color: GameConfig.mango,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.tag_rounded,
                  label: 'Numbers',
                  value: _numTypeLabel(b.numType),
                  color: GameConfig.grape,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ModalSectionLabel(
            icon: Icons.rule_rounded,
            label: 'Rules',
            color: GameConfig.coral,
            settings: s,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Goal',
                  value: '${b.goal} correct answers',
                  color: GameConfig.mint,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.favorite_rounded,
                  label: 'Lives',
                  value: '3 hearts',
                  color: GameConfig.coral,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DailyBossMetric(
                  icon: Icons.timer_outlined,
                  label: 'Time',
                  value: '${b.time}s each',
                  color: GameConfig.sky,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Defeat the boss by answering enough questions correctly. Wrong answers or timeouts cost hearts. Reach the goal before your hearts run out to win.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          _DailyBossStatusCard(
            claimed: gs.isDailyBossClaimedToday,
            reward: b.reward,
          ),
        ],
      ),
    );
  }
}

class _ModalSectionLabel extends StatelessWidget {
  const _ModalSectionLabel({
    required this.icon,
    required this.label,
    required this.color,
    required this.settings,
  });

  final IconData icon;
  final String label;
  final int color;
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    final accent = Color(color);
    return Row(
      children: [
        Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: accent),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            softWrap: true,
            style: TextStyle(
              color: settings.text,
              fontFamily: AppFonts.headFor(settings),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.9,
            ),
          ),
        ),
      ],
    );
  }
}

class DailyMentalMathModal extends StatelessWidget {
  const DailyMentalMathModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final profile = gs.dailyMentalMathProfile;
    final record = gs.currentDailyMentalMathRecord;
    final cleared = gs.isDailyMentalMathClearedToday;
    final s = context.watch<SettingsService>();
    return ModalShell(
      icon: '🧠⚡',
      title: 'DAILY IQ SPARK',
      subtitle: "Today's challenge",
      actions: [
        NeoButton(
          key: const Key('daily-mental-math-start'),
          label: record?.bestGrade == null
              ? "Start Today's Challenge"
              : 'Improve Your Best',
          color: GameConfig.grape,
          onPressed: gs.startDailyMentalMath,
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.muted.toARGB32(),
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DailyBossMetric(
            icon: Icons.calculate_rounded,
            label: 'Operation',
            value: profile.operationLabel,
            color: GameConfig.sky,
          ),
          const SizedBox(height: 8),
          _DailyBossMetric(
            icon: Icons.tag_rounded,
            label: 'Number Type',
            value: profile.numberType.label,
            color: GameConfig.grape,
          ),
          const SizedBox(height: 12),
          _DailyBossMetric(
            icon: Icons.local_fire_department_rounded,
            label: 'Daily Focus',
            value: '${profile.focus.label} • ${profile.focus.target}',
            color: GameConfig.mango,
          ),
          const SizedBox(height: 8),
          _DailyBossMetric(
            icon: Icons.flag_rounded,
            label: 'Goal',
            value: 'Reach +10 Momentum',
            color: GameConfig.mint,
          ),
          const SizedBox(height: 8),
          _DailyBossMetric(
            icon: Icons.monetization_on_rounded,
            label: 'Reward',
            value: '50 Coins',
            color: GameConfig.coin,
          ),
          const SizedBox(height: 12),
          _DailyBossStatusCard(
            claimed: cleared,
            reward: GameState.dailyMentalMathRewardCoins,
            availableStatus: 'AVAILABLE',
          ),
          if (record?.bestGrade != null) ...[
            const SizedBox(height: 10),
            Text(
              gs.isDailyMentalMathPerfectDay
                  ? '★ PERFECT DAY'
                  : "TODAY'S BEST • Grade ${record!.bestGrade!.label}",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: s.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyBossMetric extends StatelessWidget {
  const _DailyBossMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final int color;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accent = Color(color);

    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: s.dark ? 0.09 : 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.17)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.muted,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: label == 'Lives' ? accent : s.text,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                fontFamily: AppFonts.bodyFor(s),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyBossStatusCard extends StatelessWidget {
  const _DailyBossStatusCard({
    required this.claimed,
    required this.reward,
    this.availableStatus = 'Ready to fight',
  });

  final bool claimed;
  final int reward;
  final String availableStatus;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accent =
        claimed ? const Color(GameConfig.mint) : const Color(GameConfig.coin);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: s.dark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.23)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              claimed ? '✓' : '🪙',
              style: TextStyle(
                color: claimed ? accent : null,
                fontSize: claimed ? 24 : 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  claimed ? 'Reward claimed today' : '🪙 $reward',
                  style: TextStyle(
                    color: s.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  claimed
                      ? 'Cleared today. Replay for practice.'
                      : availableStatus,
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            claimed ? Icons.check_circle_rounded : Icons.bolt_rounded,
            color: accent,
            size: 22,
          ),
        ],
      ),
    );
  }
}

class _ReportRow {
  const _ReportRow(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;
}

class _ReportBox extends StatelessWidget {
  const _ReportBox({required this.rows, this.responsive = false});
  final List<_ReportRow> rows;
  final bool responsive;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.9 : 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.border, width: 1.5),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _ReportBoxRow(row: rows[i], responsive: responsive),
            if (i != rows.length - 1)
              Divider(height: 1, color: s.border.withValues(alpha: 0.72)),
          ],
        ],
      ),
    );
  }
}

class _ReportBoxRow extends StatelessWidget {
  const _ReportBoxRow({required this.row, required this.responsive});
  final _ReportRow row;
  final bool responsive;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    if (responsive) {
      return LayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
        if (scale > 1.3 &&
            constraints.maxWidth < 240 * scale &&
            _compactResultLayout(context) &&
            !row.value.contains('\n') &&
            row.value.length <= 12) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: SetupWordFitText(
                    row.label,
                    style: TextStyle(
                      color: s.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFamily: AppFonts.bodyFor(s),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: SetupWordFitText(
                    row.value,
                    textAlign: TextAlign.right,
                    style: _reportValueStyle(s, row),
                  ),
                ),
              ],
            ),
          );
        }
        if (scale > 1.3 && constraints.maxWidth < 240 * scale) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SetupWordFitText(
                  row.label,
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppFonts.bodyFor(s),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: SetupWordFitText(
                    row.value,
                    textAlign: TextAlign.right,
                    style: _reportValueStyle(s, row),
                  ),
                ),
              ],
            ),
          );
        }
        return _horizontal(s);
      });
    }
    return _horizontal(s);
  }

  Widget _horizontal(SettingsService s) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                row.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: s.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: AppFonts.bodyFor(s),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              row.value,
              textAlign: TextAlign.right,
              softWrap: true,
              style: _reportValueStyle(s, row),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _reportValueStyle(SettingsService s, _ReportRow row) {
    return TextStyle(
      color: row.color ?? s.text,
      fontSize: 13,
      fontWeight: FontWeight.w800,
      height: 1.25,
      fontFamily: AppFonts.bodyFor(s),
    );
  }
}

String _bossTypeLabel(String value) =>
    value == 'mixed' ? 'Mixed Operations' : _titleCase(value);

String _numTypeLabel(String value) {
  return switch (value) {
    'natural' => 'Natural',
    'integers' => 'Integers',
    'rationals' => 'Rationals',
    'mixed' => 'Mixed',
    _ => _titleCase(value),
  };
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split(RegExp(r'[\s_-]+'))
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');
}

// ═══════════════════════════════════════════════════════════════
// Stage Cleared Modal
// ═══════════════════════════════════════════════════════════════
class StageClearedModal extends StatelessWidget {
  const StageClearedModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final cleared = gs.clearedMasterLevel;
    final next = gs.nextMasterLevel;
    final s = context.watch<SettingsService>();

    return ModalShell(
      icon: '🌟',
      title: cleared == null ? 'Stage Cleared!' : '${cleared.name} Cleared! 🌟',
      subtitle: next == null ? 'Adventure complete' : 'The journey continues',
      actions: [
        NeoButton(
          label: next == null ? 'Continue' : 'Enter ${next.name}',
          color: GameConfig.coral,
          onPressed: gs.advanceStage,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(GameConfig.mango)
                      .withValues(alpha: s.dark ? 0.14 : 0.12),
                  const Color(GameConfig.coral)
                      .withValues(alpha: s.dark ? 0.10 : 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(GameConfig.mango).withValues(alpha: 0.24),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: s.dark ? 0.08 : 0.66),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: s.dark ? 0.10 : 0.76,
                      ),
                    ),
                  ),
                  child: const Text('🏆', style: TextStyle(fontSize: 31)),
                ),
                const SizedBox(height: 11),
                Text(
                  cleared?.story ??
                      'You defeated the boss! The next stage awaits...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: s.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 11),
            _ResultInfoStrip(
              icon: Icons.flag_rounded,
              label: 'Upcoming stage',
              value: next.name,
              accent: const Color(GameConfig.coral),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Win Modal
// ═══════════════════════════════════════════════════════════════
class WinModal extends StatelessWidget {
  const WinModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final compact = _compactResultLayout(context);
    final p1 = gs.p[1];
    final p2 = gs.p[2];
    final mentalMathResult = gs.mentalMathResultSummary;
    final canReplay =
        !(gs.rt.challenge == Operation.dailyBoss && gs.rt.dailyBossWon);

    return ModalShell(
      icon: mentalMathResult?.avatarEmoji ?? gs.resultIcon,
      title: mentalMathResult == null
          ? gs.resultTitle
          : mentalMathResult.dailyFocus == null
              ? 'IQ SPARK'
              : 'DAILY IQ SPARK',
      subtitle: mentalMathResult?.terminalTitle ?? 'Round complete',
      maxHeight: compact ? 720 : 650,
      compact: compact,
      actions: [
        if (canReplay)
          NeoButton(
            label: 'Replay',
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 12)
                : null,
            color: GameConfig.mint,
            onPressed: gs.replayGame,
          ),
        NeoButton(
          label: gs.isOperationQuest ? 'Quest Map' : 'Main Menu',
          padding: compact
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 12)
              : null,
          outlined: true,
          color: GameConfig.coral,
          onPressed: gs.isOperationQuest
              ? gs.returnToOperationQuestMap
              : gs.quitToMenu,
        ),
      ],
      child: mentalMathResult == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (gs.resultDescription.isNotEmpty) ...[
                  _ResultHeroMessage(
                    icon: gs.resultIcon,
                    message: gs.resultDescription,
                    compact: compact,
                  ),
                  SizedBox(height: compact ? 6 : 12),
                ],
                if (gs.activePlayers == 2 && gs.activeMode == GameMode.standard)
                  _CompareResultReport(p1: p1, p2: p2)
                else
                  _SingleResultReport(player: p1),
                if (p1.maxStreak > 0) ...[
                  const SizedBox(height: 10),
                  _ResultInfoStrip(
                    icon: Icons.local_fire_department_rounded,
                    label: 'Best streak',
                    value: '${p1.maxStreak}',
                    accent: const Color(GameConfig.mango),
                  ),
                ],
                if (gs.newlyUnlocked.isNotEmpty) ...[
                  SizedBox(height: compact ? 6 : 12),
                  _NewAchievementsCard(achievements: gs.newlyUnlocked),
                ],
              ],
            )
          : _MentalMathResultReport(summary: mentalMathResult),
    );
  }
}

class _MentalMathResultReport extends StatelessWidget {
  const _MentalMathResultReport({required this.summary});

  final MentalMathResultSummary summary;

  @override
  Widget build(BuildContext context) {
    String seconds(int? milliseconds) => milliseconds == null
        ? '—'
        : '${(milliseconds / 1000).toStringAsFixed(1)}s';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultHeroMessage(icon: summary.avatarEmoji, message: summary.message),
        const SizedBox(height: 12),
        if (summary.trainingArenaPracticeAreas != null) ...[
          _ResultPanel(
            title: 'Training Arena',
            icon: '🎯',
            child: _ReportBox(
              responsive: true,
              rows: [
                _ReportRow(
                  'Practice Areas',
                  summary.trainingArenaPracticeAreas!
                      .map((operation) => operation.label)
                      .join('\n'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (summary.dailyFocus != null) ...[
          _ResultPanel(
            title: 'Daily Focus',
            icon: '🎯',
            child: _ReportBox(
              responsive: true,
              rows: [
                _ReportRow('Focus', summary.dailyFocus!.label),
                _ReportRow(
                  'Status',
                  summary.currentRunFocusMet ? '✓ COMPLETE' : 'Not completed',
                ),
                _ReportRow('Focus Grade', summary.focusGrade!.label),
                _ReportRow(
                  "Today's Best",
                  'Grade ${summary.todaysBestGrade!.label}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (summary.isNewDailyBest)
            const _ResultHeroMessage(icon: '⭐', message: 'NEW DAILY BEST!'),
          if (summary.dailyRewardAmountGranted > 0)
            _ResultHeroMessage(
              icon: '🪙',
              message: '+${summary.dailyRewardAmountGranted} COINS',
            )
          else if (summary.dailyRewardAlreadyClaimed)
            const _ResultHeroMessage(
              icon: '✓',
              message: 'DAILY REWARD ALREADY CLAIMED',
            )
          else
            const _ResultHeroMessage(
              icon: '🎯',
              message: 'REACH +10 MOMENTUM TO EARN TODAY\'S REWARD',
            ),
          if (summary.perfectDay)
            const _ResultHeroMessage(icon: '★', message: '★ PERFECT DAY ★'),
          const SizedBox(height: 12),
        ],
        _ResultPanel(
          title: 'Session Metrics',
          icon: '📊',
          child: _ReportBox(
            responsive: true,
            rows: [
              _ReportRow('Peak Momentum', '+${summary.peakMomentum}'),
              _ReportRow('Best Streak', '${summary.bestStreak}'),
              _ReportRow('Accuracy', '${summary.accuracyPercent}%'),
              _ReportRow(
                  'Average Response Time', seconds(summary.averageResponseMs)),
              _ReportRow('Fastest Answer', seconds(summary.fastestAnswerMs)),
              _ReportRow('Facts Recovered', '${summary.factsRecovered}'),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultHeroMessage extends StatelessWidget {
  const _ResultHeroMessage({
    required this.icon,
    required this.message,
    this.compact = false,
  });

  final String icon;
  final String message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 14,
        vertical: compact ? 7 : 12,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.coral)
                .withValues(alpha: s.dark ? 0.11 : 0.08),
            const Color(GameConfig.mango)
                .withValues(alpha: s.dark ? 0.09 : 0.07),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(GameConfig.coral).withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 30 : 42,
            height: compact ? 30 : 42,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: s.dark ? 0.07 : 0.62),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: MediaQuery.withNoTextScaling(
                  child: Text(icon, style: const TextStyle(fontSize: 23)),
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 6 : 10),
          Expanded(
            child: SetupWordFitText(
              message,
              textAlign: TextAlign.left,
              style: TextStyle(
                color: s.text,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 13 : null,
                height: compact ? 1.15 : 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleResultReport extends StatelessWidget {
  const _SingleResultReport({required this.player});

  final PlayerState player;

  @override
  Widget build(BuildContext context) {
    final wrong = player.total - player.correct - player.skipped;
    return _ResultPanel(
      title: "${player.name}'s Report",
      icon: '📊',
      child: Column(
        children: [
          _ReportBox(
            responsive: true,
            rows: [
              _ReportRow('Final Score', '${player.score}'),
              _ReportRow('Accuracy', '${player.accuracy.round()}%'),
              _ReportRow(
                '✓ Correct',
                '${player.correct}',
                color: const Color(GameConfig.mint),
              ),
              _ReportRow(
                '✗ Wrong',
                '$wrong',
                color: const Color(GameConfig.punch),
              ),
              _ReportRow('Skipped', '${player.skipped}'),
              _ReportRow(
                'Time Bonus',
                '${player.bonus}pts',
                color: const Color(GameConfig.grape),
              ),
              _ReportRow('Best Streak', '${player.maxStreak}'),
              _ReportRow(
                'Avg Time',
                '${(player.avgMs / 1000).toStringAsFixed(1)}s',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareResultReport extends StatelessWidget {
  const _CompareResultReport({required this.p1, required this.p2});

  final PlayerState p1;
  final PlayerState p2;

  @override
  Widget build(BuildContext context) {
    return _ResultPanel(
      title: 'Head-to-Head Report',
      icon: '⚔️',
      child: Column(
        children: [
          _CompareResultRow('Stat', p1.name, p2.name, header: true),
          _CompareResultRow('Score', '${p1.score}', '${p2.score}'),
          _CompareResultRow(
            'Accuracy',
            '${p1.accuracy.round()}%',
            '${p2.accuracy.round()}%',
          ),
          _CompareResultRow(
            '✓ Correct',
            '${p1.correct}',
            '${p2.correct}',
            color: const Color(GameConfig.mint),
          ),
          _CompareResultRow(
            '✗ Wrong',
            '${_wrongCount(p1)}',
            '${_wrongCount(p2)}',
            color: const Color(GameConfig.punch),
          ),
          _CompareResultRow('Skipped', '${p1.skipped}', '${p2.skipped}'),
          _CompareResultRow(
            'Avg Time',
            '${(p1.avgMs / 1000).toStringAsFixed(1)}s',
            '${(p2.avgMs / 1000).toStringAsFixed(1)}s',
          ),
        ],
      ),
    );
  }

  int _wrongCount(PlayerState player) =>
      player.total - player.correct - player.skipped;
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final String icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.84 : 0.62),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: s.dark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.82),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(GameConfig.sky).withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: MediaQuery.withNoTextScaling(
                      child: Text(icon, style: const TextStyle(fontSize: 18)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: SetupWordFitText(
                  title,
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          child,
        ],
      ),
    );
  }
}

class _CompareResultRow extends StatelessWidget {
  const _CompareResultRow(
    this.label,
    this.first,
    this.second, {
    this.header = false,
    this.color,
  });

  final String label;
  final String first;
  final String second;
  final bool header;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final style = TextStyle(
      color: color ?? s.text,
      fontSize: 12.5,
      fontWeight: header ? FontWeight.w900 : FontWeight.w700,
      fontFamily: AppFonts.bodyFor(s),
      height: 1.2,
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: s.border.withValues(alpha: 0.42)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SetupWordFitText(label, style: style)),
          Expanded(
            child: SetupWordFitText(first,
                textAlign: TextAlign.center, style: style),
          ),
          Expanded(
            child: SetupWordFitText(second,
                textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow(this.a, this.b, this.c, this.d, {this.header = false});

  final String a;
  final String b;
  final String c;
  final String d;
  final bool header;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final style = TextStyle(
      color: header ? s.muted : s.text,
      fontSize: 11.5,
      fontWeight: header ? FontWeight.w900 : FontWeight.w700,
      fontFamily: AppFonts.bodyFor(s),
      height: 1.2,
      letterSpacing: header ? 0.7 : 0,
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: s.border.withValues(alpha: 0.38)),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: _fitCell(a, style, TextAlign.left)),
          Expanded(child: _fitCell(b, style, TextAlign.center)),
          Expanded(child: _fitCell(c, style, TextAlign.center)),
          Expanded(child: _fitCell(d, style, TextAlign.right)),
        ],
      ),
    );
  }

  Widget _fitCell(String text, TextStyle style, TextAlign align) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: switch (align) {
        TextAlign.right => Alignment.centerRight,
        TextAlign.center => Alignment.center,
        _ => Alignment.centerLeft,
      },
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: align,
        style: style,
      ),
    );
  }
}

class _ResultInfoStrip extends StatelessWidget {
  const _ResultInfoStrip({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 320 ||
              MediaQuery.textScalerOf(context).scale(12) > 15;
          final labelText = Text(
            label,
            softWrap: true,
            style: TextStyle(
              color: s.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          );
          final valueText = Text(
            value,
            softWrap: true,
            maxLines: stacked ? 3 : 2,
            overflow: TextOverflow.visible,
            style: TextStyle(
              color: s.text,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          );
          return Row(
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [labelText, const SizedBox(height: 2), valueText],
                      )
                    : labelText,
              ),
              if (!stacked) ...[
                const SizedBox(width: 8),
                Flexible(child: valueText),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NewAchievementsCard extends StatelessWidget {
  const _NewAchievementsCard({required this.achievements});

  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.coin).withValues(alpha: 0.14),
            const Color(GameConfig.mango).withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(GameConfig.coin).withValues(alpha: 0.32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '🎉 Achievements Unlocked!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontFamily: AppFonts.headFor(s),
            ),
          ),
          const SizedBox(height: 8),
          for (final a in achievements)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: s.surface.withValues(alpha: s.dark ? 0.52 : 0.70),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${a.icon} ${a.name}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.text,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Quit Confirm Modal
// ═══════════════════════════════════════════════════════════════
class QuitConfirmModal extends StatelessWidget {
  const QuitConfirmModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return ModalShell(
      icon: '❌',
      title: 'Quit Game?',
      subtitle: 'Leave the current round',
      actions: [
        NeoButton(
          label: 'Yes, Quit',
          color: GameConfig.punch,
          onPressed: gs.quitToMenu,
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.muted.toARGB32(),
          onPressed: gs.closeModal,
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(GameConfig.punch).withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(GameConfig.punch).withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(GameConfig.punch).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Color(GameConfig.punch),
                size: 25,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Your current progress will be lost. Are you sure?',
                style: TextStyle(
                  color: s.text,
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// High Score Modal
// ═══════════════════════════════════════════════════════════════
class HighScoreModal extends StatelessWidget {
  const HighScoreModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      icon: '🏆',
      title: 'Hall of Fame',
      subtitle: 'Your best Math Challenge runs',
      maxHeight: 570,
      actions: [
        NeoButton(
          label: 'Close',
          autofocus: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: gs.highScores.isEmpty
          ? const _EmptyModalState(
              icon: '🏁',
              title: 'No scores yet. Play a game!',
              message: 'Your best completed runs will appear here.',
            )
          : _HallOfFameTable(scores: gs.highScores),
    );
  }
}

class _HallOfFameTable extends StatelessWidget {
  const _HallOfFameTable({required this.scores});

  final List<HighScore> scores;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 7),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.84 : 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(GameConfig.coin).withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        children: [
          _ResultRow('Name', 'Score', 'Mode', 'Date', header: true),
          for (final score in scores)
            _ResultRow(
              score.name,
              '${score.score}',
              [
                score.mode.label,
                if (score.difficulty != null) score.difficulty!.label,
                score.answerStyle.label,
              ].join(' · '),
              score.date.length >= 5 ? score.date.substring(5) : score.date,
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Achievements Modal
// ═══════════════════════════════════════════════════════════════
class AchievementsModal extends StatelessWidget {
  const AchievementsModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final unlockedCount = GameConfig.achievementsDef
        .where((a) => gs.achievements[a.id] == true)
        .length;

    return ModalShell(
      icon: '🎯',
      title: 'Achievements',
      subtitle:
          '$unlockedCount / ${GameConfig.achievementsDef.length} unlocked',
      maxHeight: 560,
      actions: [
        NeoButton(
          label: 'Close',
          autofocus: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AchievementProgressHero(
            unlocked: unlockedCount,
            total: GameConfig.achievementsDef.length,
          ),
          const SizedBox(height: 10),
          for (final a in GameConfig.achievementsDef)
            _AchievementCard(
              achievement: a,
              unlocked: gs.achievements[a.id] == true,
            ),
        ],
      ),
    );
  }
}

class _AchievementProgressHero extends StatelessWidget {
  const _AchievementProgressHero({
    required this.unlocked,
    required this.total,
  });

  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final progress = total == 0 ? 0.0 : unlocked / total;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.mint)
                .withValues(alpha: s.dark ? 0.11 : 0.09),
            const Color(GameConfig.sky).withValues(alpha: s.dark ? 0.08 : 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(GameConfig.mint).withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(GameConfig.mint).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Text('🏅', style: TextStyle(fontSize: 25)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$unlocked of $total unlocked',
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: s.surface.withValues(alpha: 0.65),
                    color: const Color(GameConfig.mint),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    required this.achievement,
    required this.unlocked,
  });

  final Achievement achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: unlocked
            ? s.surface2.withValues(alpha: s.dark ? 0.88 : 0.70)
            : s.surface2.withValues(alpha: s.dark ? 0.50 : 0.40),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked
              ? const Color(GameConfig.mint).withValues(alpha: 0.32)
              : s.border.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: unlocked
                  ? const Color(GameConfig.mint).withValues(alpha: 0.10)
                  : s.surface.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Opacity(
              opacity: unlocked ? 1 : 0.30,
              child: Text(
                achievement.icon,
                style: const TextStyle(fontSize: 25),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.name,
                  style: TextStyle(
                    color: unlocked ? s.text : s.muted,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  achievement.desc,
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: unlocked
                  ? const Color(GameConfig.mint).withValues(alpha: 0.10)
                  : s.surface.withValues(alpha: 0.38),
              shape: BoxShape.circle,
            ),
            child: Icon(
              unlocked ? Icons.check_rounded : Icons.lock_outline_rounded,
              size: 18,
              color: unlocked ? const Color(GameConfig.mint) : s.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Tutorial Modal
// ═══════════════════════════════════════════════════════════════
class TutorialModal extends StatelessWidget {
  const TutorialModal({super.key, required this.gs});
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return ModalShell(
      icon: '❓',
      title: 'How to Play',
      subtitle: 'Everything you need for your next challenge',
      maxHeight: 610,
      actions: [
        NeoButton(
          label: 'Got it!',
          autofocus: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TutorialSection(
            icon: '🎯',
            title: 'How to play',
            body:
                'Answer math questions, earn coins, unlock rewards, and beat bosses.',
          ),
          _TutorialSection(
            icon: '👾',
            title: 'Boss fights',
            body:
                'Defeat the boss by answering enough questions correctly. Wrong answers or timeouts cost hearts. Reach the goal before your hearts run out to win.',
          ),
          _TutorialSection(
            icon: '❤️',
            title: 'Hearts',
            body:
                'Hearts protect you in boss and survival challenges. Lose all hearts and the challenge ends.',
          ),
          _TutorialSection(
            icon: '🪙',
            title: 'Coins',
            body:
                'Earn coins by playing, beating bosses, claiming daily rewards, and completing challenges. Use coins to unlock avatars, hats, number types, and power-ups.',
          ),
          _TutorialSection(
            icon: '⚡',
            title: 'Power-ups',
            body:
                'Power-ups can help during tough questions. Use them carefully when the boss gets stronger.',
          ),
          _TutorialSection(
            icon: '🧠',
            title: 'Practice',
            body:
                'Practice addition, subtraction, multiplication, and division through quick challenges and boss battles.',
          ),
          _TutorialSection(
            icon: '🎮',
            title: 'Game Modes',
            body: '• Standard: Answer questions before time runs out\n'
                '• Blitz ⚡: 60 seconds — answer as many as possible\n'
                '• Death 💀: One wrong answer = Game Over!\n'
                '• Master 🏆: Story mode with boss battles\n'
                '• Survival 💪: 3 hearts, endless questions — difficulty rises every 5 correct\n'
                '• Combo 🔥: Build streaks for bigger multipliers',
          ),
          _TutorialSection(
            icon: '🔢',
            title: 'Number Types',
            body: '• Natural: 1, 2, 3, …\n'
                '• Integers: includes negatives\n'
                '• Rationals: decimal numbers',
            last: true,
          ),
        ],
      ),
    );
  }
}

class _TutorialSection extends StatelessWidget {
  const _TutorialSection({
    required this.icon,
    required this.title,
    required this.body,
    this.last = false,
  });

  final String icon;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      margin: EdgeInsets.only(bottom: last ? 0 : 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.76 : 0.54),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: s.dark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.74),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(GameConfig.coral).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(icon, style: const TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyModalState extends StatelessWidget {
  const _EmptyModalState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final String icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.72 : 0.50),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.border.withValues(alpha: 0.60)),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.text,
              fontWeight: FontWeight.w900,
              fontFamily: AppFonts.headFor(s),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.muted,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Avatar Builder Modal
// ═══════════════════════════════════════════════════════════════
class AvatarBuilderModal extends StatefulWidget {
  const AvatarBuilderModal({super.key, required this.gs});
  final GameState gs;

  @override
  State<AvatarBuilderModal> createState() => _AvatarBuilderModalState();
}

class _AvatarBuilderModalState extends State<AvatarBuilderModal> {
  final _editorKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final gs = widget.gs;
    final s = context.watch<SettingsService>();
    return ModalShell(
      icon: '🎨',
      title: 'Avatar Builder',
      subtitle: 'Create a look that feels like you',
      maxHeight: 700,
      scrollChild: false,
      ownedBodyScrollKey: const Key('avatar-builder-compact-scroll'),
      compact: MediaQuery.sizeOf(context).height < 520,
      actions: [
        NeoButton(
          label: 'Save Avatar',
          color: GameConfig.coral,
          onPressed: gs.saveCustomAvatar,
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.muted.toARGB32(),
          onPressed: gs.closeModal,
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep the editor's single owner scrollable whenever the modal body
          // cannot fit the preview, tabs, picker, and action footer together.
          final inWholeShellScroll = !constraints.hasBoundedHeight;
          final highTextScale =
              MediaQuery.textScalerOf(context).scale(16) >= 28;
          final compact = inWholeShellScroll ||
              (highTextScale &&
                  constraints.hasBoundedHeight &&
                  constraints.maxHeight > 1 &&
                  constraints.maxHeight < 520) ||
              MediaQuery.sizeOf(context).height < 520;
          final editor = _AvatarBuilderEditor(
            key: _editorKey,
            gs: gs,
            settings: s,
            compact: compact,
          );

          return compact && !inWholeShellScroll
              ? SingleChildScrollView(
                  key: const Key('avatar-builder-compact-scroll'),
                  child: editor,
                )
              : editor;
        },
      ),
    );
  }
}

class _AvatarBuilderEditor extends StatelessWidget {
  const _AvatarBuilderEditor({
    super.key,
    required this.gs,
    required this.settings,
    required this.compact,
  });

  final GameState gs;
  final SettingsService settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final picker = TabBarView(
      key: const Key('avatar-builder-picker'),
      children: [
        _AvatarPickerPanel(
          icon: '🐾',
          title: 'Choose your base',
          hint: 'Start with your favorite character.',
          child: _AvatarButtonGrid(
            key: const Key('avatar-base-grid'),
            items: gs.availableAvatarBases,
            selected: gs.builderAvatar.base,
            onTap: gs.setBuilderBase,
          ),
        ),
        _AvatarPickerPanel(
          icon: '🎩',
          title: 'Pick a hat',
          hint: 'Add a little personality on top.',
          child: _AvatarButtonGrid(
            key: const Key('avatar-hat-grid'),
            items: [
              '',
              ...gs.availableAvatarHats.where((hat) => hat.isNotEmpty)
            ],
            selected: gs.builderAvatar.hat,
            emptyLabel: '🚫',
            onTap: gs.setBuilderHat,
          ),
        ),
        _AvatarPickerPanel(
          icon: '🎒',
          title: 'Choose an accessory',
          hint: 'Finish the look with an extra detail.',
          child: _AvatarButtonGrid(
            key: const Key('avatar-accessory-grid'),
            items: [
              '',
              ...GameConfig.avatarAccessories
                  .where((accessory) => accessory.isNotEmpty),
            ],
            selected: gs.builderAvatar.accessory,
            emptyLabel: '🚫',
            onTap: gs.setBuilderAccessory,
          ),
        ),
        _AvatarPickerPanel(
          icon: '🎨',
          title: 'Choose a color',
          hint: 'Give your avatar a signature backdrop.',
          child: _AvatarColorGrid(
            key: const Key('avatar-color-grid'),
            gs: gs,
          ),
        ),
      ],
    );

    return DefaultTabController(
      length: 4,
      child: Column(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AvatarBuilderPreview(gs: gs, settings: settings),
          const SizedBox(height: 12),
          Container(
            key: const Key('avatar-builder-tabs'),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: settings.surface2.withValues(
                alpha: settings.dark ? 0.90 : 0.64,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: settings.dark
                    ? Colors.white.withValues(alpha: 0.09)
                    : Colors.white.withValues(alpha: 0.86),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const TabBar(
              labelPadding: EdgeInsets.zero,
              tabs: [
                Tab(child: AvatarBuilderTabLabel(icon: '🐾', label: 'Base')),
                Tab(child: AvatarBuilderTabLabel(icon: '🎩', label: 'Hat')),
                Tab(
                  child: AvatarBuilderTabLabel(
                    icon: '🎒',
                    label: 'Accessory',
                  ),
                ),
                Tab(child: AvatarBuilderTabLabel(icon: '🎨', label: 'Color')),
              ],
              labelColor: Colors.white,
              unselectedLabelColor: Color(GameConfig.mutedLight),
              indicator: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(GameConfig.coral),
                    Color(0xFFD4681A),
                  ],
                ),
                borderRadius: BorderRadius.all(Radius.circular(15)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33F05B42),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
            ),
          ),
          const SizedBox(height: 10),
          if (compact)
            SizedBox(height: 300, child: picker)
          else
            Expanded(child: picker),
        ],
      ),
    );
  }
}

class _AvatarBuilderPreview extends StatelessWidget {
  const _AvatarBuilderPreview({required this.gs, required this.settings});

  final GameState gs;
  final SettingsService settings;

  @override
  Widget build(BuildContext context) {
    final avatar = gs.builderAvatar;
    final bg = avatar.color == null ? null : _avatarBuilderColor(avatar.color!);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 380;
        final stageSize = compact ? 92.0 : 104.0;

        return Container(
          key: const Key('avatar-builder-preview'),
          width: double.infinity,
          padding: EdgeInsets.all(compact ? 12 : 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(GameConfig.coral)
                    .withValues(alpha: settings.dark ? 0.13 : 0.10),
                const Color(GameConfig.mango)
                    .withValues(alpha: settings.dark ? 0.10 : 0.08),
                const Color(GameConfig.sky)
                    .withValues(alpha: settings.dark ? 0.10 : 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: settings.dark
                  ? Colors.white.withValues(alpha: 0.09)
                  : Colors.white.withValues(alpha: 0.86),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: stageSize,
                height: stageSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg ??
                      settings.surface.withValues(
                        alpha: settings.dark ? 0.82 : 0.76,
                      ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: settings.dark ? 0.14 : 0.84,
                    ),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (bg ?? const Color(GameConfig.coral))
                          .withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: AvatarWidget(
                  avatar: AvatarData.custom(avatar),
                  size: stageSize - 14,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PLAYER ${gs.builderPid}',
                      maxLines: 1,
                      style: TextStyle(
                        color: const Color(GameConfig.coral),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Player ${gs.builderPid} Avatar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: settings.text,
                        fontFamily: AppFonts.headFor(settings),
                        fontSize: compact ? 18 : 20,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _AvatarPreviewSlot(value: avatar.hat),
                        _AvatarPreviewSlot(value: avatar.accessory),
                        _AvatarPreviewSlot(color: bg),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AvatarPreviewSlot extends StatelessWidget {
  const _AvatarPreviewSlot({
    this.value,
    this.color,
  });

  final String? value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final hasValue = value != null && value!.isNotEmpty;
    final hasColor = color != null;

    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasColor
            ? color
            : s.surface.withValues(alpha: s.dark ? 0.58 : 0.78),
        border: Border.all(
          color: hasColor
              ? Colors.white.withValues(alpha: 0.92)
              : Colors.white.withValues(alpha: s.dark ? 0.10 : 0.78),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: hasColor
                ? color!.withValues(alpha: 0.24)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: hasColor
          ? const Icon(
              Icons.check_rounded,
              size: 18,
              color: Colors.white,
            )
          : Text(
              hasValue ? value! : '🚫',
              style: const TextStyle(
                fontSize: 20,
                height: 1,
              ),
            ),
    );
  }
}

class _AvatarPickerPanel extends StatelessWidget {
  const _AvatarPickerPanel({
    required this.icon,
    required this.title,
    required this.hint,
    required this.child,
  });

  final String icon;
  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 8),
      decoration: BoxDecoration(
        color: s.surface2.withValues(alpha: s.dark ? 0.72 : 0.48),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: s.dark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.78),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(GameConfig.coral).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _AvatarButtonGrid extends StatelessWidget {
  const _AvatarButtonGrid({
    super.key,
    required this.items,
    required this.selected,
    required this.onTap,
    this.emptyLabel = '🚫',
  });

  final List<String> items;
  final String selected;
  final ValueChanged<String> onTap;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 340 ? 5 : 4;
        return GridView.builder(
          padding: const EdgeInsets.all(2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final item = items[i];
            return _AvatarChoiceButton(
              value: item,
              label: item.isEmpty ? emptyLabel : item,
              selected: selected == item,
              onTap: () => onTap(item),
            );
          },
        );
      },
    );
  }
}

class _AvatarChoiceButton extends StatelessWidget {
  const _AvatarChoiceButton({
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: s.duration(160),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(
                    colors: [
                      const Color(GameConfig.coral).withValues(alpha: 0.18),
                      const Color(GameConfig.mango).withValues(alpha: 0.14),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: selected
                ? null
                : s.surface.withValues(alpha: s.dark ? 0.48 : 0.72),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? const Color(GameConfig.coral)
                  : Colors.white.withValues(alpha: s.dark ? 0.08 : 0.78),
              width: selected ? 2 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? const Color(GameConfig.coral).withValues(alpha: 0.20)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: selected ? 12 : 7,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: value.isEmpty ? s.muted : null,
                  fontSize: value.isEmpty ? 20 : 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (selected)
                Positioned(
                  right: 5,
                  top: 5,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: const BoxDecoration(
                      color: Color(GameConfig.coral),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarColorGrid extends StatelessWidget {
  const _AvatarColorGrid({super.key, required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 340 ? 6 : 5;
        final colors = [
          null,
          ...GameConfig.avatarColors.whereType<String>(),
        ];
        return GridView.builder(
          padding: const EdgeInsets.all(4),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: colors.length,
          itemBuilder: (_, i) {
            final color = colors[i];
            final selected = gs.builderAvatar.color == color;
            final parsed = color == null ? null : _avatarBuilderColor(color);
            return Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => gs.setBuilderColor(color),
                child: AnimatedContainer(
                  duration: s.duration(160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: parsed ??
                        s.surface.withValues(alpha: s.dark ? 0.54 : 0.76),
                    border: Border.all(
                      color: selected
                          ? const Color(GameConfig.coral)
                          : Colors.white.withValues(
                              alpha: s.dark ? 0.10 : 0.88,
                            ),
                      width: selected ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? const Color(GameConfig.coral)
                                .withValues(alpha: 0.28)
                            : Colors.black.withValues(alpha: 0.08),
                        blurRadius: selected ? 13 : 7,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: color == null
                      ? const Text('🚫', style: TextStyle(fontSize: 21))
                      : selected
                          ? Container(
                              width: 23,
                              height: 23,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.20),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            )
                          : null,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Color _avatarBuilderColor(String hex) {
  final h = hex.replaceAll('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

// ═══════════════════════════════════════════════════════════════
// Skill Dashboard Modal
// ═══════════════════════════════════════════════════════════════
class SkillDashboardModal extends StatelessWidget {
  const SkillDashboardModal({super.key, required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final skills = [
      (
        operation: Operation.addition,
        symbol: '➕',
        label: 'Addition',
        color: const Color(GameConfig.mint),
      ),
      (
        operation: Operation.subtraction,
        symbol: '➖',
        label: 'Subtraction',
        color: const Color(GameConfig.coral),
      ),
      (
        operation: Operation.multiplication,
        symbol: '✖',
        label: 'Multiplication',
        color: const Color(GameConfig.mango),
      ),
      (
        operation: Operation.division,
        symbol: '➗',
        label: 'Division',
        color: const Color(GameConfig.sky),
      ),
    ];
    final canonicalQuestionCount = skills.fold<int>(
      0,
      (total, skill) => total + (gs.skillMap[skill.operation.name]?.count ?? 0),
    );
    final overallMasteryPercent = canonicalQuestionCount == 0
        ? 0.0
        : (gs.adaptLvlRaw * 10).clamp(0.0, 100.0);

    final recommendation = selectWeakSkillsPlan(gs.skillMap);
    final skillCards = <Widget>[];
    for (var i = 0; i < skills.length; i++) {
      final skill = gs.skillMap[skills[i].operation.name];
      final displayMastery =
          skill == null || skill.count == 0 ? 0.0 : skill.mastery;
      skillCards.add(
        SkillMasteryCard(
          settings: s,
          symbol: skills[i].symbol,
          label: skills[i].label,
          masteryPercent: displayMastery,
          accentColor: skills[i].color,
        ),
      );
      if (i < skills.length - 1) skillCards.add(const SizedBox(height: 10));
    }

    return ModalShell(
      icon: '📈',
      title: 'Skills Dashboard',
      maxHeight: 680,
      header: SkillDashboardHeader(settings: s),
      actions: [
        NeoButton(
          label: 'Close',
          autofocus: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverallMasteryCard(
            settings: s,
            masteryPercent: overallMasteryPercent,
          ),
          const SizedBox(height: 24),
          Text(
            'YOUR SKILLS',
            style: TextStyle(
              color: s.muted,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          ...skillCards,
          const SizedBox(height: 22),
          WeakSkillsRecommendationCard(
            settings: s,
            plan: recommendation,
            onTap: () => gs.goToConfig('weakSkills'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Coin Shop Modal
// ═══════════════════════════════════════════════════════════════
enum _ShopSection { hub, avatars, hats, packs, buy }

class CoinShopModal extends StatefulWidget {
  const CoinShopModal({super.key, required this.gs});
  final GameState gs;

  @override
  State<CoinShopModal> createState() => _CoinShopModalState();
}

class _CoinShopModalState extends State<CoinShopModal> {
  _ShopSection _section = _ShopSection.hub;

  void _open(_ShopSection section) => setState(() => _section = section);
  void _backToHub() => setState(() => _section = _ShopSection.hub);

  @override
  Widget build(BuildContext context) {
    final gs = widget.gs;
    return ModalShell(
      icon: '🛍️',
      title: 'Coin Shop',
      subtitle: 'Unlock new looks, rewards, and extras',
      maxHeight: 720,
      actions: [
        NeoButton(
          label: 'Done',
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_section == _ShopSection.hub)
            _ShopHubPanel(gs: gs, onOpen: _open)
          else
            _ShopSectionPanel(
              section: _section,
              gs: gs,
              onBack: _backToHub,
              child: switch (_section) {
                _ShopSection.avatars => _ShopCatalogPanel(
                    items: GameConfig.shopItems['avatars']!,
                    gs: gs,
                  ),
                _ShopSection.hats => _ShopCatalogPanel(
                    items: GameConfig.shopItems['hats']!,
                    gs: gs,
                  ),
                _ShopSection.packs => _ShopPacksPanel(gs: gs),
                _ShopSection.buy => _BuyCoinsPanel(gs: gs),
                _ShopSection.hub => const SizedBox.shrink(),
              },
            ),
        ],
      ),
    );
  }
}

class _ShopHubPanel extends StatelessWidget {
  const _ShopHubPanel({
    required this.gs,
    required this.onOpen,
  });

  final GameState gs;
  final ValueChanged<_ShopSection> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShopBalanceHero(coins: gs.coins),
        const SizedBox(height: 14),
        const _ShopEyebrow(
          icon: '✨',
          label: 'EXPLORE THE SHOP',
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = 10.0;
            final cardWidth = (constraints.maxWidth - spacing) / 2;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _ShopHubCard(
                    key: const Key('shopHub_avatars'),
                    autofocus: true,
                    icon: '🐾',
                    title: 'Avatars',
                    caption: 'Characters',
                    accent: GameConfig.coral,
                    onTap: () => onOpen(_ShopSection.avatars),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _ShopHubCard(
                    key: const Key('shopHub_hats'),
                    icon: '🎩',
                    title: 'Hats',
                    caption: 'Style',
                    accent: GameConfig.grape,
                    onTap: () => onOpen(_ShopSection.hats),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _ShopHubCard(
                    key: const Key('shopHub_packs'),
                    icon: '⚡',
                    title: 'Packs',
                    caption: 'Boosts',
                    accent: GameConfig.mango,
                    onTap: () => onOpen(_ShopSection.packs),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _ShopHubCard(
                    key: const Key('shopHub_buy'),
                    icon: '💳',
                    title: 'Buy',
                    caption: 'Coins & Premium',
                    accent: GameConfig.mint,
                    onTap: () => onOpen(_ShopSection.buy),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ShopBalanceHero extends StatelessWidget {
  const _ShopBalanceHero({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.coin)
                .withValues(alpha: s.dark ? 0.16 : 0.18),
            const Color(GameConfig.mango)
                .withValues(alpha: s.dark ? 0.10 : 0.11),
            const Color(GameConfig.coral)
                .withValues(alpha: s.dark ? 0.08 : 0.07),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(GameConfig.coin).withValues(alpha: 0.35),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(GameConfig.coin).withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: s.dark ? 0.08 : 0.66),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: Colors.white.withValues(alpha: s.dark ? 0.10 : 0.72),
              ),
            ),
            child: const Text('🪙', style: TextStyle(fontSize: 31)),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR BALANCE',
                  style: TextStyle(
                    color: s.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$coins',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: s.text,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 29,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(GameConfig.coin).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: const Color(GameConfig.coin).withValues(alpha: 0.34),
              ),
            ),
            child: const Text(
              'COINS',
              style: TextStyle(
                color: Color(0xFF9A6D00),
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopHubCard extends StatelessWidget {
  const _ShopHubCard({
    super.key,
    required this.icon,
    required this.title,
    required this.caption,
    required this.accent,
    required this.onTap,
    this.autofocus = false,
  });

  final String icon;
  final String title;
  final String caption;
  final int accent;
  final VoidCallback onTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accentColor = Color(accent);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        autofocus: autofocus,
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 126),
          padding: const EdgeInsets.all(12),
          decoration: _shopCardDecoration(s, accent: accentColor),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Text(icon, style: const TextStyle(fontSize: 24)),
                  ),
                  const Spacer(),
                  Container(
                    width: 27,
                    height: 27,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.surface.withValues(alpha: s.dark ? 0.48 : 0.64),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: s.muted,
                      size: 17,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: s.text,
                  fontFamily: AppFonts.headFor(s),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                caption,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: s.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopSectionPanel extends StatelessWidget {
  const _ShopSectionPanel({
    required this.section,
    required this.gs,
    required this.onBack,
    required this.child,
  });

  final _ShopSection section;
  final GameState gs;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final title = switch (section) {
      _ShopSection.avatars => 'Avatars',
      _ShopSection.hats => 'Hats',
      _ShopSection.packs => 'Packs',
      _ShopSection.buy => 'Buy',
      _ShopSection.hub => 'Shop',
    };
    final icon = switch (section) {
      _ShopSection.avatars => '🐾',
      _ShopSection.hats => '🎩',
      _ShopSection.packs => '⚡',
      _ShopSection.buy => '💳',
      _ShopSection.hub => '🛍️',
    };
    final accent = switch (section) {
      _ShopSection.avatars => GameConfig.coral,
      _ShopSection.hats => GameConfig.grape,
      _ShopSection.packs => GameConfig.mango,
      _ShopSection.buy => GameConfig.mint,
      _ShopSection.hub => GameConfig.coral,
    };
    final s = context.watch<SettingsService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: [
            TextButton.icon(
              key: const Key('shopBackToHub'),
              autofocus: true,
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back to Shop'),
              style: TextButton.styleFrom(
                foregroundColor: s.muted,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            _ShopMiniBalance(coins: gs.coins),
          ],
        ),
        const SizedBox(height: 3),
        _ShopSectionHero(
          icon: icon,
          title: title,
          accent: accent,
        ),
        const SizedBox(height: 10),
        _ShopSectionTitle(title),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

class _ShopMiniBalance extends StatelessWidget {
  const _ShopMiniBalance({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(GameConfig.coin).withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: const Color(GameConfig.coin).withValues(alpha: 0.30),
        ),
      ),
      child: Text(
        '🪙 $coins',
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(
          color: Color(0xFF9A6D00),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ShopSectionHero extends StatelessWidget {
  const _ShopSectionHero({
    required this.icon,
    required this.title,
    required this.accent,
  });

  final String icon;
  final String title;
  final int accent;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final accentColor = Color(accent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: s.dark ? 0.13 : 0.10),
            s.surface2.withValues(alpha: s.dark ? 0.65 : 0.46),
          ],
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: accentColor.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(icon, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: s.text,
                fontFamily: AppFonts.headFor(s),
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopCatalogPanel extends StatelessWidget {
  const _ShopCatalogPanel({
    required this.items,
    required this.gs,
  });

  final List<ShopItem> items;
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return _ShopItemGrid(items: items, gs: gs);
  }
}

class _ShopPacksPanel extends StatelessWidget {
  const _ShopPacksPanel({required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final items = GameConfig.shopItems['packs']!;
    return Column(
      children: [
        for (final item in items) ...[
          _ShopActionRow(
            item: item,
            gs: gs,
            onTap: () => gs.buyShopItem(item),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ShopEyebrow extends StatelessWidget {
  const _ShopEyebrow({
    required this.icon,
    required this.label,
  });

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: s.muted,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShopSectionTitle extends StatelessWidget {
  const _ShopSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 5),
      child: Text(
        title.toUpperCase(),
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: s.muted,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.8,
          fontFamily: AppFonts.headFor(s),
        ),
      ),
    );
  }
}

class _ShopItemGrid extends StatelessWidget {
  const _ShopItemGrid({required this.items, required this.gs});
  final List<ShopItem> items;
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 430 ? 3 : 2;
        final spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: cardWidth,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 158),
                  child: _ShopItemCard(item: item, gs: gs),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ShopItemCard extends StatelessWidget {
  const _ShopItemCard({required this.item, required this.gs});

  final ShopItem item;
  final GameState gs;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final owned = gs.shopOwned.contains(item.id);
    final canAfford = gs.coins >= item.price;
    final canBuy = !(owned && !item.consumable) && canAfford;
    final permanentOwned = owned && !item.consumable;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: canBuy ? () => gs.buyShopItem(item) : null,
        child: Opacity(
          opacity: canBuy || owned ? 1 : 0.48,
          child: AnimatedContainer(
            duration: s.duration(160),
            padding: const EdgeInsets.all(10),
            decoration: _shopCardDecoration(
              s,
              accent: permanentOwned
                  ? const Color(GameConfig.mint)
                  : const Color(GameConfig.coin),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: permanentOwned
                        ? const Color(GameConfig.mint).withValues(alpha: 0.10)
                        : const Color(GameConfig.coin).withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(item.emoji, style: const TextStyle(fontSize: 31)),
                ),
                const SizedBox(height: 7),
                Text(
                  item.name.replaceAll('\n', ' '),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: s.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                  ),
                ),
                const SizedBox(height: 7),
                if (permanentOwned)
                  const _ShopOwnedBadge()
                else
                  _CoinPriceBadge(price: item.price),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShopOwnedBadge extends StatelessWidget {
  const _ShopOwnedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(GameConfig.mint).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: const Color(GameConfig.mint).withValues(alpha: 0.34),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_rounded,
            size: 14,
            color: Color(GameConfig.mint),
          ),
          SizedBox(width: 4),
          Text(
            'Owned',
            style: TextStyle(
              color: Color(GameConfig.mint),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopActionRow extends StatelessWidget {
  const _ShopActionRow({
    required this.item,
    required this.gs,
    required this.onTap,
  });

  final ShopItem item;
  final GameState gs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final parts = item.name.split('\n');
    final title = item.special == 'watch'
        ? '+${GameState.dailyBonusCoins} Coins'
        : parts.first;
    final owned = gs.shopOwned.contains(item.id);
    final dailyBonusClaimed =
        item.special == 'watch' && gs.isDailyCoinsClaimedToday;
    final canAfford = item.special == 'watch' || gs.coins >= item.price;
    final canBuy =
        !((owned && !item.consumable) || dailyBonusClaimed) && canAfford;
    final actionText = dailyBonusClaimed
        ? 'Claimed'
        : (owned && !item.consumable)
            ? 'Owned'
            : item.special == 'watch'
                ? 'Free Daily'
                : '🪙 ${item.price}';
    final subtitle = item.special == 'watch'
        ? 'Daily bonus'
        : item.id == 'pack_powerups'
            ? 'x5 of each power-up'
            : item.id == 'pack_lives'
                ? 'For Master mode'
                : parts.skip(1).join(' ');
    final accent = item.special == 'watch'
        ? const Color(GameConfig.mint)
        : const Color(GameConfig.mango);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('shopPack_${item.id}'),
        borderRadius: BorderRadius.circular(20),
        onTap: canBuy ? onTap : null,
        child: Opacity(
          opacity: canBuy || owned || dailyBonusClaimed ? 1 : 0.48,
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: _shopCardDecoration(s, accent: accent),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: item.id == 'pack_lives'
                      ? const Icon(
                          Icons.favorite_rounded,
                          color: Color(GameConfig.coral),
                          size: 29,
                        )
                      : Text(item.emoji, style: const TextStyle(fontSize: 29)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            title,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: s.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              fontFamily: AppFonts.headFor(s),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: item.special == 'watch'
                                  ? const Color(GameConfig.mint)
                                  : s.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                _ShopPricePill(
                  text: actionText,
                  owned: (owned && !item.consumable) || dailyBonusClaimed,
                  outlined: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinPriceBadge extends StatelessWidget {
  const _CoinPriceBadge({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(GameConfig.coin).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: const Color(GameConfig.coin).withValues(alpha: 0.42),
        ),
      ),
      child: Text(
        '🪙 $price',
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: Color(0xFF8A6200),
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          fontFamily: AppFonts.bodyFor(settings),
        ),
      ),
    );
  }
}

class _ShopPricePill extends StatelessWidget {
  const _ShopPricePill({
    required this.text,
    required this.owned,
    this.outlined = false,
  });

  final String text;
  final bool owned;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Container(
      constraints: BoxConstraints(
        minHeight: outlined ? 38 : 30,
        minWidth: outlined ? 78 : 74,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: outlined ? 10 : 12,
        vertical: outlined ? 8 : 7,
      ),
      decoration: BoxDecoration(
        gradient: owned || outlined
            ? null
            : const LinearGradient(
                colors: [Color(GameConfig.coral), Color(0xFFD4681A)],
              ),
        color: owned || outlined
            ? const Color(GameConfig.coin).withValues(alpha: 0.10)
            : null,
        border: outlined
            ? Border.all(
                color: const Color(GameConfig.coin).withValues(alpha: 0.50),
                width: 1.5,
              )
            : null,
        borderRadius: BorderRadius.circular(99),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: owned || outlined ? const Color(0xFFB78300) : Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            fontFamily: AppFonts.headFor(settings),
          ),
        ),
      ),
    );
  }
}

class _BuyCoinsPanel extends StatelessWidget {
  const _BuyCoinsPanel({required this.gs});

  final GameState gs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ShopEyebrow(icon: '🎁', label: 'EARN COINS'),
        const SizedBox(height: 8),
        _RewardedAdCard(
          disabled: gs.adsRemoved || gs.isRewardedAdOnCooldown,
          onTap: () {
            gs.claimRewardedAdCoins();
          },
        ),
        const SizedBox(height: 14),
        const _ShopEyebrow(icon: '⭐', label: 'PREMIUM'),
        const SizedBox(height: 8),
        _IapCard(
          key: const Key('iapProduct_100_coins'),
          icon: '🪙',
          title: '100 Coins',
          subtitle: 'Starter pack',
          price: gs.iapPriceFor(IapProducts.small),
          onTap: () => gs.beginIapPurchase(IapProducts.small),
        ),
        _IapCard(
          key: const Key('iapProduct_500_coins'),
          icon: '💰',
          title: '500 Coins',
          subtitle: '+50 bonus coins!',
          price: gs.iapPriceFor(IapProducts.medium),
          onTap: () => gs.beginIapPurchase(IapProducts.medium),
        ),
        _IapCard(
          key: const Key('iapProduct_1200_coins'),
          icon: '🏆',
          title: '1200 Coins',
          subtitle: '+200 bonus coins!',
          price: gs.iapPriceFor(IapProducts.large),
          onTap: () => gs.beginIapPurchase(IapProducts.large),
        ),
        _IapCard(
          key: const Key('iapProduct_ads_remove'),
          icon: '🚫',
          title: 'Remove Ads',
          subtitle:
              gs.adsRemoved ? 'Already active' : 'Forever, one-time purchase',
          price:
              gs.adsRemoved ? 'Owned' : gs.iapPriceFor(IapProducts.removeAds),
          onTap: () => gs.beginIapPurchase(IapProducts.removeAds),
        ),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(GameConfig.sky).withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 14,
                color: Color(GameConfig.mutedLight),
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Payments processed securely via Google Play.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(GameConfig.mutedLight),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RewardedAdCard extends StatelessWidget {
  const _RewardedAdCard({required this.disabled, required this.onTap});

  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: disabled ? null : onTap,
        child: Opacity(
          opacity: disabled ? 0.62 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF211C3D),
                  Color(0xFF302751),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(GameConfig.grape).withValues(alpha: 0.46),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(GameConfig.grape).withValues(alpha: 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Text('🎬', style: TextStyle(fontSize: 27)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Watch Ad',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontFamily: AppFonts.headFor(settings),
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Container(
                  constraints:
                      const BoxConstraints(minWidth: 82, minHeight: 46),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        disabled ? '✓' : '+${GameState.rewardedAdCoins} 🪙',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: Color(GameConfig.coin),
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        disabled ? 'WAIT' : 'WATCH',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: Color(0xFFD7D1EA),
                          fontWeight: FontWeight.w900,
                          fontSize: 9.5,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IapCard extends StatelessWidget {
  const _IapCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final String price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: _shopCardDecoration(
            s,
            accent: title == 'Remove Ads'
                ? const Color(GameConfig.coral)
                : const Color(GameConfig.coin),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (title == 'Remove Ads'
                          ? const Color(GameConfig.coral)
                          : const Color(GameConfig.coin))
                      .withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(icon, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.text,
                        fontWeight: FontWeight.w900,
                        fontFamily: AppFonts.headFor(s),
                        fontSize: 15.5,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(GameConfig.mint),
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Container(
                constraints: const BoxConstraints(minWidth: 72, minHeight: 34),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  gradient: price == 'Owned'
                      ? null
                      : const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(GameConfig.mango),
                            Color(0xFFFF6B2A),
                          ],
                        ),
                  color: price == 'Owned'
                      ? const Color(GameConfig.mint).withValues(alpha: 0.12)
                      : null,
                  border: price == 'Owned'
                      ? Border.all(
                          color: const Color(GameConfig.mint)
                              .withValues(alpha: 0.30),
                        )
                      : null,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: price == 'Owned'
                      ? null
                      : [
                          BoxShadow(
                            color: const Color(GameConfig.mango)
                                .withValues(alpha: 0.18),
                            blurRadius: 7,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    price,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: price == 'Owned'
                          ? const Color(GameConfig.mint)
                          : const Color(GameConfig.textLight),
                      fontWeight: FontWeight.w900,
                      fontFamily: AppFonts.headFor(s),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _shopCardDecoration(
  SettingsService s, {
  Color? accent,
}) {
  return BoxDecoration(
    color: s.surface2.withValues(alpha: s.dark ? 0.90 : 0.72),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: accent?.withValues(alpha: 0.18) ??
          (s.dark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.84)),
      width: 1.3,
    ),
    boxShadow: [
      BoxShadow(
        color: accent?.withValues(alpha: 0.07) ??
            Colors.black.withValues(alpha: 0.06),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class AdultGateModal extends StatefulWidget {
  const AdultGateModal({super.key, required this.gs});

  final GameState gs;

  @override
  State<AdultGateModal> createState() => _AdultGateModalState();
}

class _AdultGateModalState extends State<AdultGateModal> {
  final TextEditingController _answerController = TextEditingController();
  bool _showQuestion = false;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = widget.gs;
    final challenge = gs.adultGateChallenge;
    final product = gs.pendingIapProduct;
    final price = product == null ? '' : gs.iapPriceFor(product);
    final s = context.watch<SettingsService>();

    return ModalShell(
      icon: '🔐',
      title: 'Adult Gate',
      maxHeight: 500,
      actions: [
        NeoButton(
          label: gs.adultGateBusy ? 'Opening...' : 'Continue',
          color: GameConfig.coral,
          onPressed: gs.adultGateBusy
              ? () {}
              : () {
                  if (!_showQuestion) {
                    setState(() => _showQuestion = true);
                    return;
                  }
                  gs.submitAdultGateAnswer(_answerController.text);
                },
        ),
        NeoButton(
          label: 'Cancel',
          autofocus: true,
          outlined: true,
          color: s.text.toARGB32(),
          textColor: s.text,
          onPressed: gs.cancelAdultGate,
        ),
      ],
      child: _showQuestion
          ? _AdultGateQuestionStep(
              gs: gs,
              challenge: challenge,
              answerController: _answerController,
            )
          : _AdultGateWarningStep(product: product, price: price),
    );
  }
}

class _AdultGateWarningStep extends StatelessWidget {
  const _AdultGateWarningStep({required this.product, required this.price});

  final IapProduct? product;
  final String price;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: s.surface2.withValues(alpha: s.dark ? 0.9 : 0.78),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: s.border),
          ),
          child: Column(
            children: [
              Text(
                product?.label ?? 'Google Play purchase',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.text,
                  fontWeight: FontWeight.w900,
                  fontFamily: AppFonts.headFor(s),
                  fontSize: 20,
                ),
              ),
              if (price.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  price,
                  style: const TextStyle(
                    color: Color(GameConfig.mango),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Grown-up check',
          style: TextStyle(
            color: s.text,
            fontWeight: FontWeight.w900,
            fontFamily: AppFonts.headFor(s),
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'A grown-up should continue\nbefore opening Google Play.',
            maxLines: 2,
            softWrap: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.text.withValues(alpha: 0.72),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _AdultGateQuestionStep extends StatelessWidget {
  const _AdultGateQuestionStep({
    required this.gs,
    required this.challenge,
    required this.answerController,
  });

  final GameState gs;
  final AdultGateChallenge? challenge;
  final TextEditingController answerController;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Solve this before opening Google Play.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: s.text.withValues(alpha: 0.72),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: s.dark ? 0.10 : 0.78),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(GameConfig.coral).withValues(alpha: 0.32),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${challenge?.prompt ?? '0 + 0'} =',
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: s.text,
                      fontWeight: FontWeight.w900,
                      fontFamily: AppFonts.headFor(s),
                      fontSize: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                child: TextField(
                  key: const Key('adultGateAnswerField'),
                  controller: answerController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) =>
                      gs.submitAdultGateAnswer(answerController.text),
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 22,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: s.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(GameConfig.coral),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (gs.adultGateError.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            gs.adultGateError,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(GameConfig.coral),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Daily Challenges Modal
// ═══════════════════════════════════════════════════════════════
class _DailyCalendarBadge extends StatelessWidget {
  const _DailyCalendarBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return Container(
      width: 54,
      height: 58,
      decoration: BoxDecoration(
        color: s.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(GameConfig.coral).withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 18,
            alignment: Alignment.center,
            color: const Color(GameConfig.coral),
            child: Text(
              months[date.month - 1],
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                height: 1,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                '${date.day}',
                style: TextStyle(
                  color: s.text,
                  fontFamily: AppFonts.headFor(s),
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DailyChallengesModal extends StatelessWidget {
  const DailyChallengesModal({super.key, required this.gs, this.today});
  final GameState gs;
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final completed = gs.activeDailyChallenges
        .where((c) => gs.dailyCompleted[c.id] == true)
        .length;

    return ModalShell(
      icon: '📅',
      iconWidget: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _DailyCalendarBadge(date: today ?? DateTime.now()),
      ),
      title: 'Daily Challenges',
      subtitle:
          '$completed / ${gs.activeDailyChallenges.length} completed today',
      maxHeight: 560,
      actions: [
        NeoButton(
          label: 'Close',
          autofocus: true,
          color: GameConfig.coral,
          onPressed: gs.closeModal,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DailyChallengeSummary(
            completed: completed,
            total: gs.activeDailyChallenges.length,
          ),
          const SizedBox(height: 10),
          for (final challenge in gs.activeDailyChallenges)
            _DailyChallengeCard(
              challenge: challenge,
              current: gs.dailyProgress[challenge.id] ?? 0,
              done: gs.dailyCompleted[challenge.id] == true,
            ),
        ],
      ),
    );
  }
}

class _DailyChallengeSummary extends StatelessWidget {
  const _DailyChallengeSummary({
    required this.completed,
    required this.total,
  });

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final progress = total == 0 ? 0.0 : completed / total;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(GameConfig.coral)
                .withValues(alpha: s.dark ? 0.10 : 0.08),
            const Color(GameConfig.mango)
                .withValues(alpha: s.dark ? 0.08 : 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(GameConfig.coral).withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(GameConfig.coral).withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text('🔥', style: TextStyle(fontSize: 23)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$completed of $total complete',
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontFamily: AppFonts.headFor(s),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: s.surface.withValues(alpha: 0.62),
                    color: const Color(GameConfig.coral),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.challenge,
    required this.current,
    required this.done,
  });

  final DailyChallenge challenge;
  final int current;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final shownCurrent = current.clamp(0, challenge.target);
    final progress = (current / challenge.target).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: done
            ? const Color(GameConfig.mint).withValues(alpha: 0.09)
            : s.surface2.withValues(alpha: s.dark ? 0.84 : 0.62),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: done
              ? const Color(GameConfig.mint).withValues(alpha: 0.34)
              : s.border.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (done
                      ? const Color(GameConfig.mint)
                      : const Color(GameConfig.coral))
                  .withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.flag_rounded,
              color: done
                  ? const Color(GameConfig.mint)
                  : const Color(GameConfig.coral),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.title,
                  style: TextStyle(
                    color: s.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    fontFamily: AppFonts.headFor(s),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  challenge.desc,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: s.muted,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: s.surface.withValues(alpha: 0.62),
                    color: done
                        ? const Color(GameConfig.mint)
                        : const Color(GameConfig.coral),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$shownCurrent / ${challenge.target}',
                  style: TextStyle(
                    fontSize: 10,
                    color: s.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Container(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: (done
                      ? const Color(GameConfig.mint)
                      : const Color(GameConfig.coin))
                  .withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (done
                        ? const Color(GameConfig.mint)
                        : const Color(GameConfig.coin))
                    .withValues(alpha: 0.20),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  done ? '✓' : '+${challenge.reward}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: done
                        ? const Color(GameConfig.mint)
                        : const Color(0xFF9A6D00),
                  ),
                ),
                Text(
                  done ? 'Done' : '🪙',
                  style: TextStyle(
                    fontSize: done ? 9.5 : 14,
                    fontWeight: FontWeight.w800,
                    color: done ? const Color(GameConfig.mint) : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
