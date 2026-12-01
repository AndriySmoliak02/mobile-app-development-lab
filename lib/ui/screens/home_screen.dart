import 'dart:async';

import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/ui/controllers/home_status_controller.dart';
import 'package:flutter_app/ui/controllers/routines_controller.dart';
import 'package:flutter_app/ui/screens/tabs/monitoring_tab.dart';
import 'package:flutter_app/ui/screens/tabs/routines_tab.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/home_drawer.dart';
import 'package:flutter_app/ui/widgets/home_scaffold.dart';
import 'package:flutter_app/ui/widgets/routine_form_dialog.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatefulWidget {
  final IRoutineRepository routineRepository;
  final IConnectivityService connectivityService;
  final IMqttService mqttService;

  const HomeScreen({
    required this.routineRepository,
    required this.connectivityService,
    required this.mqttService,
    super.key,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  HomeTab _selectedTab = HomeTab.routines;
  late final HomeStatusController _statusController;
  late final RoutinesController _routinesController;

  @override
  void initState() {
    super.initState();
    _statusController = HomeStatusController(
      connectivityService: widget.connectivityService,
      mqttService: widget.mqttService,
    )..init();
    _routinesController = RoutinesController(
      routineRepository: widget.routineRepository,
    );
    unawaited(_routinesController.loadRoutines());
  }

  @override
  void dispose() {
    _statusController.dispose();
    _routinesController.dispose();
    super.dispose();
  }

  Future<void> _saveRoutine([Routine? existing]) async {
    if (_routinesController.isMutating) return;

    final result = await showRoutineFormDialog(
      context: context,
      initialRoutine: existing,
    );
    if (result == null || !mounted) return;

    if (existing == null) {
      await _routinesController.addRoutine(result);
    } else {
      await _routinesController.updateRoutine(result);
    }
  }

  Future<void> _deleteRoutine(Routine routine) async {
    if (_routinesController.isMutating) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Routine',
      content: 'Are you sure you want to delete "${routine.title}"?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    await _routinesController.deleteRoutine(routine.id);
  }

  Widget _buildCurrentTab() {
    if (_selectedTab == HomeTab.routines) {
      return RoutinesTab(
        routines: _routinesController.routines,
        isLoading: _routinesController.isLoading,
        onToggle: _routinesController.toggleRoutine,
        onEdit: _saveRoutine,
        onDelete: _deleteRoutine,
      );
    }
    return MonitoringTab(
      status: _statusController.mqttStatus,
      latestReading: _statusController.latestReading,
      isOffline: _statusController.isOffline,
      onReconnect: _statusController.reconnect,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_statusController, _routinesController]),
      builder: (context, _) => HomeScaffold(
        scaffoldKey: _scaffoldKey,
        selectedTab: _selectedTab,
        isOffline: _statusController.isOffline,
        isMutating: _routinesController.isMutating,
        onTabSelected: (HomeTab tab) {
          if (_selectedTab != tab) setState(() => _selectedTab = tab);
        },
        onAddRoutine: _saveRoutine,
        body: _buildCurrentTab(),
      ),
    );
  }
}
