abstract class StockfishEngine {
  Stream<String> get stdout;
  set stdin(String command);
  void dispose();
}
