import 'package:flutter/foundation.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';

class RoutinesController extends ChangeNotifier {
  final IRoutineRepository routineRepository;

  List<Routine> _routines = [];
  bool _isLoading = true;
  bool _isMutating = false;
  bool _isDisposed = false;

  RoutinesController({required this.routineRepository});

  List<Routine> get routines => List<Routine>.unmodifiable(_routines);
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;

  Future<void> loadRoutines() async {
    final fetchedRoutines = await routineRepository.getAllRoutines();
    if (_isDisposed) return;
    _routines = List<Routine>.of(fetchedRoutines);
    _isLoading = false;
    notifyListeners();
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
    });
  }

  Future<void> updateRoutine(Routine updated) {
    return _runMutation(() async {
      await routineRepository.updateRoutine(updated);
      if (_isDisposed) return;
      final index = _routines.indexWhere((item) => item.id == updated.id);
      if (index != -1) {
        _routines[index] = updated;
      }
    });
  }

  Future<void> deleteRoutine(String id) {
    return _runMutation(() async {
      await routineRepository.deleteRoutine(id);
      if (_isDisposed) return;
      _routines.removeWhere((item) => item.id == id);
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
