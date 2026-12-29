import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:card_game/controllers/ai_opp_logic.dart';
import 'package:card_game/model/card_data.dart';
import 'package:card_game/utils.dart';
import '../model/cards.dart';

class GameController extends Cubit<GameState> {
  final Duration _cpuTurnDelay;
  final AIOppLogic _aiOppLogic;
  Timer? _cpuTimer;

  // create a shuffled deck for each player
  GameController({
    List<CardData>? deck1,
    List<CardData>? deck2,
    Duration cpuTurnDelay = const Duration(milliseconds: 600),
    AIOppLogic aiOppLogic = const AIOppLogic(),
  })  : _cpuTurnDelay = cpuTurnDelay,
        _aiOppLogic = aiOppLogic,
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

  void nextRound() {
    final nextState = state.startNextRound();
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
    if (state.isGameOver ||
        state.isRoundOver ||
        state.turn != 1 ||
        state.players[1].hasPassed) {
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
        state.isRoundOver ||
        state.turn != 1 ||
        state.players[1].hasPassed) {
      return;
    }

    final cardToPlay = _aiOppLogic.chooseCard(state);
    if (cardToPlay == null) {
      pass();
    } else {
      playCard(1, cardToPlay);
    }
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
  final bool isRoundOver;
  final int? roundWinner;
  final bool isGameOver;
  final int? winner;

  const GameState({
    required this.players,
    required this.turn,
    this.round = 1,
    this.isRoundOver = false,
    this.roundWinner,
    this.isGameOver = false,
    this.winner,
  });

  GameState copyWith({
    final List<PlayerState>? players,
    final int? turn,
    final int? round,
    final bool? isRoundOver,
    final int? roundWinner,
    bool clearRoundWinner = false,
    final bool? isGameOver,
    final int? winner,
    bool clearWinner = false,
  }) =>
      GameState(
        players: players ?? this.players,
        turn: turn ?? this.turn,
        round: round ?? this.round,
        isRoundOver: isRoundOver ?? this.isRoundOver,
        roundWinner:
            clearRoundWinner ? null : (roundWinner ?? this.roundWinner),
        isGameOver: isGameOver ?? this.isGameOver,
        winner: clearWinner ? null : (winner ?? this.winner),
      );

  GameState updatePlayer(int player, PlayerState state) =>
      copyWith(players: [...players]..[player] = state);

  GameState playCard(int player, CardData card) {
    if (isGameOver ||
        isRoundOver ||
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
    if (isGameOver ||
        isRoundOver ||
        player != turn ||
        players[player].hasPassed) {
      return this;
    }
    return _advanceAfterAction(
      updatePlayer(player, players[player].copyWith(hasPassed: true)),
    );
  }

  GameState startNextRound() {
    if (!isRoundOver || isGameOver) {
      return this;
    }

    var updatedPlayers = [...players];
    // Winner of the round draws a single card before the next round starts.
    if (roundWinner != null) {
      updatedPlayers[roundWinner!] = updatedPlayers[roundWinner!].drawCard();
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

    final nextState = copyWith(
      players: updatedPlayers,
      round: round + 1,
      isRoundOver: false,
      clearRoundWinner: true,
      turn: !updatedPlayers[0].hasPassed ? 0 : 1,
    );

    if (nextState.players[0].hasPassed && nextState.players[1].hasPassed) {
      return _advanceAfterAction(nextState);
    }
    return nextState;
  }

  static GameState _advanceAfterAction(GameState state) {
    if (!(state.players[0].hasPassed && state.players[1].hasPassed)) {
      final other = 1 - state.turn;
      final nextTurn = !state.players[other].hasPassed ? other : state.turn;
      return state.copyWith(turn: nextTurn);
    }

    final p0Score = state.players[0].score;
    final p1Score = state.players[1].score;
    final int? roundWinner =
        p0Score > p1Score ? 0 : (p1Score > p0Score ? 1 : null);

    final updatedPlayers = [...state.players];
    if (roundWinner != null) {
      updatedPlayers[roundWinner] = updatedPlayers[roundWinner].copyWith(
        roundsWon: updatedPlayers[roundWinner].roundsWon + 1,
      );
    }

    final p0Wins = updatedPlayers[0].roundsWon;
    final p1Wins = updatedPlayers[1].roundsWon;
    final matchOver = state.round >= maxRounds || p0Wins >= 2 || p1Wins >= 2;

    if (matchOver) {
      final int? matchWinner =
          p0Wins > p1Wins ? 0 : (p1Wins > p0Wins ? 1 : null);
      return state.copyWith(
        players: updatedPlayers,
        isRoundOver: false,
        roundWinner: roundWinner,
        clearRoundWinner: roundWinner == null,
        isGameOver: true,
        winner: matchWinner,
        clearWinner: matchWinner == null,
      );
    }

    return state.copyWith(
      players: updatedPlayers,
      isRoundOver: true,
      roundWinner: roundWinner,
      clearRoundWinner: roundWinner == null,
    );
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
