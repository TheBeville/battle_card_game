import 'package:card_game/controllers/game_controller.dart';
import 'package:card_game/model/card_data.dart';

class AIOppLogic {
  static const int _comfortLeadThreshold = 10;

  const AIOppLogic();

  CardData? chooseCard(GameState state) {
    final human = state.players[0];
    final cpu = state.players[1];

    if (cpu.hand.isEmpty) {
      return null;
    }

    // If the human already passed and CPU is ahead, pass to conserve cards.
    if (human.hasPassed && cpu.score > human.score) {
      return null;
    }

    final isEliminationRound = human.roundsWon >= 1;
    final remainingRoundsAfterThis = GameState.maxRounds - state.round;
    final reservedCards = isEliminationRound ? 0 : remainingRoundsAfterThis;

    // Keep at least one card saved for each remaining round (unless losing this round loses the match).
    if (cpu.hand.length <= reservedCards) {
      return null;
    }

    final sorted = [...cpu.hand]
      ..sort((a, b) => (a.attackPower ?? 0).compareTo(b.attackPower ?? 0));

    if (human.hasPassed) {
      final playableCount = cpu.hand.length - reservedCards;
      final maxPlayablePower = sorted
          .sublist(sorted.length - playableCount)
          .fold<int>(0, (sum, card) => sum + (card.attackPower ?? 0));

      // Concede the round if the CPU cannot catch up without dipping into reserved cards.
      if (cpu.score + maxPlayablePower <= human.score) {
        return null;
      }

      final needed = human.score - cpu.score + 1;
      for (final card in sorted) {
        if ((card.attackPower ?? 0) >= needed) {
          return card;
        }
      }
      return sorted.last;
    }

    // In Round 1, pass on a large lead to force the human to spend cards catching up.
    if (!isEliminationRound &&
        state.round == 1 &&
        (cpu.score - human.score) >= _comfortLeadThreshold) {
      return null;
    }

    CardData bestCard = sorted.first;
    int bestScore = _scoreCard(bestCard, state, isEliminationRound);
    for (final card in sorted.skip(1)) {
      final score = _scoreCard(card, state, isEliminationRound);
      if (score > bestScore) {
        bestScore = score;
        bestCard = card;
      }
    }
    return bestCard;
  }

  int _scoreCard(CardData card, GameState state, bool isEliminationRound) {
    final human = state.players[0];
    final cpu = state.players[1];
    final power = card.attackPower ?? 0;

    // Defer 0-power non-unit ability cards until abilities are implemented.
    if (!card.isUnitCard) {
      return -100;
    }

    // In elimination or final rounds, prioritize raw strength.
    if (isEliminationRound || state.round == GameState.maxRounds) {
      return power * 2;
    }

    // When trailing, prefer the smallest card that takes the lead; otherwise play strong cards.
    if (cpu.score < human.score) {
      if (cpu.score + power > human.score) {
        return 50 - power;
      }
      return power;
    }

    // When ahead or tied early, play low-to-mid power cards to save finishers for later rounds.
    return 20 - power;
  }
}
