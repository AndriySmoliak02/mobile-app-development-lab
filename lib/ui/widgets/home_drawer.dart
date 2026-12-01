import 'package:material_ui/material_ui.dart';

enum HomeTab { routines, monitoring }

class HomeDrawer extends StatelessWidget {
  final HomeTab selectedTab;
  final ValueChanged<HomeTab> onTabSelected;

  const HomeDrawer({
    required this.selectedTab,
    required this.onTabSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      selectedIndex: selectedTab.index,
      onDestinationSelected: (int index) {
        onTabSelected(HomeTab.values[index]);
        Navigator.pop(context);
      },
      children: const [
        Padding(
          padding: EdgeInsets.fromLTRB(28, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.hub, color: Colors.teal),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Smart Sync Hub',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Divider(),
        NavigationDrawerDestination(
          icon: Icon(Icons.schedule_outlined),
          selectedIcon: Icon(Icons.schedule),
          label: Text('Routines'),
        ),
        NavigationDrawerDestination(
          icon: Icon(Icons.sensors_outlined),
          selectedIcon: Icon(Icons.sensors),
          label: Text('Monitoring'),
        ),
      ],
    );
  }
}
