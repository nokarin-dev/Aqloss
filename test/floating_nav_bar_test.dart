import 'package:aqloss/widgets/ui/floating_nav_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('nav pill does not grow by the system inset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        builder: (context, child) {
          final data = MediaQuery.of(context);
          return MediaQuery(
            data: data.copyWith(
              padding: data.padding.copyWith(bottom: 48),
              viewPadding: data.viewPadding.copyWith(bottom: 48),
            ),
            child: child!,
          );
        },
        home: const Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: FloatingNavBar(selectedIndex: 0, onSelected: _ignore),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(NavigationBar)).height, 58);
    final pad = tester.widget<Padding>(
      find.ancestor(
        of: find.byType(NavigationBar),
        matching: find.byType(Padding),
      ),
    );
    expect((pad.padding as EdgeInsets).bottom, 58);
  });
}

void _ignore(int _) {}
