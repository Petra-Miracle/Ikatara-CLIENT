import 'package:flutter/material.dart';

import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/approval_card.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import 'data_cards.dart';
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
    this.onChoice,
    this.onProcessOrder,
  });

  final void Function(StockQuestionCardData card, StockAnswer answer)? onStockAnswer;
  final void Function(ApprovalCardData card, bool approved)? onApprovalDecision;

  /// Kartu `choice`: kirim perintah sebagai pesan baru.
  final ValueChanged<String>? onChoice;
  final ValueChanged<TrendItem>? onTrendDraft;
  final ValueChanged<ProactiveAlertItem>? onAlertAction;
  final ValueChanged<ProactiveAlertItem>? onAlertMute;
  final ValueChanged<ForecastCardData>? onSavePlan;
  final ValueChanged<ForecastCardData>? onPreorder;
  final ValueChanged<AutoActionCardData>? onUndo;

  /// "Proses" pada pesanan baru di kartu `order_list`.
  final ValueChanged<StockQuestionCardData>? onProcessOrder;
  final VoidCallback? onEditRule;
  final ValueChanged<ListingDraftCardData>? onEditDraft;
  final ValueChanged<ApprovalCardData>? onEditApproval;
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
          onAnswer: (ans) => a.onStockAnswer?.call(d, ans),
        ),
      ApprovalCardData d => ApprovalCard(
          riskLevel: d.riskLevel,
          title: d.title,
          impact: d.impact,
          steps: d.steps,
          affectedMarketplaces: d.affectedMarketplaces,
          expiryLabel: d.state == ApprovalState.pending && d.expiresAt != null ? formatExpiry(d.expiresAt!) : null,
          busy: d.busy,
          onApprove: () => a.onApprovalDecision?.call(d, true),
          onReject: () => a.onApprovalDecision?.call(d, false),
          onEdit: a.onEditApproval == null || d.editable.isEmpty ? null : () => a.onEditApproval!(d),
          decision: switch (d.state) {
            ApprovalState.pending => null,
            ApprovalState.approved => const ApprovalDecisionView.approved(),
            ApprovalState.rejected => const ApprovalDecisionView.rejected(),
            ApprovalState.expired => const ApprovalDecisionView.expired(),
          },
        ),
      TrendsCardData d => TrendsCard(data: d, onCreateDraft: a.onTrendDraft),
      ForecastCardData d => ForecastCard(data: d, onSavePlan: a.onSavePlan, onPreorder: a.onPreorder),
      ProactiveAlertsCardData d => ProactiveAlertsCard(data: d, onAction: a.onAlertAction, onMute: a.onAlertMute),
      AutoActionCardData d => AutoActionCard(data: d, onUndo: a.onUndo == null ? null : () => a.onUndo!(d)),
      RuleBlockedCardData d => RuleBlockedCard(data: d, onEditRule: a.onEditRule),
      ListingDraftCardData d => ListingDraftCard(data: d, onEdit: a.onEditDraft),
      OrderListCardData d => OrderListCard(data: d, onProcess: a.onProcessOrder),
      StockListCardData d => StockListCard(data: d),
      StoreListCardData d => StoreListCard(data: d),
      ChoiceCardData d => ChoiceCard(data: d, onChoose: a.onChoice),
      ManualActionCardData d => ManualActionCard(data: d),
      ActionResultCardData d => ActionResultCard(data: d),
      UnknownCardData d => CardFrame(data: d, child: Text(d.fallbackText, style: const TextStyle(fontSize: 14))),
    };
  }
}
