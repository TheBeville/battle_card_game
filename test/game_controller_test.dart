import 'package:card_game/controllers/game_controller.dart';
import 'package:card_game/model/cards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GameController initial state draws 7 cards for both players', () {
    final controller = GameController(cpuTurnDelay: Duration.zero);
    addTearDown(controller.close);
    final deckSize = GameController.randomDeck().length;

    expect(controller.state.players, hasLength(2));
    for (final player in controller.state.players) {
      expect(player.hand, hasLength(7));
      expect(player.deck, hasLength(deckSize - 7));
      expect(player.board, isEmpty);
      expect(player.hasPassed, isFalse);
      expect(player.roundsWon, 0);
    }
    expect(controller.state.round, 1);
    expect(controller.state.turn, 0);
    expect(controller.state.isGameOver, isFalse);
  });

  test('PlayerState.initial handles decks with fewer than 7 cards', () {
    final player = PlayerState.initial([Cards.spear, Cards.archer]);

    expect(player.hand, [Cards.spear, Cards.archer]);
    expect(player.deck, isEmpty);
    expect(player.hasPassed, isFalse);
  });

  test('Players alternate turns and CPU plays a card after player 0', () {
    final controller = GameController(
      deck1: [Cards.axeman, Cards.knight, Cards.spear, Cards.swordsman],
      deck2: [Cards.spear, Cards.swordsman, Cards.archer, Cards.knight],
      cpuTurnDelay: Duration.zero,
    );
    addTearDown(controller.close);

    controller.playCard(0, Cards.axeman);

    expect(controller.state.players[0].hand,
        [Cards.knight, Cards.spear, Cards.swordsman]);
    expect(controller.state.players[0].board, [Cards.axeman]);
    expect(controller.state.players[1].board, hasLength(1));
    expect(controller.state.players[1].hand, hasLength(3));
    expect(controller.state.turn, 0);
  });

  test(
      'Passing ends player turns for the round; CPU plays until ahead or empty, and round winner draws 1 card',
      () {
    // Player 0 has 8 cards (7 in hand, 1 in deck).
    // Player 1 has 8 cards (7 in hand, 1 in deck).
    final controller = GameController(
      deck1: [
        Cards.knight, // 5
        Cards.swordsman, // 2
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.trebuchet, // 8th card in deck
      ],
      deck2: [
        Cards.trebuchet, // 8
        Cards.swordsman, // 2
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
        Cards.catapult, // 8th card in deck
      ],
      cpuTurnDelay: Duration.zero,
    );
    addTearDown(controller.close);

    // P0 plays Knight (5), CPU responds with Trebuchet (8).
    controller.playCard(0, Cards.knight);
    expect(controller.state.players[0].score, 5);
    expect(controller.state.players[1].score, 8);

    // P0 passes. CPU is already ahead (8 > 5), so CPU passes immediately.
    // Round 1 ends -> waits for nextRound() before clearing the board and drawing.
    controller.pass();

    expect(controller.state.isRoundOver, isTrue);
    expect(controller.state.roundWinner, 1);
    expect(controller.state.round, 1);
    expect(controller.state.players[0].roundsWon, 0);
    expect(controller.state.players[1].roundsWon, 1);
    expect(controller.state.players[0].board, hasLength(1));
    expect(controller.state.players[1].board, hasLength(1));

    controller.nextRound();

    expect(controller.state.isRoundOver, isFalse);
    expect(controller.state.round, 2);
    expect(controller.state.players[0].board, isEmpty);
    expect(controller.state.players[1].board, isEmpty);
    expect(controller.state.players[0].hasPassed, isFalse);
    expect(controller.state.players[1].hasPassed, isFalse);
    // Loser (P0) did not draw: 6 left in hand, 1 still in deck.
    expect(controller.state.players[0].hand, hasLength(6));
    expect(controller.state.players[0].deck, hasLength(1));
    // Winner (P1) drew 1 card: 6 -> 7 in hand, 0 in deck.
    expect(controller.state.players[1].hand, hasLength(7));
    expect(controller.state.players[1].deck, isEmpty);
  });

  test('Playing last card in hand automatically passes for that player', () {
    final controller = GameController(
      deck1: [Cards.trebuchet], // 1 card in hand (power 8)
      deck2: [
        Cards.swordsman,
        Cards.swordsman
      ], // 2 cards in hand (power 2+2=4)
      cpuTurnDelay: Duration.zero,
    );
    addTearDown(controller.close);

    // P0 plays their only card -> auto-passes.
    // CPU cannot beat 8 with 4 power and reserves its 2 cards for Rounds 2 & 3 -> passes R1.
    controller.playCard(0, Cards.trebuchet);
    expect(controller.state.isRoundOver, isTrue);
    expect(controller.state.roundWinner, 0);

    // Advance to Round 2 and Round 3; CPU wins both with its saved cards (2-1).
    controller.nextRound();
    expect(controller.state.isRoundOver, isTrue);
    expect(controller.state.roundWinner, 1);

    controller.nextRound();
    expect(controller.state.isGameOver, isTrue);
    expect(controller.state.winner, 1);
    expect(controller.state.players[0].roundsWon, 1);
    expect(controller.state.players[1].roundsWon, 2);
  });

  test('Best of 3 ends immediately when a player wins 2 rounds', () {
    final controller = GameController(
      deck1: [
        Cards.trebuchet,
        Cards.trebuchet,
        Cards.swordsman,
      ],
      deck2: [
        Cards.swordsman,
        Cards.swordsman,
        Cards.swordsman,
      ],
      cpuTurnDelay: Duration.zero,
    );
    addTearDown(controller.close);

    // Round 1: P0 plays trebuchet (8), CPU plays swordsman (2), P0 passes,
    // CPU plays remaining swordsmen (total 6 < 8) and auto-passes -> P0 wins R1.
    controller.playCard(0, Cards.trebuchet);
    controller.pass();

    expect(controller.state.isRoundOver, isTrue);
    expect(controller.state.roundWinner, 0);
    expect(controller.state.players[0].roundsWon, 1);
    expect(controller.state.isGameOver, isFalse);

    controller.nextRound();
    expect(controller.state.round, 2);

    // Round 2: CPU has no cards (auto-passed). P0 plays trebuchet (8) -> P0 passes -> P0 wins R2 (2-0)!
    controller.playCard(0, Cards.trebuchet);
    controller.pass();

    expect(controller.state.isGameOver, isTrue);
    expect(controller.state.winner, 0);
    expect(controller.state.players[0].roundsWon, 2);
    expect(controller.state.round, 2);
  });
}
