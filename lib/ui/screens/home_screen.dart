import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/ui/screens/tabs/monitoring_tab.dart';
import 'package:flutter_app/ui/screens/tabs/routines_tab.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/home_drawer.dart';
import 'package:flutter_app/ui/widgets/offline_banner.dart';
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
  List<Routine> _routines = [];
  bool _isLoading = true;
  bool _isMutating = false;
  bool _isOffline = false;
  late MqttStatus _mqttStatus;
  SensorReading? _latestReading;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<MqttStatus>? _mqttStatusSubscription;
  StreamSubscription<SensorReading>? _mqttReadingSubscription;

  @override
  void initState() {
    super.initState();
    _mqttStatus = widget.mqttService.currentStatus;
    _latestReading = widget.mqttService.latestReading;
    _initMqtt();
    _initConnectivity();
    _loadRoutines();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _mqttStatusSubscription?.cancel();
    _mqttReadingSubscription?.cancel();
    super.dispose();
  }

  void _initMqtt() {
    _mqttStatusSubscription = widget.mqttService.status.listen((status) {
      if (!mounted) return;
      setState(() => _mqttStatus = status);
    });
    _mqttReadingSubscription = widget.mqttService.readings.listen((reading) {
      if (!mounted) return;
      setState(() => _latestReading = reading);
    });
  }

  void _initConnectivity() {
    _connectivitySubscription = widget.connectivityService.onConnectivityChanged
        .listen((isOnline) {
          if (!mounted) return;
          setState(() => _isOffline = !isOnline);
          if (isOnline) {
            unawaited(widget.mqttService.connect());
          } else {
            widget.mqttService.disconnect();
          }
        });
    _checkInitialConnectivity();
  }

  Future<void> _checkInitialConnectivity() async {
    final isOnline = await widget.connectivityService.hasConnection();
    if (!mounted) return;
    setState(() => _isOffline = !isOnline);
    if (isOnline) {
      unawaited(widget.mqttService.connect());
    }
  }

  void _handleReconnect() {
    if (_isOffline || _mqttStatus == MqttStatus.connecting) return;
    unawaited(widget.mqttService.connect());
  }

  Future<void> _loadRoutines() async {
    final fetchedRoutines = await widget.routineRepository.getAllRoutines();
    if (!mounted) return;
    setState(() {
      _routines = List<Routine>.of(fetchedRoutines);
      _isLoading = false;
    });
  }

  Future<void> _runMutation(Future<void> Function() action) async {
    if (_isMutating) return;

    setState(() => _isMutating = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  void _replaceRoutine(Routine updated) {
    final index = _routines.indexWhere((item) => item.id == updated.id);
    if (index != -1) {
      _routines[index] = updated;
    }
  }

  Future<void> _toggleRoutine(Routine routine, bool newValue) async {
    final updated = routine.copyWith(isActive: newValue);
    await _runMutation(() async {
      await widget.routineRepository.updateRoutine(updated);
      if (!mounted) return;
      setState(() => _replaceRoutine(updated));
    });
  }

  Future<void> _addRoutine() async {
    if (_isMutating) return;

    final newRoutine = await showRoutineFormDialog(context: context);
    if (newRoutine == null || !mounted) return;

    await _runMutation(() async {
      await widget.routineRepository.addRoutine(newRoutine);
      if (!mounted) return;
      setState(() => _routines.add(newRoutine));
    });
  }

  Future<void> _editRoutine(Routine routine) async {
    if (_isMutating) return;

    final updated = await showRoutineFormDialog(
      context: context,
      initialRoutine: routine,
    );
    if (updated == null || !mounted) return;

    await _runMutation(() async {
      await widget.routineRepository.updateRoutine(updated);
      if (!mounted) return;
      setState(() => _replaceRoutine(updated));
    });
  }

  Future<void> _deleteRoutine(Routine routine) async {
    if (_isMutating) return;

    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Routine',
      content: 'Are you sure you want to delete "${routine.title}"?',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    await _runMutation(() async {
      await widget.routineRepository.deleteRoutine(routine.id);
      if (!mounted) return;
      setState(() {
        _routines.removeWhere((item) => item.id == routine.id);
      });
    });
  }

  Widget _buildCurrentTab() {
    switch (_selectedTab) {
      case HomeTab.routines:
        return RoutinesTab(
          routines: _routines,
          isLoading: _isLoading,
          onToggle: _toggleRoutine,
          onEdit: _editRoutine,
          onDelete: _deleteRoutine,
        );
      case HomeTab.monitoring:
        return MonitoringTab(
          broker: widget.mqttService.broker,
          topic: widget.mqttService.topic,
          status: _mqttStatus,
          latestReading: _latestReading,
          isOffline: _isOffline,
          onReconnect: _handleReconnect,
        );
    }
  }

  Widget _buildBody() {
    return Column(
      children: [
        OfflineBanner(isOffline: _isOffline),
        if (_isMutating) const LinearProgressIndicator(),
        Expanded(child: _buildCurrentTab()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _selectedTab == HomeTab.routines
        ? 'My IoT Routines'
        : 'Sensor Monitoring';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          _scaffoldKey.currentState?.closeDrawer();
          return;
        }
        final shouldExit = await showConfirmDialog(
          context: context,
          title: 'Exit App',
          content: 'Are you sure you want to leave?',
          confirmLabel: 'Exit',
        );
        if (shouldExit) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: HomeDrawer(
          selectedTab: _selectedTab,
          onTabSelected: (HomeTab tab) {
            if (_selectedTab != tab) {
              setState(() => _selectedTab = tab);
            }
          },
        ),
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              icon: const Icon(Icons.person),
              onPressed: () {
                Navigator.pushNamed(context, '/profile');
              },
            ),
          ],
        ),
        body: _buildBody(),
        floatingActionButton: _selectedTab == HomeTab.routines
            ? FloatingActionButton(
                onPressed: _isMutating ? null : _addRoutine,
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }
}
