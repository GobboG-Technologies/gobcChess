import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:chess/chess.dart' as chess_lib;
import 'stockfish_interface.dart';

class ChessAI {
  final _rand = Random();
  final List<String> _previousFens = [];
  StockfishEngine? _stockfish;
  StreamSubscription? _sfSub;

  ChessAI() {
    if (!kIsWeb) {
      try {
        _stockfish = getStockfish();
      } catch (e) {
        debugPrint("Stockfish init failed: $e");
      }
    }
  }

  void dispose() {
    _sfSub?.cancel();
    _stockfish?.dispose();
  }

  Future<chess_lib.Move?> findBestMove(chess_lib.Chess board, {int depth = 3}) async {
    final moves = board.generate_moves();
    if (moves.isEmpty) return null;

    _previousFens.add(board.fen);

    if (_stockfish != null) {
      try {
        final completer = Completer<String?>();

        _sfSub?.cancel();
        _sfSub = _stockfish!.stdout.listen((line) {
          if (line.startsWith('bestmove')) {
            final parts = line.split(' ');
            if (parts.length > 1) {
              if (!completer.isCompleted) {
                completer.complete(parts[1]);
              }
            } else {
              if (!completer.isCompleted) completer.complete(null);
            }
          }
        });

        _stockfish!.stdin = 'position fen ${board.fen}';
        
        // Depth 1-5 maps to higher stockfish depth for more professional play
        final sfDepth = max(1, depth * 4);
        _stockfish!.stdin = 'go depth $sfDepth';

        final bestMoveStr = await completer.future.timeout(
          const Duration(seconds: 4), 
          onTimeout: () => null,
        );
        _sfSub?.cancel();

        if (bestMoveStr != null && bestMoveStr != '(none)' && bestMoveStr.length >= 4) {
          final fromFile = bestMoveStr[0];
          final fromRank = bestMoveStr[1];
          final toFile = bestMoveStr[2];
          final toRank = bestMoveStr[3];
          String? promotion;
          if (bestMoveStr.length > 4) {
             promotion = bestMoveStr[4];
          }
          final from = "$fromFile$fromRank";
          final to = "$toFile$toRank";

          for (var m in moves) {
            if (m.fromAlgebraic == from && m.toAlgebraic == to) {
               if (promotion == null || m.promotion == promotion) {
                 return m;
               }
            }
          }
        }
      } catch (e) {
        // Fallthrough to fallback
      }
    }

    // Fallback: If stockfish is not initialized or timed out
    // Needs async gap so UI doesn't completely freeze in heavy loop
    await Future.delayed(Duration.zero);
    return _findBestMoveFallback(board, depth: depth > 3 ? 3 : depth);
  }

  chess_lib.Move? _findBestMoveFallback(chess_lib.Chess board, {int depth = 3}) {
    var bestScore = -999999;
    chess_lib.Move? bestMove;
    final moves = board.generate_moves();
    if (moves.isEmpty) return null;

    final scoredMoves = <chess_lib.Move, int>{};

    for (var mv in moves) {
      final clone = chess_lib.Chess.fromFEN(board.fen);
      clone.move({'from': mv.fromAlgebraic, 'to': mv.toAlgebraic, 'promotion': mv.promotion});
      final score = -_negamax(clone, depth - 1, -1000000, 1000000);
      scoredMoves[mv] = score;
    }

    final sorted = scoredMoves.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final bestScoreValue = sorted.first.value;
    final bestCandidates = sorted.where((e) => (bestScoreValue - e.value).abs() < 10).toList();

    bestMove = bestCandidates[_rand.nextInt(bestCandidates.length)].key;

    return bestMove;
  }

  int _negamax(chess_lib.Chess board, int depth, int alpha, int beta) {
    if (depth == 0 || board.game_over) {
      return _evaluate(board);
    }

    int maxScore = -999999;
    final moves = board.generate_moves();

    for (var mv in moves) {
      final clone = chess_lib.Chess.fromFEN(board.fen);
      clone.move({'from': mv.fromAlgebraic, 'to': mv.toAlgebraic, 'promotion': mv.promotion});
      final score = -_negamax(clone, depth - 1, -beta, -alpha);

      if (score > maxScore) maxScore = score;
      if (score > alpha) alpha = score;
      if (alpha >= beta) break;
    }

    return maxScore;
  }

  int _evaluate(chess_lib.Chess board) {
    if (board.in_checkmate) {
      return board.turn == chess_lib.Color.WHITE ? -99999 : 99999;
    }
    if (board.in_draw || board.in_stalemate) return 0;

    if (_previousFens.contains(board.fen)) {
      return board.turn == chess_lib.Color.WHITE ? -30 : 30;
    }

    var score = 0;
    final pieceValue = {
      chess_lib.PieceType.PAWN: 100,
      chess_lib.PieceType.KNIGHT: 320,
      chess_lib.PieceType.BISHOP: 330,
      chess_lib.PieceType.ROOK: 500,
      chess_lib.PieceType.QUEEN: 900,
      chess_lib.PieceType.KING: 20000,
    };

    final pieces = board.board;
    for (int i = 0; i < pieces.length; i++) {
      final sq = pieces[i];
      if (sq == null) continue;
      int val = pieceValue[sq.type] ?? 0;
      score += (sq.color == chess_lib.Color.WHITE ? val : -val);
    }

    final mobility = board.generate_moves().length;
    score += (board.turn == chess_lib.Color.WHITE ? mobility : -mobility) * 2;

    const centers = ['d4', 'e4', 'd5', 'e5'];
    for (var sq in centers) {
      final p = board.get(sq);
      if (p != null) score += (p.color == chess_lib.Color.WHITE ? 20 : -20);
    }

    return score;
  }
}
