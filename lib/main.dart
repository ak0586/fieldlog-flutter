import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'screens/startup.dart';

void main() => runApp(const Fieldlog());

/// Configure the app once. Startup opens storage before showing the visit list.
class Fieldlog extends StatelessWidget {
  const Fieldlog({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fieldlog',
    debugShowCheckedModeBanner: false,
    theme: fieldlogTheme,
    home: const Startup(),
  );
}
