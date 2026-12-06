import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/app/app.dart';

void main() {
  testWidgets('User navigates through the main LeafEat areas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LeafEatApp());

    expect(find.text('Bem-vindo ao LeafEat!'), findsOneWidget);

    await tester.tap(find.text('Explorar locais'));
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Buscar restaurantes'), findsOneWidget);
    expect(find.byTooltip('Minha localização'), findsOneWidget);

    await tester.tap(find.text('Explorar'));
    await tester.pumpAndSettle();

    expect(find.text('Qual meta você quer atingir?'), findsOneWidget);
    expect(find.text('Calorias'), findsOneWidget);
    expect(find.text('Proteínas'), findsOneWidget);

    await tester.tap(find.text('Avaliar'));
    await tester.pumpAndSettle();

    expect(find.text('Avalie sua experiência'), findsOneWidget);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Visitante'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
    expect(find.text('Locais favoritos'), findsOneWidget);
    expect(find.text('Ingestão de macros e calorias'), findsOneWidget);

    final favoritesTile = find.widgetWithText(ListTile, 'Locais favoritos');
    await tester.ensureVisible(favoritesTile);
    await tester.pumpAndSettle();
    await tester.tap(favoritesTile);
    await tester.pumpAndSettle();

    expect(
      find.text('Entre ou crie uma conta para acessar seus favoritos.'),
      findsOneWidget,
    );
  });
}
