import 'package:stockfish/stockfish.dart' as sf;
import 'stockfish_base.dart';

class StockfishMobile implements StockfishEngine {
  final sf.Stockfish _engine = sf.Stockfish();

  @override
  Stream<String> get stdout => _engine.stdout;

  @override
  set stdin(String command) => _engine.stdin = command;

  @override
  void dispose() => _engine.dispose();
}

StockfishEngine getStockfishImpl() => StockfishMobile();
