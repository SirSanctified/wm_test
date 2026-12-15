import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Wiremit Test App', style: WmType.display)),
      ),
    );
  }
}
