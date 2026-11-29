import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_data_nama/model/http_helper.dart';
import 'package:store_data_nama/model/pizza.dart';
import 'package:store_data_nama/pages/pizza_detail.dart';

void main() {
  test('HttpHelper mengembalikan instance singleton yang sama', () {
    final first = HttpHelper();
    final second = HttpHelper();
    expect(identical(first, second), isTrue);
  });

  test('Pizza.fromJson aman terhadap nilai null dan string tidak valid', () {
    final pizza = Pizza.fromJson({
      'id': '',
      'pizzaName': 'Margherita',
      'description': null,
      'price': 'bukan_angka',
      'category': '',
    });

    expect(pizza.id, isNull);
    expect(pizza.pizzaName, 'Margherita');
    expect(pizza.description, isNull);
    expect(pizza.price, isNull);
    expect(pizza.category, 'Umum');
  });

  testWidgets('PizzaDetailScreen membedakan mode POST dan PUT lewat isNew', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PizzaDetailScreen(
          key: const ValueKey('create'),
          pizza: Pizza(),
          isNew: true,
        ),
      ),
    );
    expect(find.text('Tambah Pizza (POST)'), findsOneWidget);
    expect(find.text('Simpan (POST)'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: PizzaDetailScreen(
          key: const ValueKey('edit'),
          pizza: Pizza(id: 1, pizzaName: 'Pepperoni', price: 9.5),
          isNew: false,
        ),
      ),
    );
    expect(find.text('Edit Pizza (PUT)'), findsOneWidget);
    expect(find.text('Perbarui (PUT)'), findsOneWidget);
    expect(find.text('Pepperoni'), findsOneWidget);
  });
}
