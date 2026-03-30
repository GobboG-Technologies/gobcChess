
import 'dart:math';
import 'dart:ui' as ui;
import 'package:chess/chess.dart' as chess_lib;
import 'package:chess_app/controller_extension.dart';
import 'package:chess_app/score_calculator.dart';
import 'package:chess_app/web_banner_ad.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart';
import 'package:provider/provider.dart';
import 'game_service.dart';
import 'mobile_banner_ad.dart';
import 'sound_service.dart';

class HighlightMove {
  final String square;
  final ui.Color highlightColor;
  HighlightMove(this.square, this.highlightColor);
}

final GlobalKey _boardKey = GlobalKey();

Offset squareToOffset(String sq, double boardSize) {
  final file = "abcdefgh".indexOf(sq[0]);
  final rank = 8 - int.parse(sq[1]);
  final s = boardSize / 8;

  return Offset((file + 0.5) * s, (rank + 0.5) * s);
}

/// 🔶 Arrow Painter
class ArrowPainter extends CustomPainter {
  final Offset from;
  final Offset to;

  ArrowPainter({required this.from, required this.to});

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.orange
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(from, to, line);

    final arrowSize = 18.0;
    final angle = (to - from).direction;

    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
          to.dx - arrowSize * cos(angle - 0.4),
          to.dy - arrowSize * sin(angle - 0.4))
      ..lineTo(
          to.dx - arrowSize * cos(angle + 0.4),
          to.dy - arrowSize * sin(angle + 0.4))
      ..close();

    canvas.drawPath(path, Paint()..color = Colors.orange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ♟️ GAME SCREEN
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late ChessBoardController controller;

  String? _selectedSquare;
  List<HighlightMove> _legalMoves = [];

  Offset? arrowStart;
  Offset? arrowEnd;

  bool _isAIMoving = false;
  bool _gameOverShown = false;

  /// 🧮 SCORE CALCULATOR
  ///
  // /// 🧮 SCORE CALCULATOR (FIXED)
  // Map<String, int> calculateScore() {
  //   final chess = controller.game;
  //   final board = chess.board;
  //
  //   int white = 0;
  //   int black = 0;
  //
  //   if (board == null) {
  //     return {'white': 0, 'black': 0};
  //   }
  //
  //   /// board is flat list
  //   for (final piece in board) {
  //     if (piece == null) continue;
  //
  //     final value = _pieceValue(piece.type.name);
  //
  //     if (piece.color == 'w') {
  //       white += value;
  //     } else {
  //       black += value;
  //     }
  //   }
  //
  //   return {
  //     'white': white,
  //     'black': black,
  //   };
  // }
  //
  //
  // int _pieceValue(String type) {
  //   switch (type) {
  //     case 'p':
  //       return 1;
  //
  //     case 'n':
  //     case 'b':
  //       return 3;
  //
  //     case 'r':
  //       return 5;
  //
  //     case 'q':
  //       return 9;
  //
  //     case 'k':
  //       return 0; // King not counted
  //
  //     default:
  //       return 0;
  //   }
  // }
  @override
  void initState() {
    super.initState();
    controller = ChessBoardController();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final gs = Provider.of<GameService>(context, listen: false);

      controller.loadFen(gs.currentFen);
      gs.updateFromFen(gs.currentFen);
      
      gs.addListener(() {
        if (!mounted) return;
        if (gs.isTimeOut && !_gameOverShown) {
          _gameOverShown = true;
          SoundService.playGameOver();
          _showGameEndDialog("${gs.timeoutWinner} Wins on Time!");
        }
      });

      controller.addListener(() async {
        if (_isAIMoving) return;

        final newFen = controller.getFen();
        if (newFen == gs.currentFen) return;

        /// Detect capture
        /// Detect capture
        final lastMove = controller.getLastMove();
        bool isCapture = false;

        if (lastMove != null) {
          /// Count pieces BEFORE move
          final beforeCount =
              gs.chess.board?.where((p) => p != null).length ?? 0;

          /// Make move temporarily
          gs.chess.move({
            "from": lastMove.from,
            "to": lastMove.to,
            "promotion": "q"
          });

          /// Count pieces AFTER move
          final afterCount =
              gs.chess.board?.where((p) => p != null).length ?? 0;

          if (afterCount < beforeCount) {
            isCapture = true;
          }

          /// Undo move
          gs.chess.undo();
        }
        // final lastMove = controller.getLastMove();
        // bool isCapture = false;
        //
        // if (lastMove != null) {
        //   final move = gs.chess.move({
        //     "from": lastMove.from,
        //     "to": lastMove.to,
        //     "promotion": "q"
        //   });
        //
        //   if (move != null && move.captured != null) {
        //     isCapture = true;
        //   }
        //
        //   gs.chess.undo();
        // }

        gs.updateFromFen(newFen);

        /// 🔊 SOUNDS
        if (!gs.isAITurn) {
          if (isCapture) {
            SoundService.playCapture();
          } else {
            SoundService.playMove();
          }
        }

        if (gs.chess.in_check) {
          SoundService.playCheck();
        }

        /// 🏁 GAME END DETECTION
        if (gs.chess.in_checkmate && !_gameOverShown) {
          _gameOverShown = true;
          SoundService.playGameOver();

          final winner =
          gs.chess.turn == chess_lib.Color.WHITE ? "BLACK" : "WHITE";

          _showGameEndDialog("$winner Wins by Checkmate!");
        }

        else if ((gs.chess.in_draw ||
            gs.chess.in_stalemate ||
            gs.chess.in_threefold_repetition ||
            gs.chess.insufficient_material) && !_gameOverShown) {
            
          _gameOverShown = true;
          SoundService.playGameOver();
          _showGameEndDialog("Game Drawn");
        }
        // if (gs.chess.in_checkmate) {
        //   SoundService.playGameOver();
        // }

        /// Arrow
        if (lastMove != null) {
          final box =
          _boardKey.currentContext?.findRenderObject() as RenderBox?;
          if (box != null) {
            final size = box.size.width;
            setState(() {
              arrowStart = squareToOffset(lastMove.from, size);
              arrowEnd = squareToOffset(lastMove.to, size);
            });
          }
        }

        setState(() {
          _selectedSquare = null;
          _legalMoves.clear();
        });

        /// AI MOVE
        /// 🤖 AI MOVE
        if (gs.vsAI && gs.isAITurn) {

          /// Disable board immediately
          setState(() => _isAIMoving = true);

          await Future.delayed(const Duration(milliseconds: 300));

          final moved = await gs.performAIMove();

          if (moved) {
            controller.loadFen(gs.currentFen);

            /// Show AI move arrow clearly before unlocking
            final lastMove = controller.getLastMove();

            if (lastMove != null) {
              final box =
              _boardKey.currentContext?.findRenderObject() as RenderBox?;
              if (box != null) {
                final size = box.size.width;
                setState(() {
                  arrowStart = squareToOffset(lastMove.from, size);
                  arrowEnd = squareToOffset(lastMove.to, size);
                });
              }
            }

            SoundService.playMove();
          }

          /// Small delay so user sees AI move
          await Future.delayed(const Duration(milliseconds: 400));

          /// Enable board again
          setState(() => _isAIMoving = false);
        }
        // if (gs.vsAI && gs.isAITurn) {
        //   await Future.delayed(const Duration(milliseconds: 300));
        //
        //   _isAIMoving = true;
        //   final moved = await gs.performAIMove();
        //   _isAIMoving = false;
        //
        //   if (moved) {
        //     controller.loadFen(gs.currentFen);
        //     SoundService.playMove();
        //   }
        // }
      });
    });
  }

  /// 🏆 GAME END DIALOG
  void _showGameEndDialog(String title) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events,
                    color: Colors.amber, size: 60),

                const SizedBox(height: 16),

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _restartGame();
                      },
                      child: const Text("Play Again"),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text("Close"),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }


  /// 🔄 Restart Game
  void _restartGame() {
    final gs = Provider.of<GameService>(context, listen: false);

    gs.reset();
    controller.loadFen(gs.currentFen);

    setState(() {
      arrowStart = null;
      arrowEnd = null;
      _selectedSquare = null;
      _legalMoves.clear();
      _gameOverShown = false;
    });
  }

  /// 🎯 Tap → Legal Moves
  void _onBoardTap(TapDownDetails details) {
    final gs = Provider.of<GameService>(context, listen: false);

    final box = _boardKey.currentContext!.findRenderObject() as RenderBox;
    final pos = box.globalToLocal(details.globalPosition);

    final size = box.size.width / 8;

    final fileIndex = pos.dx ~/ size;
    final rankIndex = pos.dy ~/ size;

    if (fileIndex < 0 || fileIndex > 7) return;
    if (rankIndex < 0 || rankIndex > 7) return;

    final file = "abcdefgh"[fileIndex];
    final rank = (8 - rankIndex).toString();
    final sq = "$file$rank";

    final moves = gs.chess
        .generate_moves()
        .where((m) => m.fromAlgebraic == sq)
        .toList();

    setState(() {
      _selectedSquare = sq;
      _legalMoves = moves
          .map((m) => HighlightMove(
        m.toAlgebraic,
        ui.Color.fromARGB(140, 30, 144, 255),
      ))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gs = Provider.of<GameService>(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    return Scaffold(
      backgroundColor: const ui.Color(0xFF09090B),
      appBar: AppBar(
        title: const Text("Pro GobChess Arena", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white)),
        centerTitle: true,
        backgroundColor: const ui.Color(0xFF18181B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              gs.reset();
              controller.loadFen(gs.currentFen);
            },
          ),
          IconButton(
            icon: const Icon(Icons.undo, color: Colors.white),
            onPressed: gs.canUndo
                ? () {
                    gs.undo();
                    controller.loadFen(gs.currentFen);
                  }
                : null,
          ),
        ],
      ),
      body: SafeArea(
        child: isDesktop ? _buildDesktopLayout(gs) : _buildMobileLayout(gs),
      ),
    );
  }

  Widget _buildDesktopLayout(GameService gs) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildEvalBar(gs),
              const SizedBox(width: 24),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700, maxHeight: 700),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _buildBoardPlayArea(gs),
                  ),
                ),
              ),
              const SizedBox(width: 40),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 450),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: Colors.white.withOpacity(0.05))),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _playerPanel("BLACK"),
                const SizedBox(height: 24),
                Expanded(child: _moveHistoryList(gs)),
                const SizedBox(height: 24),
                _playerPanel("WHITE"),
                const Spacer(),
                if (kIsWeb) const WebAdBanner(adSlot: "9905051423") else const MobileBannerAd(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(GameService gs) {
    return Column(
      children: [
        const SizedBox(height: 8),
        _playerPanel("BLACK"),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildEvalBar(gs),
              const SizedBox(width: 8),
              Flexible(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: _buildBoardPlayArea(gs),
                ),
              ),
            ],
          ),
        ),
        _moveHistoryList(gs),
        _playerPanel("WHITE"),
        const SizedBox(height: 8),
        if (kIsWeb) const WebAdBanner(adSlot: "9905051423") else const MobileBannerAd(),
      ],
    );
  }

  Widget _buildBoardPlayArea(GameService gs) {
    return GestureDetector(
      onTapDown: _onBoardTap,
      child: Stack(
        children: [
          /// ♟️ CHESS BOARD
          AbsorbPointer(
            absorbing: _isAIMoving,
            child: ChessBoard(
              key: _boardKey,
              controller: controller,
              boardColor: BoardColor.brown,
              enableUserMoves: true,
            ),
          ),

          /// 🔵 LEGAL MOVE DOTS
          ..._legalMoves.map((m) {
            final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
            if (box == null) return const SizedBox.shrink();

            final pos = squareToOffset(m.square, box.size.width);

            return Positioned(
              left: pos.dx - 10,
              top: pos.dy - 10,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: m.highlightColor.withOpacity(0.8),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),

          /// 🟠 LAST MOVE ARROW
          if (arrowStart != null && arrowEnd != null)
            CustomPaint(
              size: Size.infinite,
              painter: ArrowPainter(
                from: arrowStart!,
                to: arrowEnd!,
              ),
            ),

          /// 🤖 AI THINKING OVERLAY
          if (_isAIMoving)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: 1,
              child: Container(
                color: Colors.black.withOpacity(0.6),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 4,
                      ),
                      SizedBox(height: 20),
                      Text(
                        "AI is Thinking...",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 📜 SCROLLABLE MOVE HISTORY
  Widget _moveHistoryList(GameService gs) {
    if (gs.chess.history.isEmpty) return const SizedBox.shrink();

    final rawHistory = gs.chess.history;
    final List<String> history = rawHistory.map((m) {
      if (m is Map) {
        return (m as Map)['san']?.toString() ?? '?';
      }
      return m.toString();
    }).toList();

    final pairs = <String>[];
    for (int i = 0; i < history.length; i += 2) {
      final moveNumber = (i ~/ 2) + 1;
      final whiteMove = history[i];
      final blackMove = (i + 1 < history.length) ? history[i + 1] : '';
      pairs.add("$moveNumber. $whiteMove $blackMove".trim());
    }

    final ScrollController scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.jumpTo(scrollController.position.maxScrollExtent);
      }
    });

    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Container(
      height: isDesktop ? null : 50,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const ui.Color(0xFF18181B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListView.builder(
        controller: scrollController,
        scrollDirection: isDesktop ? Axis.vertical : Axis.horizontal,
        padding: isDesktop ? const EdgeInsets.all(12) : const EdgeInsets.symmetric(horizontal: 8),
        itemCount: pairs.length,
        itemBuilder: (context, index) {
          final isLast = index == pairs.length - 1;
          final item = _historyItem(pairs[index], isLast);
          return isDesktop ? item : Center(child: item);
        },
      ),
    );
  }

  Widget _historyItem(String text, bool isLast) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isLast ? Colors.white.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isLast ? Colors.white : Colors.white60,
          fontSize: 14,
          fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  /// 📊 EQUILIBRIUM / EVALUATION BAR
  Widget _buildEvalBar(GameService gs) {
    if (gs.chess.board == null) return const SizedBox.shrink();

    double rawEval = gs.evaluateBoard;
    double clamped = rawEval.clamp(-10.0, 10.0);
    double whitePercentage = (clamped + 10) / 20;

    return Container(
      width: 28,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: const ui.Color(0xFF18181B),
        border: Border.all(color: Colors.white12, width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10)
        ],
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // White Area
          FractionallySizedBox(
            heightFactor: whitePercentage,
            widthFactor: 1.0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: const Radius.circular(7),
                  top: Radius.circular(whitePercentage >= 0.98 ? 7 : 0),
                ),
              ),
            ),
          ),
          // Advantage Indicator
          Positioned(
            top: rawEval < 0 ? 10 : null,
            bottom: rawEval >= 0 ? 10 : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: rawEval < 0 ? Colors.black45 : Colors.white54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                rawEval.abs().toStringAsFixed(1),
                style: TextStyle(
                  color: rawEval < 0 ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
            ),
          ),
          // Center line
          Align(
            alignment: Alignment.center,
            child: Container(
              height: 1,
              width: double.infinity,
              color: Colors.grey.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  /// 👤 PLAYER PANEL WITH SCORE
  Widget _playerPanel(String name) {
    final gs = Provider.of<GameService>(context);
    final scoreCalc = ScoreCalculator(controller.game);
    final score = scoreCalc.calculateAdvantage();

    final playerScore = name == "WHITE" ? score['white']! : score['black']!;

    final timerDuration = name == "WHITE" ? gs.whiteTime : gs.blackTime;
    final minutes = timerDuration.inMinutes.toString().padLeft(2, '0');
    final seconds = (timerDuration.inSeconds % 60).toString().padLeft(2, '0');

    final isTurn = name == "WHITE"
        ? gs.chess.turn == chess_lib.Color.WHITE
        : gs.chess.turn == chess_lib.Color.BLACK;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isTurn ? Colors.white.withOpacity(0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTurn ? Colors.orange.withOpacity(0.5) : Colors.white10,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              name == "WHITE" ? Icons.person : Icons.person_outline,
              color: Colors.white70,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: isTurn ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: 1,
                  ),
                ),
                if (playerScore > 0)
                  Text(
                    "+$playerScore",
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isTurn ? Colors.orange : const ui.Color(0xFF18181B),
              borderRadius: BorderRadius.circular(10),
              boxShadow: isTurn
                  ? [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 8)]
                  : null,
            ),
            child: Text(
              "$minutes:$seconds",
              style: TextStyle(
                color: isTurn ? Colors.black : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}