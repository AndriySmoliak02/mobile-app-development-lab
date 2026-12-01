import 'package:dio/dio.dart';
import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/data/network/api_error_mapper.dart';

class RoutineApiClient {
  static const String routinesPath = '/routines';

  final Dio _dio;

  const RoutineApiClient(this._dio);

  void _ensureSuccessStatus(Response<dynamic> response) {
    final status = response.statusCode;
    if (status == null || status < 200 || status >= 300) {
      throw ApiErrorMapper.fromStatusCode(status);
    }
  }

  RoutineDto _parseSingleRoutine(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected routine JSON object.');
    }
    return RoutineDto.fromJson(data);
  }

  Future<List<RoutineDto>> fetchRoutines() async {
    try {
      final response = await _dio.get<dynamic>(routinesPath);
      _ensureSuccessStatus(response);

      final data = response.data;
      if (data is! List<dynamic>) {
        throw const FormatException('Expected list of routines.');
      }

      return data.map<RoutineDto>(_parseSingleRoutine).toList();
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  Future<RoutineDto> createRoutine(RoutineDto routine) async {
    try {
      final response = await _dio.post<dynamic>(
        routinesPath,
        data: routine.toJson(),
      );
      _ensureSuccessStatus(response);
      return _parseSingleRoutine(response.data);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  Future<RoutineDto> updateRoutine(RoutineDto routine) async {
    try {
      final response = await _dio.put<dynamic>(
        '$routinesPath/${routine.id}',
        data: routine.toJson(),
      );
      _ensureSuccessStatus(response);
      return _parseSingleRoutine(response.data);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }

  Future<void> deleteRoutine(String id) async {
    try {
      final response = await _dio.delete<dynamic>('$routinesPath/$id');
      _ensureSuccessStatus(response);
    } catch (error) {
      throw ApiErrorMapper.fromError(error);
    }
  }
}
