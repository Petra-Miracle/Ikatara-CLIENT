import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';

enum AgentStepState { done, active, pending, waitingApproval, failed }

/// Satu baris timeline dalam bahasa awam (bukan nama tool teknis).
class AgentStepView {
  const AgentStepView({required this.title, this.result, required this.state});

  final String title;
  final String? result;
  final AgentStepState state;
}

/// Timeline langkah agen (rencana: `GET /agent/tasks/:id/steps`).
class AgentStepTimeline extends StatelessWidget {
  const AgentStepTimeline({super.key, required this.steps});

  final List<AgentStepView> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(step: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.isLast});

  final AgentStepView step;
  final bool isLast;

  static String _stateLabel(AgentStepState s) => switch (s) {
        AgentStepState.done => 'selesai',
        AgentStepState.active => 'sedang berjalan',
        AgentStepState.pending => 'belum dimulai',
        AgentStepState.waitingApproval => 'menunggu persetujuan',
        AgentStepState.failed => 'gagal',
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.ikatera;
    final (Color? circleFill, IconData? icon, Color lineColor) = switch (step.state) {
      AgentStepState.done => (colors.riskLow, LucideIcons.check, colors.riskLow),
      AgentStepState.active => (colors.primary, LucideIcons.loaderCircle, colors.border),
      AgentStepState.pending => (null, null, colors.border),
      AgentStepState.waitingApproval => (colors.riskMedium, LucideIcons.hand, colors.border),
      AgentStepState.failed => (colors.riskHigh, LucideIcons.x, colors.border),
    };
    final titleColor = step.state == AgentStepState.pending ? colors.textSecondary : colors.textPrimary;
    final resultColor = step.state == AgentStepState.failed ? colors.riskHigh : colors.textSecondary;

    return Semantics(
      label: '${step.title}, ${_stateLabel(step.state)}${step.result != null ? '. ${step.result}' : ''}',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: circleFill,
                      shape: BoxShape.circle,
                      border: circleFill == null ? Border.all(color: colors.border, width: 2) : null,
                    ),
                    child: icon == null ? null : Icon(icon, size: 16, color: colors.surface),
                  ),
                  if (!isLast) ...[
                    const SizedBox(height: 4),
                    Expanded(child: Container(width: 2, color: lineColor)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: titleColor)),
                    if (step.result != null) ...[
                      const SizedBox(height: 4),
                      Text(step.result!, style: TextStyle(fontSize: 14, color: resultColor)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
