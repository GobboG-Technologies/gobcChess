import 'package:flutter/material.dart';
import 'package:chess/chess.dart' as chess_lib hide Color;


class HighlightMove {
  final String square;
  final Color color;

  HighlightMove(this.square, this.color);
}
