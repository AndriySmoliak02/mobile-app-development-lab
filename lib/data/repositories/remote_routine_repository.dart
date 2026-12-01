import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/data/network/api_error_mapper.dart';
import 'package:flutter_app/data/network/routine_api_client.dart';
import 'package:flutter_app/data/repositories/hive_routine_repository.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';

class RemoteRoutineRepository implements IRoutineRepository {
  final RoutineApiClient apiClient;
  final HiveRoutineRepository localCache;
  final IConnectivityService connectivityService;
  final Map<String, String> _localToRemoteId = {};

  RemoteRoutineRepository({
    required this.apiClient,
    required this.localCache,
    required this.connectivityService,
  });

  @override
  Future<List<Routine>> getAllRoutines() async {
    final isOnline = await connectivityService.hasConnection();
    if (!isOnline) {
      return _loadCachedOrThrow(
        const ApiException(
          'No internet connection and no cached routines available.',
          isNetworkError: true,
        ),
      );
    }

    try {
      final remoteDtos = await apiClient.fetchRoutines();
      final routines = remoteDtos.map((dto) => dto.toDomain()).toList();
      await localCache.replaceAll(routines);
      _localToRemoteId.clear();
      return routines;
    } catch (error) {
      return _loadCachedOrThrow(ApiErrorMapper.fromError(error));
    }
  }

  @override
  Future<void> addRoutine(Routine routine) async {
    await _ensureOnline('Cannot add routines while offline.');
    final created = await apiClient.createRoutine(
      RoutineDto.fromDomain(routine),
    );
    final domainRoutine = created.toDomain();
    _localToRemoteId[routine.id] = domainRoutine.id;
    await localCache.addRoutine(domainRoutine);
  }

  @override
  Future<void> updateRoutine(Routine routine) async {
    await _ensureOnline('Cannot update routines while offline.');
    final remoteId = _resolveRemoteId(routine.id);
    final updated = await apiClient.updateRoutine(
      RoutineDto.fromDomain(routine.copyWith(id: remoteId)),
    );
    await localCache.updateRoutine(updated.toDomain());
  }

  @override
  Future<void> deleteRoutine(String id) async {
    await _ensureOnline('Cannot delete routines while offline.');
    final remoteId = _resolveRemoteId(id);
    await apiClient.deleteRoutine(remoteId);
    _localToRemoteId.remove(id);
    await localCache.deleteRoutine(remoteId);
  }

  String _resolveRemoteId(String id) => _localToRemoteId[id] ?? id;

  Future<void> _ensureOnline(String offlineMessage) async {
    if (!await connectivityService.hasConnection()) {
      throw ApiException(offlineMessage, isNetworkError: true);
    }
  }

  Future<List<Routine>> _loadCachedOrThrow(ApiException fallbackError) async {
    final cached = await localCache.getAllRoutines();
    if (cached.isNotEmpty) {
      return cached;
    }
    throw fallbackError;
  }
}
