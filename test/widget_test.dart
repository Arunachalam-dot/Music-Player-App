import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player_with_ads/main.dart';

void main() {
  testWidgets('MusicApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const MusicApp());
    expect(find.text('Aura Music'), findsOneWidget);
  });
}
