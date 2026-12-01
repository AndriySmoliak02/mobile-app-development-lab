import 'package:flutter/foundation.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';

class RoutinesController extends ChangeNotifier {
  final IRoutineRepository routineRepository;

  List<Routine> _routines = [];
  late Future<List<Routine>> _routinesFuture;
  bool _isMutating = false;
  bool _isDisposed = false;

  RoutinesController({required this.routineRepository});

  Future<List<Routine>> get routinesFuture => _routinesFuture;
  bool get isMutating => _isMutating;

  Future<List<Routine>> loadRoutines() {
    _routinesFuture = _fetchRoutines()..ignore();
    if (!_isDisposed) {
      notifyListeners();
    }
    return _routinesFuture;
  }

  Future<void> refresh() async {
    try {
      await loadRoutines();
    } catch (_) {
      // Errors are displayed inside FutureBuilder via routinesFuture.
    }
  }

  Future<List<Routine>> _fetchRoutines() async {
    final fetchedRoutines = await routineRepository.getAllRoutines();
    if (_isDisposed) {
      return List<Routine>.unmodifiable(_routines);
    }
    _routines = List<Routine>.of(fetchedRoutines);
    return List<Routine>.unmodifiable(_routines);
  }

  void _publishCachedRoutines() {
    _routinesFuture = Future<List<Routine>>.value(
      List<Routine>.unmodifiable(_routines),
    );
  }

  Future<void> _runMutation(Future<void> Function() action) async {
    if (_isMutating || _isDisposed) return;

    _isMutating = true;
    notifyListeners();
    try {
      await action();
    } finally {
      if (!_isDisposed) {
        _isMutating = false;
        notifyListeners();
      }
    }
  }

  Future<void> toggleRoutine(Routine routine, bool isActive) {
    return updateRoutine(routine.copyWith(isActive: isActive));
  }

  Future<void> addRoutine(Routine routine) {
    return _runMutation(() async {
      await routineRepository.addRoutine(routine);
      if (_isDisposed) return;
      _routines.add(routine);
      _publishCachedRoutines();
    });
  }

  Future<void> updateRoutine(Routine updated) {
    return _runMutation(() async {
      await routineRepository.updateRoutine(updated);
      if (_isDisposed) return;
      final index = _routines.indexWhere((item) => item.id == updated.id);
      if (index != -1) {
        _routines[index] = updated;
        _publishCachedRoutines();
      }
    });
  }

  Future<void> deleteRoutine(String id) {
    return _runMutation(() async {
      await routineRepository.deleteRoutine(id);
      if (_isDisposed) return;
      _routines.removeWhere((item) => item.id == id);
      _publishCachedRoutines();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
