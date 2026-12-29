import 'package:card_game/model/card_data.dart';
import 'package:card_game/utils.dart';
import 'package:flutter/material.dart';
import '../controllers/game_controller.dart';
import 'board_row.dart';
import 'current_hand.dart';

class GameBoard extends StatefulWidget {
  final GameState state;

  final void Function(int player, CardData card) onPlayCard;
  final VoidCallback onPass;
  final VoidCallback? onNewGame;

  const GameBoard({
    required this.state,
    required this.onPlayCard,
    required this.onPass,
    this.onNewGame,
    super.key,
  });

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard> {
  String _matchResultText(int? winner) {
    if (winner == 0) return 'You Win!';
    if (winner == 1) return 'Opponent Wins!';
    return 'Draw!';
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.state.players.first;
    final opponent = widget.state.players.last;
    final canPlayerAct = !widget.state.isGameOver &&
        !widget.state.isRoundOver &&
        widget.state.turn == 0 &&
        !player.hasPassed;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            SizedBox(
              height: 800,
              width: 350,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 300,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Opponent'),
                        const SizedBox(height: 5),
                        Text('Score: ${opponent.score}'),
                        Text('Rounds Won: ${opponent.roundsWon}'),
                        Text('Cards: ${opponent.hand.length}'),
                        if (opponent.hasPassed) const Text('Passed'),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 120,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Round ${widget.state.round} / ${GameState.maxRounds}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        if (widget.state.isGameOver) ...[
                          Text(
                            _matchResultText(widget.state.winner),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.onNewGame != null) ...[
                            const SizedBox(height: 6),
                            ElevatedButton(
                              onPressed: widget.onNewGame,
                              child: const Text('Play Again'),
                            ),
                          ],
                        ] else
                          Text(
                            widget.state.turn == 0
                                ? 'Your Turn'
                                : "Opponent's Turn",
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 380,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            const Text('Player'),
                            const SizedBox(height: 5),
                            Text('Score: ${player.score}'),
                            Text('Rounds Won: ${player.roundsWon}'),
                            if (player.hasPassed) const Text('Passed'),
                          ],
                        ),
                        ElevatedButton(
                          onPressed: canPlayerAct ? widget.onPass : null,
                          child: const Text('Pass'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    BoardRow(
                      attackRange: 'Siege',
                      cards: opponent.board.siegeCards,
                    ),
                    const SizedBox(
                      height: 1,
                    ),
                    BoardRow(
                      attackRange: 'Ranged',
                      cards: opponent.board.mediumCards,
                    ),
                    const SizedBox(
                      height: 1,
                    ),
                    BoardRow(
                      attackRange: 'Close Combat',
                      cards: opponent.board.closeCards,
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    BoardRow(
                      attackRange: 'Close Combat',
                      cards: player.board.closeCards,
                    ),
                    const SizedBox(
                      height: 1,
                    ),
                    BoardRow(
                      attackRange: 'Ranged',
                      cards: player.board.mediumCards,
                    ),
                    const SizedBox(
                      height: 1,
                    ),
                    BoardRow(
                      attackRange: 'Siege',
                      cards: player.board.siegeCards,
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    CurrentHand(
                      cards: player.hand,
                      onCardTap: (card) {
                        if (canPlayerAct) {
                          widget.onPlayCard(0, card);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
