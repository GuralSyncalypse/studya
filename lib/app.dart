import 'package:material_ui/material_ui.dart';

import 'data/study_repository.dart';
import 'ui/colors.dart';
import 'ui/home_page.dart';

class StudyApp extends StatelessWidget {
  const StudyApp({super.key, this.repository = const StudyRepository()});
  final StudyRepository repository;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Studya',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: teal),
      scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F7F6),
        foregroundColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    ),
    home: HomePage(repository: repository),
  );
}
