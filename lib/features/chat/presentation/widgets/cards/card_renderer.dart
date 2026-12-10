import 'package:flutter/material.dart';

import '../../../../../core/widgets/approval_card.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import 'insight_cards.dart';
import 'order_cards.dart';
import 'rule_cards.dart';
import 'sales_summary_card.dart';
import 'top_products_card.dart';

/// Aksi dari kartu ke controller chat.
class CardActions {
  const CardActions({
    this.onStockAnswer,
    this.onApprovalDecision,
    this.onTrendDraft,
    this.onAlertAction,
    this.onAlertMute,
    this.onSavePlan,
    this.onPreorder,
    this.onUndo,
    this.onEditRule,
    this.onEditDraft,
    this.onEditApproval,
  });

  final void Function(String orderId, StockAnswer answer)? onStockAnswer;
  final void Function(String approvalId, bool approved)? onApprovalDecision;
  final ValueChanged<TrendItem>? onTrendDraft;
  final ValueChanged<ProactiveAlertItem>? onAlertAction;
  final ValueChanged<ProactiveAlertItem>? onAlertMute;
  final VoidCallback? onSavePlan;
  final VoidCallback? onPreorder;
  final VoidCallback? onUndo;
  final VoidCallback? onEditRule;
  final VoidCallback? onEditDraft;
  final VoidCallback? onEditApproval;
}

/// Satu `cardType` = satu widget. Kartu tak dikenal → teks biasa, tidak crash
/// (AGENTS.md §11.1 butir 5).
class AgentCardView extends StatelessWidget {
  const AgentCardView({super.key, required this.card, this.actions = const CardActions()});

  final AgentCard card;
  final CardActions actions;

  @override
  Widget build(BuildContext context) {
    final a = actions;
    return switch (card) {
      SalesSummaryCardData d => SalesSummaryCard(data: d),
      TopProductsCardData d => TopProductsCard(data: d),
      OrderAlertCardData d => OrderAlertCard(data: d),
      StockQuestionCardData d => StockQuestionCard(
          data: d,
          onAnswer: (ans) => a.onStockAnswer?.call(d.orderId, ans),
        ),
      ApprovalCardData d => ApprovalCard(
          riskLevel: d.riskLevel,
          title: d.title,
          impact: d.impact,
          steps: d.steps,
          affectedMarketplaces: d.affectedMarketplaces,
          onApprove: () => a.onApprovalDecision?.call(d.id, true),
          onReject: () => a.onApprovalDecision?.call(d.id, false),
          onEdit: a.onEditApproval ?? () {},
          decision: switch (d.state) {
            ApprovalState.pending => null,
            ApprovalState.approved => const ApprovalDecisionView.approved(),
            ApprovalState.rejected => const ApprovalDecisionView.rejected(),
          },
        ),
      TrendsCardData d => TrendsCard(data: d, onCreateDraft: a.onTrendDraft),
      ForecastCardData d => ForecastCard(data: d, onSavePlan: a.onSavePlan, onPreorder: a.onPreorder),
      ProactiveAlertsCardData d => ProactiveAlertsCard(data: d, onAction: a.onAlertAction, onMute: a.onAlertMute),
      AutoActionCardData d => AutoActionCard(data: d, onUndo: a.onUndo),
      RuleBlockedCardData d => RuleBlockedCard(data: d, onEditRule: a.onEditRule),
      ListingDraftCardData d => ListingDraftCard(data: d, onEdit: a.onEditDraft),
      UnknownCardData d => CardFrame(data: d, child: Text(d.fallbackText, style: const TextStyle(fontSize: 14))),
    };
  }
}
