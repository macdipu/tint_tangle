import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';

class ProgressState extends Equatable {
  const ProgressState({this.stars = const {}, this.loaded = false});

  /// Best stars per level number (1-3). Missing = not completed.
  final Map<int, int> stars;
  final bool loaded;

  /// Highest level the player may open: one past the last completed level.
  int get nextLevel {
    var n = 1;
    while (stars.containsKey(n)) {
      n++;
    }
    return n;
  }

  bool isUnlocked(int level) => level <= nextLevel;

  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  @override
  List<Object?> get props => [stars, loaded];
}

class ProgressCubit extends Cubit<ProgressState> {
  ProgressCubit(this._repo) : super(const ProgressState());

  final ProgressRepository _repo;

  Future<void> load() async {
    emit(ProgressState(stars: await _repo.loadStars(), loaded: true));
  }

  Future<void> levelCompleted(int level, int stars) async {
    await _repo.saveStars(level, stars);
    emit(ProgressState(stars: await _repo.loadStars(), loaded: true));
  }
}
