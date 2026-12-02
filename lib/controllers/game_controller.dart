import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:card_game/model/card_data.dart';
import 'package:card_game/utils.dart';
import '../model/cards.dart';

class GameController extends Cubit<GameState> {
  final Duration _cpuTurnDelay;
  Timer? _cpuTimer;

  // create a shuffled deck for each player
  GameController({
    List<CardData>? deck1,
    List<CardData>? deck2,
    Duration cpuTurnDelay = const Duration(milliseconds: 600),
  })  : _cpuTurnDelay = cpuTurnDelay,
        super(GameState.initial(deck1 ?? randomDeck(), deck2 ?? randomDeck())) {
    _scheduleCpuTurnIfNeeded();
  }

  static List<CardData> randomDeck() => [
        ...List.filled(3, Cards.axeman),
        ...List.filled(2, Cards.knight),
        ...List.filled(3, Cards.spear),
        ...List.filled(3, Cards.swordsman),
        ...List.filled(3, Cards.archer),
        ...List.filled(2, Cards.javelin),
        ...List.filled(2, Cards.longbow),
        ...List.filled(2, Cards.balista),
        ...List.filled(2, Cards.catapult),
        ...List.filled(2, Cards.trebuchet),
        ...List.filled(2, Cards.scout),
        ...List.filled(1, Cards.naptha),
        ...List.filled(1, Cards.burningProjectile),
      ]..shuffle();

  void playCard(int player, CardData card) {
    final nextState = state.playCard(player, card);
    if (identical(nextState, state)) return;
    emit(nextState);
    _scheduleCpuTurnIfNeeded();
  }

  void pass() {
    final nextState = state.pass(state.turn);
    if (identical(nextState, state)) return;
    emit(nextState);
    _scheduleCpuTurnIfNeeded();
  }

  void newGame({List<CardData>? deck1, List<CardData>? deck2}) {
    _cpuTimer?.cancel();
    emit(GameState.initial(deck1 ?? randomDeck(), deck2 ?? randomDeck()));
    _scheduleCpuTurnIfNeeded();
  }

  void _scheduleCpuTurnIfNeeded() {
    _cpuTimer?.cancel();
    if (state.isGameOver || state.turn != 1 || state.players[1].hasPassed) {
      return;
    }

    if (_cpuTurnDelay == Duration.zero) {
      _playCpuTurn();
    } else {
      _cpuTimer = Timer(_cpuTurnDelay, _playCpuTurn);
    }
  }

  void _playCpuTurn() {
    if (isClosed ||
        state.isGameOver ||
        state.turn != 1 ||
        state.players[1].hasPassed) {
      return;
    }

    final cardToPlay = _chooseCpuCard(state);
    if (cardToPlay == null) {
      pass();
    } else {
      playCard(1, cardToPlay);
    }
  }

  CardData? _chooseCpuCard(GameState currentState) {
    final human = currentState.players[0];
    final cpu = currentState.players[1];
    if (cpu.hand.isEmpty) return null;

    // If the human has already passed and CPU is ahead, pass to conserve cards.
    if (human.hasPassed && cpu.score > human.score) {
      return null;
    }

    final sorted = [...cpu.hand]
      ..sort((a, b) => (a.attackPower ?? 0).compareTo(b.attackPower ?? 0));

    if (human.hasPassed) {
      final needed = human.score - cpu.score + 1;
      for (final card in sorted) {
        if ((card.attackPower ?? 0) >= needed) {
          return card;
        }
      }
    }

    return sorted.last;
  }

  @override
  Future<void> close() {
    _cpuTimer?.cancel();
    return super.close();
  }
}

class GameState {
  static const int maxRounds = 3;

  final List<PlayerState> players;
  final int turn;
  final int round;
  final bool isGameOver;
  final int? winner;

  const GameState({
    required this.players,
    required this.turn,
    this.round = 1,
    this.isGameOver = false,
    this.winner,
  });

  GameState copyWith({
    final List<PlayerState>? players,
    final int? turn,
    final int? round,
    final bool? isGameOver,
    final int? winner,
    bool clearWinner = false,
  }) =>
      GameState(
        players: players ?? this.players,
        turn: turn ?? this.turn,
        round: round ?? this.round,
        isGameOver: isGameOver ?? this.isGameOver,
        winner: clearWinner ? null : (winner ?? this.winner),
      );

  GameState updatePlayer(int player, PlayerState state) =>
      copyWith(players: [...players]..[player] = state);

  GameState playCard(int player, CardData card) {
    if (isGameOver ||
        player != turn ||
        players[player].hasPassed ||
        !players[player].hand.contains(card)) {
      return this;
    }
    return _advanceAfterAction(
      updatePlayer(player, players[player].playCard(card)),
    );
  }

  GameState pass(int player) {
    if (isGameOver || player != turn || players[player].hasPassed) {
      return this;
    }
    return _advanceAfterAction(
      updatePlayer(player, players[player].copyWith(hasPassed: true)),
    );
  }

  static GameState _advanceAfterAction(GameState state) {
    if (!(state.players[0].hasPassed && state.players[1].hasPassed)) {
      final other = 1 - state.turn;
      final nextTurn = !state.players[other].hasPassed ? other : state.turn;
      return state.copyWith(turn: nextTurn);
    }

    var current = state;

    while (current.players[0].hasPassed && current.players[1].hasPassed) {
      final p0Score = current.players[0].score;
      final p1Score = current.players[1].score;
      final int? roundWinner =
          p0Score > p1Score ? 0 : (p1Score > p0Score ? 1 : null);

      var updatedPlayers = [...current.players];
      if (roundWinner != null) {
        updatedPlayers[roundWinner] = updatedPlayers[roundWinner].copyWith(
          roundsWon: updatedPlayers[roundWinner].roundsWon + 1,
        );
      }

      final p0Wins = updatedPlayers[0].roundsWon;
      final p1Wins = updatedPlayers[1].roundsWon;
      final matchOver =
          current.round >= maxRounds || p0Wins >= 2 || p1Wins >= 2;

      if (matchOver) {
        final int? matchWinner =
            p0Wins > p1Wins ? 0 : (p1Wins > p0Wins ? 1 : null);
        return current.copyWith(
          players: updatedPlayers,
          isGameOver: true,
          winner: matchWinner,
          clearWinner: matchWinner == null,
        );
      }

      // Winner of the round draws a single card before the next round starts.
      if (roundWinner != null) {
        updatedPlayers[roundWinner] = updatedPlayers[roundWinner].drawCard();
      }

      // Clear the board and reset pass state (auto-pass if hand is empty).
      updatedPlayers = updatedPlayers
          .map(
            (p) => p.copyWith(
              board: const [],
              hasPassed: p.hand.isEmpty,
            ),
          )
          .toList();

      current = current.copyWith(
        players: updatedPlayers,
        round: current.round + 1,
        turn: !updatedPlayers[0].hasPassed ? 0 : 1,
      );
    }

    return current;
  }

  factory GameState.initial(List<CardData> deck1, List<CardData> deck2) {
    final p0 = PlayerState.initial(deck1);
    final p1 = PlayerState.initial(deck2);
    final initial = GameState(
      players: [p0, p1],
      turn: !p0.hasPassed ? 0 : 1,
    );
    if (p0.hasPassed && p1.hasPassed) {
      return _advanceAfterAction(initial);
    }
    return initial;
  }
}

class PlayerState {
  final List<CardData> deck;
  final List<CardData> hand;
  final List<CardData> board;
  final bool hasPassed;
  final int roundsWon;

  int get score => board.score;

  PlayerState copyWith({
    List<CardData>? deck,
    List<CardData>? hand,
    List<CardData>? board,
    bool? hasPassed,
    int? roundsWon,
  }) =>
      PlayerState(
        deck: deck ?? this.deck,
        hand: hand ?? this.hand,
        board: board ?? this.board,
        hasPassed: hasPassed ?? this.hasPassed,
        roundsWon: roundsWon ?? this.roundsWon,
      );

  const PlayerState({
    required this.deck,
    required this.hand,
    required this.board,
    this.hasPassed = false,
    this.roundsWon = 0,
  });

  // draws a card to current hand, from the deck
  PlayerState drawCard() {
    if (deck.isEmpty) return this;
    return copyWith(deck: [...deck.skip(1)], hand: [...hand, deck.first]);
  }

  PlayerState playCard(CardData card) {
    final newHand = [...hand]..remove(card);
    return copyWith(
      hand: newHand,
      board: [...board, card],
      hasPassed: newHand.isEmpty ? true : hasPassed,
    );
  }

  factory PlayerState.initial(List<CardData> deck) {
    var state = const PlayerState(deck: [], hand: [], board: []);
    state = state.copyWith(deck: deck);
    for (var i = 0; i < 7 && state.deck.isNotEmpty; i++) {
      state = state.drawCard();
    }
    return state.copyWith(hasPassed: state.hand.isEmpty);
  }
}
