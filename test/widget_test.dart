import 'package:flutter_test/flutter_test.dart';
import 'package:gemini_voice_assistant/main.dart';
import 'package:gemini_voice_assistant/models/recipe.dart';

void main() {
  test('Golden ratio ingredient scaler scales accurately', () {
    const ing = RecipeIngredient(
      name: 'Nước mắm cốt',
      amount: 30,
      unit: 'ml',
      role: 'Mặn & Umami',
    );
    expect(ing.formatAmount(1.0), '30 ml');
    expect(ing.formatAmount(2.0), '60 ml');
    expect(ing.formatAmount(0.5), '15 ml');
  });

  testWidgets('App launches to Studio screen with Golden Ratio title',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ViVangApp());
    await tester.pump();
    expect(find.text('Vị Vàng AI'), findsOneWidget);
    expect(find.text('Tạo công thức chuẩn Tỷ lệ vàng'), findsOneWidget);
    expect(find.text('Món ăn'), findsOneWidget);
    expect(find.text('Thức uống'), findsOneWidget);
  });
}
