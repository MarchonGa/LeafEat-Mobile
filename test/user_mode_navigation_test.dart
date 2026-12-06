import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/app/app.dart';

void main() {
  testWidgets('switches between guest, customer, and restaurant views', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const LeafEatApp());
    await tester.tap(find.text('Explorar locais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Você está navegando sem uma conta.'), findsOneWidget);

    final customerChip = find.widgetWithText(ChoiceChip, 'Cliente');
    expect(customerChip, findsOneWidget);
    await tester.ensureVisible(customerChip);
    await tester.pumpAndSettle();
    await tester.tap(customerChip);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Cliente LeafEat'), -300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Cliente LeafEat'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.text('Confirmar remoção de favoritos'), findsNothing);

    final restaurantChip = find.widgetWithText(ChoiceChip, 'Restaurante');
    await tester.scrollUntilVisible(restaurantChip, 300, scrollable: find.byType(Scrollable).first);
    expect(restaurantChip, findsOneWidget);
    await tester.ensureVisible(restaurantChip);
    await tester.pumpAndSettle();
    await tester.tap(restaurantChip);
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Cardápio'), findsOneWidget);
    expect(find.text('Avaliações'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });
}
