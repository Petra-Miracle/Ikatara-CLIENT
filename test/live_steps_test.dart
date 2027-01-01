import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/features/chat/application/live_steps.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

Map<String, dynamic> _event(int index, String tool, {String task = 't1', bool live = true}) =>
    {'taskId': task, 'conversationId': 'c1', 'live': live, 'index': index, 'toolName': tool, 'status': 'SUCCESS'};

void main() {
  test('hanya event live yang lengkap yang jadi langkah', () {
    expect(LiveAgentStep.fromEvent(_event(0, 'get_sales_summary', live: false)), isNull);
    expect(LiveAgentStep.fromEvent({'live': true, 'index': 0}), isNull);
    final step = LiveAgentStep.fromEvent(_event(1, 'get_orders'))!;
    expect((step.taskId, step.index, step.toolName, step.status), ('t1', 1, 'get_orders', 'SUCCESS'));
  });

  test('langkah diurutkan, tidak ganda, dan task lain diabaikan', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final live = container.read(liveAgentStepsProvider.notifier);
    live
      ..add(LiveAgentStep.fromEvent(_event(1, 'get_top_products'))!)
      ..add(LiveAgentStep.fromEvent(_event(0, 'get_sales_summary'))!)
      ..add(LiveAgentStep.fromEvent(_event(0, 'get_sales_summary'))!)
      ..add(LiveAgentStep.fromEvent(_event(2, 'get_orders', task: 't2'))!);
    expect(container.read(liveAgentStepsProvider).map((s) => s.toolName), ['get_sales_summary', 'get_top_products']);
    live.clear();
    expect(container.read(liveAgentStepsProvider), isEmpty);
  });

  testWidgets('animasi berpikir menampilkan langkah nyata dari backend', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: WorkingStatus(prompt: 'Omzet bulan ini?'))),
    ));
    expect(find.text('Menghitung omzet'), findsNothing);

    container.read(liveAgentStepsProvider.notifier).add(LiveAgentStep.fromEvent(_event(0, 'get_sales_summary'))!);
    await tester.pump();
    expect(find.text('Menghitung omzet'), findsOneWidget);

    container.read(liveAgentStepsProvider.notifier).add(LiveAgentStep.fromEvent(_event(1, 'tool_baru'))!);
    await tester.pump();
    expect(find.text('Langkah agen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
