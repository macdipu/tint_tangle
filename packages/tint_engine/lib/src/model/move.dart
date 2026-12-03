import 'package:equatable/equatable.dart';

/// One pour: [count] layers of [color] moved from bottle [from] to [to].
class Move extends Equatable {
  const Move({
    required this.from,
    required this.to,
    required this.count,
    required this.color,
  });

  final int from;
  final int to;
  final int count;
  final int color;

  @override
  List<Object?> get props => [from, to, count, color];

  @override
  String toString() => 'Move($from->$to x$count color $color)';
}
