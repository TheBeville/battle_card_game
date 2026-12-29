import 'package:card_game/controllers/ai_opp_logic.dart';
import 'package:card_game/controllers/game_controller.dart';
import 'package:card_game/model/cards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const logic = AIOppLogic();

  test('conserves at least one card for each remaining round', () {
    final state = GameState(
      round: 1,
      turn: 1,
      players: [
        PlayerState(
          deck: const [],
          hand: const [Cards.swordsman],
          board: const [Cards.axeman],
          roundsWon: 0,
        ),
        PlayerState(
          deck: const [],
          hand: const [
            Cards.knight,
            Cards.trebuchet
          ], // 2 cards for 2 remaining rounds
          board: const [],
          roundsWon: 0,
        ),
      ],
    );

    expect(logic.chooseCard(state), isNull);
  });

  test('overrides card reserve rule on an elimination round', () {
    final state = GameState(
      round: 2,
      turn: 1,
      players: [
        PlayerState(
          deck: const [],
          hand: const [Cards.swordsman],
          board: const [Cards.axeman],
          roundsWon: 1, // Human already won 1 round -> elimination round
        ),
        PlayerState(
          deck: const [],
          hand: const [Cards.trebuchet], // 1 card for 1 remaining round
          board: const [],
          roundsWon: 0,
        ),
      ],
    );

    expect(logic.chooseCard(state), Cards.trebuchet);
  });

  test(
      'passes when human has passed and deficit is unwinnable with playable cards',
      () {
    final state = GameState(
      round: 1,
      turn: 1,
      players: [
        PlayerState(
          deck: const [],
          hand: const [],
          board: const [Cards.trebuchet, Cards.catapult], // 14 power
          hasPassed: true,
        ),
        PlayerState(
          deck: const [],
          hand: const [
            Cards.knight,
            Cards.axeman,
            Cards.swordsman
          ], // 1 playable (max 5)
          board: const [],
        ),
      ],
    );

    expect(logic.chooseCard(state), isNull);
  });

  test('picks the smallest winning card when human has passed', () {
    final state = GameState(
      round: 2,
      turn: 1,
      players: [
        PlayerState(
          deck: const [],
          hand: const [],
          board: const [Cards.axeman], // 4 power
          hasPassed: true,
        ),
        PlayerState(
          deck: const [],
          hand: const [Cards.swordsman, Cards.knight, Cards.trebuchet],
          board: const [],
        ),
      ],
    );

    // Knight (5) is the smallest card that beats 4 without wasting Trebuchet (8).
    expect(logic.chooseCard(state), Cards.knight);
  });

  test('prefers unit cards over 0-power ability cards', () {
    final state = GameState(
      round: 1,
      turn: 1,
      players: [
        PlayerState(
          deck: const [],
          hand: const [Cards.axeman],
          board: const [],
        ),
        PlayerState(
          deck: const [],
          hand: const [Cards.naptha, Cards.burningProjectile, Cards.spear],
          board: const [],
        ),
      ],
    );

    expect(logic.chooseCard(state), Cards.spear);
  });
}
