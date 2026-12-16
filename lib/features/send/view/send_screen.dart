import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

class SendScreen extends StatelessWidget {
  const SendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Semantics(
      child: MaterialApp(
        color: tokens.background,
        home: Scaffold(
          body: Center(
            child: Text('The send page will be here', style: WmType.title),
          ),
        ),
      ),
    );
  }
}
