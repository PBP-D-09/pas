import 'package:material_ui/material_ui.dart';
import '../../domain/entities/catalog.dart';

// for other module, this is the menu item card that holds each menu item object
class MenuItemCard extends StatelessWidget {
  const MenuItemCard({super.key, required this.menuItem});

  final MenuItem menuItem; 
  
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => (),
    child: Card(),
  );
}