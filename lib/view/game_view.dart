import 'package:card_game/controllers/game_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../widget/game_board.dart';

class GameView extends StatefulWidget {
  const GameView({super.key});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  final GameController _gameController = GameController();

  @override
  void dispose() {
    _gameController.close();
    super.dispose();
  }

  String _roundResultText(int? roundWinner) {
    if (roundWinner == 0) return 'You won the round!';
    if (roundWinner == 1) return 'Opponent won the round!';
    return 'The round ended in a draw!';
  }

  String _gameResultText(int? winner) {
    if (winner == 0) return 'You won the game!';
    if (winner == 1) return 'Opponent won the game!';
    return 'The game ended in a draw!';
  }

  void _showEndDialog(BuildContext context, GameState state) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        if (state.isGameOver) {
          return AlertDialog(
            title: const Text('Game Over'),
            content: Text(
              '${_gameResultText(state.winner)}\n'
              'Final Score: You ${state.players[0].roundsWon} - '
              '${state.players[1].roundsWon} Opponent',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  context.go('/');
                },
                child: const Text('Main Menu'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _gameController.newGame();
                },
                child: const Text('New Game'),
              ),
            ],
          );
        }

        return AlertDialog(
          title: Text('Round ${state.round} Over'),
          content: Text(
            '${_roundResultText(state.roundWinner)}\n'
            'Round Score: You ${state.players[0].score} - '
            '${state.players[1].score} Opponent',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _gameController.nextRound();
              },
              child: const Text('Next Round'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<GameController, GameState>(
        bloc: _gameController,
        listenWhen: (previous, current) =>
            (!previous.isRoundOver && current.isRoundOver) ||
            (!previous.isGameOver && current.isGameOver),
        listener: _showEndDialog,
        builder: (context, state) {
          return GameBoard(
            state: state,
            onPlayCard: _gameController.playCard,
            onPass: _gameController.pass,
            onNewGame: _gameController.newGame,
          );
        },
      ),
    );
  }
}
