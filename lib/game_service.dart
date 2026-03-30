
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:chess/chess.dart' as chess_lib;
import 'chess_ai_mode.dart';

class GameService extends ChangeNotifier {
  late chess_lib.Chess _chess;
  bool vsAI = false;
  int aiDepth = 2;
  late ChessAI _ai;

  // Suggestion (Best Move)
  String? suggestedFrom;
  String? suggestedTo;

  // Timers
  Timer? _gameTimer;
  Duration whiteTime = const Duration(minutes: 10);
  Duration blackTime = const Duration(minutes: 10);
  int incrementSeconds = 0;
  bool isTimeOut = false;
  String? timeoutWinner;

  GameService() {
    _chess = chess_lib.Chess();
    _ai = ChessAI();
    _initTimers();
    updateHint();
  }

  void _initTimers({int initialMinutes = 10, int incrementSec = 0}) {
    _gameTimer?.cancel();
    whiteTime = Duration(minutes: initialMinutes);
    blackTime = Duration(minutes: initialMinutes);
    incrementSeconds = incrementSec;
    isTimeOut = false;
    timeoutWinner = null;
  }

  void startTimer() {
    if (_gameTimer != null && _gameTimer!.isActive) return;
    if (_chess.game_over || isTimeOut) return;

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_chess.turn == chess_lib.Color.WHITE) {
        if (whiteTime.inSeconds > 0) {
          whiteTime -= const Duration(seconds: 1);
        } else {
          _handleTimeout("BLACK");
        }
      } else {
        if (blackTime.inSeconds > 0) {
          blackTime -= const Duration(seconds: 1);
        } else {
          _handleTimeout("WHITE");
        }
      }
      notifyListeners();
    });
  }

  void _handleTimeout(String winner) {
    _gameTimer?.cancel();
    isTimeOut = true;
    timeoutWinner = winner;
    notifyListeners();
  }

  void _applyIncrement() {
    if (_chess.turn == chess_lib.Color.BLACK) {
      // White just finished their move
      whiteTime += Duration(seconds: incrementSeconds);
    } else {
      // Black just finished their move
      blackTime += Duration(seconds: incrementSeconds);
    }
  }

  void stopTimer() {
    _gameTimer?.cancel();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }

  chess_lib.Chess get chess => _chess;
  String get currentFen => _chess.fen;

  bool _humanPlaysWhite = true;

  bool get isAITurn =>
      vsAI &&
          ((_chess.turn == chess_lib.Color.WHITE && !_humanPlaysWhite) ||
              (_chess.turn == chess_lib.Color.BLACK && _humanPlaysWhite));



  void setupNewGame({
    bool vsAI = false,
    int aiDepth = 2,
    bool humanPlaysWhite = true,
    int initialMinutes = 10,
    int incrementSec = 0,
  }) {
    _chess = chess_lib.Chess();
    this.vsAI = vsAI;
    this.aiDepth = aiDepth;
    _humanPlaysWhite = humanPlaysWhite;
    _ai = ChessAI();

    suggestedFrom = null;
    suggestedTo = null;

    _initTimers(initialMinutes: initialMinutes, incrementSec: incrementSec);

    notifyListeners();
  }
  // Generate hint (Best Move)

  void updateHint() async {
    if (_chess.game_over) {
      suggestedFrom = null;
      suggestedTo = null;
      return;
    }

    // 🔒 Limit hint depth for performance
    final hintDepth = aiDepth > 2 ? 2 : aiDepth;

    final best = await _ai.findBestMove(_chess, depth: hintDepth);

    if (best != null) {
      suggestedFrom = best.fromAlgebraic;
      suggestedTo = best.toAlgebraic;
    } else {
      suggestedFrom = null;
      suggestedTo = null;
    }
    notifyListeners();
  }

  void updateFromFen(String fen) {
    _chess = chess_lib.Chess.fromFEN(fen);
  //  updateHint();
    notifyListeners();
  }

  void applyUserMove(String from, String to, {String? promotion}) {
    if (isTimeOut) return;
    
    final move = _chess.move({
      "from": from,
      "to": to,
      "promotion": promotion ?? 'q',
    });

    if (move != null) {
      _applyIncrement();
      startTimer();
      updateHint();
      notifyListeners();
    }
  }

  chess_lib.Move? _lastAIMove;

  Future<bool> performAIMove() async {
//    if (!vsAI || _chess.game_over || !isAITurn) return false;
    if (!vsAI || _chess.game_over || !isAITurn || isTimeOut) return false;

    // 🔥 Dynamic depth
    final depth = aiDepth >= 4 ? 3 : aiDepth;

    final best = await _ai.findBestMove(_chess, depth: depth);
    if (best == null) return false;

    final success = _chess.move({
      "from": best.fromAlgebraic,
      "to": best.toAlgebraic,
      "promotion": best.promotion ?? "q",
    });

    if (success == null) return false;

    _lastAIMove = best;
    _applyIncrement();
    startTimer();
    updateHint();
    notifyListeners();
    return true;
  }


  void undo() {
    _chess.undo();
    updateHint();
    notifyListeners();
  }

  bool get canUndo => _chess.history.isNotEmpty;

  void reset() {
    _chess = chess_lib.Chess();
    _initTimers();
    updateHint();
    notifyListeners();
  }

  double get evaluateBoard {
    int score = 0;
    if (_chess.in_checkmate) {
      // If it's White's turn and checkmate, White lost. Score is heavily negative.
      return _chess.turn == chess_lib.Color.WHITE ? -99.9 : 99.9;
    }
    if (_chess.in_draw || _chess.in_stalemate) return 0.0;

    final pieceValue = {
      chess_lib.PieceType.PAWN: 100,
      chess_lib.PieceType.KNIGHT: 320,
      chess_lib.PieceType.BISHOP: 330,
      chess_lib.PieceType.ROOK: 500,
      chess_lib.PieceType.QUEEN: 900,
      chess_lib.PieceType.KING: 0,
    };

    final pieces = _chess.board;
    if (pieces == null) return 0.0;

    for (int i = 0; i < pieces.length; i++) {
      final sq = pieces[i];
      if (sq == null) continue;
      int val = pieceValue[sq.type] ?? 0;
      score += (sq.color == chess_lib.Color.WHITE ? val : -val);
    }

    return score / 100.0;
  }

  String exportPgn() => _chess.pgn();
}
