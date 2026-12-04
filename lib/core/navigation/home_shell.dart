import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = <BottomNavigationBarItem>[
    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
    BottomNavigationBarItem(
      icon: Icon(Icons.restaurant_menu),
      label: 'Catalog',
    ),
    BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'Orders'),
    BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
    BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Reviews'),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Accounts'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(index),
        items: _destinations,
      ),
    );
  }
}
