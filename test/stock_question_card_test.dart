import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/fixtures.dart';
import 'package:ikatara/features/chat/presentation/widgets/cards/order_cards.dart';

import 'helpers.dart';

void main() {
  testWidgets('menampilkan pesanan + 3 tombol jawaban 48dp', (tester) async {
    await tester.pumpWidget(wrap(StockQuestionCard(data: DemoFixtures.stockQuestion, onAnswer: (_) {})));
    expect(find.text('Pesanan 2 Selendang Tenun Sumba dari Shopee'), findsOneWidget);
    expect(find.textContaining('Stok tercatat 3'), findsOneWidget);
    for (final label in ['Ada', 'Habis', 'Ada sebagian']) {
      final button = find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is IkButton));
      expect(button, findsOneWidget, reason: label);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48), reason: label);
    }
  });

  for (final answer in StockAnswer.values) {
    testWidgets('tombol "${StockQuestionCard.labelFor(answer)}" mengirim $answer', (tester) async {
      StockAnswer? got;
      await tester.pumpWidget(wrap(StockQuestionCard(data: DemoFixtures.stockQuestion, onAnswer: (a) => got = a)));
      await tester.tap(find.text(StockQuestionCard.labelFor(answer)));
      await tester.pump(const Duration(milliseconds: 200)); // timer tekan FTappable
      expect(got, answer);
    });
  }

  testWidgets('setelah dijawab tombol hilang dan jawaban tampil', (tester) async {
    await tester.pumpWidget(wrap(StockQuestionCard(
      data: DemoFixtures.stockQuestion.answered(StockAnswer.available),
      onAnswer: (_) {},
    )));
    expect(find.text('Kamu menjawab: Ada'), findsOneWidget);
    expect(find.text('Habis'), findsNothing);
  });
}
