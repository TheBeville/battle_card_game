import 'package:card_game/controllers/game_controller.dart';
import 'package:card_game/model/cards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GameController initial state draws 7 cards for both players', () {
    final controller = GameController();
    final deckSize = GameController.randomDeck().length;

    expect(controller.state.players, hasLength(2));
    for (final player in controller.state.players) {
      expect(player.hand, hasLength(7));
      expect(player.deck, hasLength(deckSize - 7));
      expect(player.board, isEmpty);
    }
  });

  test('PlayerState.initial handles decks with fewer than 7 cards', () {
    final player = PlayerState.initial([Cards.spear, Cards.archer]);

    expect(player.hand, [Cards.spear, Cards.archer]);
    expect(player.deck, isEmpty);
  });
}
