import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gemini_voice_assistant/data/culinary_catalog.dart';
import 'package:gemini_voice_assistant/main.dart';
import 'package:gemini_voice_assistant/models/recipe.dart';

void main() {
  test('Golden ratio ingredient scaler scales metric & household units', () {
    const ing = RecipeIngredient(
      name: 'Nước mắm cốt',
      amount: 30,
      unit: 'ml',
      role: 'Mặn & Umami',
      householdMeasure: '2 muỗng canh',
    );
    expect(ing.formatAmount(1.0), '30 ml');
    expect(ing.formatHouseholdAmount(1.0), '2 muỗng canh');
    expect(ing.formatAmount(2.0), '60 ml');
    expect(ing.formatHouseholdAmount(2.0), '≈ 4 muỗng canh');

    const spice = RecipeIngredient(
      name: 'Bột ngọt (mì chính)',
      amount: 2,
      unit: 'g',
      role: 'Umami',
    );
    expect(spice.formatHouseholdAmount(1.0), contains('muỗng cà phê'));

    const liter = RecipeIngredient(
      name: 'Nước lọc',
      amount: 1200,
      unit: 'ml',
    );
    expect(liter.formatAmount(1.0), '1.2 lít');
  });

  test('Every cuisine, drink, and infusion tab has signature suggestions', () {
    for (final c in kFoodCuisines) {
      expect(kSignatureSuggestions[c], isNotEmpty, reason: 'Missing food: $c');
    }
    for (final d in kDrinkStyles) {
      expect(kSignatureSuggestions[d], isNotEmpty, reason: 'Missing drink: $d');
    }
    for (final inf in kInfusionStyles) {
      expect(kSignatureSuggestions[inf], isNotEmpty,
          reason: 'Missing infusion: $inf');
    }
    expect(kStarterRecipes.any((r) => r.isInfusion), isTrue);
    expect(kStarterRecipes.any((r) => r.cuisine == 'Trung Hoa'), isTrue);
  });

  testWidgets('Studio screen switches tabs, shows signature dishes, and resets taste',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ViVangApp());
    await tester.pump();

    expect(find.text('Vị Vàng AI'), findsOneWidget);
    expect(find.text('Chụp ảnh'), findsOneWidget);
    expect(find.text('Tải ảnh từ máy'), findsOneWidget);
    expect(find.text('Ngâm rượu'), findsOneWidget);

    // Tap Trung Hoa chip and verify signature Chinese dish appears
    final trungHoa = find.text('Trung Hoa');
    await tester.ensureVisible(trungHoa);
    await tester.pump();
    await tester.tap(trungHoa);
    await tester.pump();
    expect(
      find.textContaining('Đặc trưng chuẩn tỷ lệ vàng: Trung Hoa'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Gà Kung Pao Tứ Xuyên'),
      findsWidgets,
    );

    // Scroll back to top of ListView before tapping hero mode tabs
    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pump();
    await tester.tap(find.text('Thức uống'));
    await tester.pump();
    expect(
      find.textContaining('Đặc trưng chuẩn tỷ lệ vàng: Cocktail cổ điển'),
      findsOneWidget,
    );

    // Switch to Ngâm rượu tab
    await tester.tap(find.text('Ngâm rượu'));
    await tester.pump();
    expect(
      find.textContaining('Rượu mơ vàng Tây Bắc'),
      findsWidgets,
    );

    // Scroll down to open 6-axis tuning panel and verify reset button exists
    final tuningHeader = find.text('Tinh chỉnh 6 trục Tỷ lệ vàng vị giác');
    await tester.ensureVisible(tuningHeader);
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pump();
    await tester.ensureVisible(tuningHeader);
    await tester.pump();
    await tester.tap(tuningHeader);
    await tester.pump();
    final resetBtn = find.text('Trở về tỷ lệ mặc định');
    await tester.ensureVisible(resetBtn);
    await tester.pump();
    expect(resetBtn, findsOneWidget);
  });
}
