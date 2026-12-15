import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('The activity page will be here', style: WmType.title),
        ),
      ),
    );
  }
}
