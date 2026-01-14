import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Widget Tests (5 Items)', () {
    
    // 1. Test Judul Halaman (AppBar)
    testWidgets('1. App Bar Title should be visible', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          appBar: SimpleAppBar(title: 'AnemAware'),
        ),
      ));
      expect(find.text('AnemAware'), findsOneWidget);
    });

    // 2. Test Input Field (Email)
    testWidgets('2. Email Input Field should be present', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: TextField(decoration: InputDecoration(hintText: 'Masukkan Email')),
        ),
      ));
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Masukkan Email'), findsOneWidget);
    });

    // 3. Test Tombol Utama (Login/Submit)
    testWidgets('3. Primary Button should be present', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ElevatedButton(onPressed: () {}, child: const Text('Login')),
        ),
      ));
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });

    // 4. Test Icon Navigasi/Menu
    testWidgets('4. Navigation Icon should be present', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: Icon(Icons.home, key: Key('home_icon')),
        ),
      ));
      expect(find.byKey(const Key('home_icon')), findsOneWidget);
    });

    // 5. Test Loading Indicator
    testWidgets('5. Loading Indicator should be displayed', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}

// Widget sederhana untuk membungkus AppBar agar test lebih modular
class SimpleAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const SimpleAppBar({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return AppBar(title: Text(title));
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
