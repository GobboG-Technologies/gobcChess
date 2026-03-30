import 'stockfish_base.dart';

class StockfishWeb implements StockfishEngine {
  @override
  Stream<String> get stdout => const Stream.empty();
  @override
  set stdin(String command) {}
  @override
  void dispose() {}
}

StockfishEngine getStockfishImpl() => StockfishWeb();
