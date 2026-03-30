// controller_extensions.dart
import 'package:flutter_chess_board/flutter_chess_board.dart';
import 'package:chess/chess.dart' as chess_lib hide Color;


/// Small, package-agnostic wrapper for the last move data we need.
class MoveInfo {
  final String from;
  final String to;
  final String? promotion;

  MoveInfo(this.from, this.to, [this.promotion]);
}

extension ChessBoardControllerExtensions on ChessBoardController {
  /// Returns the last move as a MoveInfo or null if none available.
  MoveInfo? getLastMove() {
    final v = value;
    if (v == null) return null;

    // In some versions `moves` is a function that returns a List.
    // Call it (with no args). If it isn't a function, we handle that too.
    dynamic movesResult;
    try {
      // try calling moves() — works when moves is a function
      movesResult = v.moves();
    } catch (e) {
      // if calling failed, maybe moves is already a List property
      try {
        movesResult = v.moves;
      } catch (_) {
        movesResult = null;
      }
    }

    if (movesResult is! List || movesResult.isEmpty) return null;

    final last = movesResult.last;

    // last may be a Map (e.g. {'from': 'e2', 'to': 'e4', 'promotion': null})
    // or it may be an object with fields (from/to/promotion or fromAlgebraic/toAlgebraic).
    String? from;
    String? to;
    String? promotion;

    if (last is Map) {
      from = (last['from'] ?? last['fromAlgebraic'])?.toString();
      to = (last['to'] ?? last['toAlgebraic'])?.toString();
      promotion = (last['promotion'] ?? last['prom'])?.toString();
    } else {
      // try reflection-like access (common field names)
      try {
        final f = (last as dynamic).from ?? (last as dynamic).fromAlgebraic;
        final t = (last as dynamic).to ?? (last as dynamic).toAlgebraic;
        final p = (last as dynamic).promotion ?? (last as dynamic).prom;
        from = f?.toString();
        to = t?.toString();
        promotion = p?.toString();
      } catch (_) {
        // ignore — we'll check values below
      }
    }

    if (from == null || to == null) return null;
    return MoveInfo(from, to, promotion);
  }
}
