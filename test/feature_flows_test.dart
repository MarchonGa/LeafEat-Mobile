import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/features/explore/presentation/pages/explore_page.dart';
import 'package:leafeat_mobile/features/restaurant/presentation/pages/dish_form_page.dart';
import 'package:leafeat_mobile/features/review/presentation/pages/review_form_page.dart';

void main() {
  testWidgets('shows nutrition search targets and dietary filters', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ExplorePage()));

    expect(find.text('Qual meta você quer atingir?'), findsOneWidget);
    expect(find.text('Calorias'), findsOneWidget);
    expect(find.text('Proteínas'), findsOneWidget);
    expect(find.text('Carboidratos'), findsOneWidget);
    expect(find.text('Lipídios'), findsOneWidget);
    expect(find.text('Filtros'), findsOneWidget);
    expect(find.text('Buscar melhores pratos'), findsOneWidget);

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Vegano'), findsOneWidget);
    expect(find.text('Sem lactose'), findsOneWidget);
    final photo = find.widgetWithText(CheckboxListTile, 'Somente pratos com foto');
    await tester.scrollUntilVisible(
      photo,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(photo, findsOneWidget);
    expect(tester.widget<CheckboxListTile>(photo).value, isFalse);
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(photo).value, isTrue);
  });

  testWidgets('switches to restaurant search and opens general filters', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ExplorePage()));

    await tester.tap(find.text('Restaurantes'));
    await tester.pumpAndSettle();

    expect(find.text('Encontre um restaurante'), findsOneWidget);
    expect(find.text('Nome do restaurante'), findsOneWidget);
    expect(find.text('Buscar restaurantes'), findsOneWidget);

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil do cardápio'), findsOneWidget);
    expect(find.text('100% vegano'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pizzaria'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Pizzaria'), findsOneWidget);
  });

  testWidgets('allows optional nutrition and shows automatic calories', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DishFormPage()));
    expect(find.text('Novo prato'), findsOneWidget);
    expect(find.text('Nome do prato'), findsOneWidget);
    expect(find.text('Cadastrar prato').hitTestable(), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Informações por porção'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Informações por porção'), findsOneWidget);
    expect(find.text('Cadastrar prato').hitTestable(), findsOneWidget);

    final addNutrition = find.text('Adicionar informações nutricionais');

    await tester.scrollUntilVisible(
      addNutrition,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(addNutrition, findsOneWidget);
    expect(find.text('Prato ainda não metrificado'), findsOneWidget);

    await tester.tap(addNutrition);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Calorias calculadas automaticamente'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Calorias calculadas automaticamente'), findsOneWidget);
    expect(find.text('0 kcal'), findsOneWidget);
  });

  testWidgets('shows dish and environment review fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReviewFormPage()));
    expect(find.text('Nota do prato: 5 ★'), findsOneWidget);
    expect(find.text('Nota do ambiente: 5 ★'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Enviar avaliação'), findsOneWidget);
  });
}
