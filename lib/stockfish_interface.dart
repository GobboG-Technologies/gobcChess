import 'stockfish_base.dart';
export 'stockfish_base.dart';
import 'stockfish_stub.dart'
    if (dart.library.io) 'stockfish_mobile.dart'
    if (dart.library.js_interop) 'stockfish_web.dart';

StockfishEngine getStockfish() => getStockfishImpl();
