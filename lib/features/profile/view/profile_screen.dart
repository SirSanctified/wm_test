import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('The profile page will be here', style: WmType.title),
        ),
      ),
    );
  }
}
