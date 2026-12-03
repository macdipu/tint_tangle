import 'package:material_ui/material_ui.dart';

/// Temporary entry point until M3 (bootstrap + app + game).
void main() => runApp(const _Placeholder());

class _Placeholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Tint Tangle'))),
    );
  }
}
