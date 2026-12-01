import 'package:flutter/services.dart';
import 'package:flutter_app/ui/widgets/confirm_dialog.dart';
import 'package:flutter_app/ui/widgets/home_drawer.dart';
import 'package:flutter_app/ui/widgets/offline_banner.dart';
import 'package:material_ui/material_ui.dart';

class HomeScaffold extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final HomeTab selectedTab;
  final bool isOffline;
  final bool isMutating;
  final ValueChanged<HomeTab> onTabSelected;
  final VoidCallback onAddRoutine;
  final Widget body;

  const HomeScaffold({
    required this.scaffoldKey,
    required this.selectedTab,
    required this.isOffline,
    required this.isMutating,
    required this.onTabSelected,
    required this.onAddRoutine,
    required this.body,
    super.key,
  });

  Future<void> _handlePop(
    BuildContext context,
    bool didPop,
    Object? result,
  ) async {
    if (didPop) return;
    if (scaffoldKey.currentState?.isDrawerOpen ?? false) {
      scaffoldKey.currentState?.closeDrawer();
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
  }

  @override
  Widget build(BuildContext context) {
    final isRoutinesTab = selectedTab == HomeTab.routines;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) =>
          _handlePop(context, didPop, result),
      child: Scaffold(
        key: scaffoldKey,
        drawer: HomeDrawer(
          selectedTab: selectedTab,
          onTabSelected: onTabSelected,
        ),
        appBar: AppBar(
          title: Text(isRoutinesTab ? 'My IoT Routines' : 'Sensor Monitoring'),
          actions: [
            IconButton(
              icon: const Icon(Icons.person),
              onPressed: () => Navigator.pushNamed(context, '/profile'),
            ),
          ],
        ),
        body: Column(
          children: [
            OfflineBanner(isOffline: isOffline),
            if (isMutating) const LinearProgressIndicator(),
            Expanded(child: body),
          ],
        ),
        floatingActionButton: isRoutinesTab
            ? FloatingActionButton(
                onPressed: isMutating ? null : onAddRoutine,
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }
}
