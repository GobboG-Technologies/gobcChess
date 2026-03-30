import 'package:chess/chess.dart' as chess_lib;

class ScoreCalculator {
  final chess_lib.Chess game;

  ScoreCalculator(this.game);

  int _pieceValue(String type) {
    switch (type) {
      case 'p':
        return 1;
      case 'n':
      case 'b':
        return 3;
      case 'r':
        return 5;
      case 'q':
        return 9;
      case 'k':
        return 0;
      default:
        return 0;
    }
  }

  int get _startingMaterial => 39;

  Map<String, int> calculateAdvantage() {
    final board = game.board;

    int whiteRemaining = 0;
    int blackRemaining = 0;

    if (board == null) {
      return {'white': 0, 'black': 0};
    }

    for (final piece in board) {
      if (piece == null) continue;

      final value = _pieceValue(piece.type.name);

      if (piece.color == chess_lib.Color.WHITE) {
        whiteRemaining += value;
      } else {
        blackRemaining += value;
      }
    }

    int whiteAdvantage = whiteRemaining - blackRemaining;

    return {
      'white': whiteAdvantage > 0 ? whiteAdvantage : 0,
      'black': whiteAdvantage < 0 ? -whiteAdvantage : 0,
    };
  }
}