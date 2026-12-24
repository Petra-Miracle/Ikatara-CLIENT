import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/marketplace.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/utils/json.dart';
import '../../../../../core/widgets/charts/charts.dart';
import '../../../../../core/widgets/data_badges.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import '../../../../../core/widgets/ik_ui.dart';

/// Kartu tren yang bisa digeser horizontal (AGENTS.md §4 Alur 3).
/// Sumber + tanggal cek WAJIB bisa dilihat (§9.2 butir 3): lewat ikon info.
class TrendsCard extends StatelessWidget {
  const TrendsCard({super.key, required this.data, this.onCreateDraft});

  final TrendsCardData data;
  final ValueChanged<TrendItem>? onCreateDraft;

  @override
  Widget build(BuildContext context) {
    // Lebar < layar supaya kartu berikutnya terlihat (petunjuk bisa digeser).
    // Tinggi mengikuti isi, jadi aman untuk teks yang diperbesar.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < data.items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            SizedBox(
              width: 260,
              child: _TrendTile(card: data, item: data.items[i], onCreateDraft: onCreateDraft),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrendTile extends StatefulWidget {
  const _TrendTile({required this.card, required this.item, this.onCreateDraft});

  final TrendsCardData card;
  final TrendItem item;
  final ValueChanged<TrendItem>? onCreateDraft;

  @override
  State<_TrendTile> createState() => _TrendTileState();
}

class _TrendTileState extends State<_TrendTile> {
  var _showSource = false;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final item = widget.item;
    final onCreateDraft = widget.onCreateDraft;
    return CardFrame(
      data: widget.card,
      title: item.title,
      icon: FLucideIcons.trendingUp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.marketplace != null) MarketplaceChip(marketplace: item.marketplace!) else Text('Semua marketplace', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          Row(
            children: [
              Expanded(
                child: Text(item.indicator, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.riskLow)),
              ),
              IconButton(
                tooltip: _showSource ? 'Sembunyikan sumber data' : 'Lihat sumber data',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(FLucideIcons.info, size: 20, color: c.textSecondary),
                onPressed: () => setState(() => _showSource = !_showSource),
              ),
            ],
          ),
          // Alasan tampil utuh (tidak dipotong "…"); tinggi kartu mengikuti isi.
          Text(item.reason, style: const TextStyle(fontSize: 14)),
          if (_showSource) ...[
            const SizedBox(height: 8),
            Text('Sumber: ${item.sourceLabel} · Dicek: ${formatShortDate(item.checkedAt)}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: IkButton(variant: IkButtonVariant.outline,
              onPressed: onCreateDraft == null ? null : () => onCreateDraft(item),
              child: const Text('Buatkan draf produk'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prediksi stok habis + rencana produksi (AGENTS.md §4 Alur 6).
/// Selalu berlabel "Perkiraan" dan menampilkan dasar hitungan.
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key, required this.data, this.onSavePlan, this.onPreorder});

  final ForecastCardData data;
  final ValueChanged<ForecastCardData>? onSavePlan;
  final ValueChanged<ForecastCardData>? onPreorder;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return CardFrame(
      data: data,
      title: data.productName,
      icon: FLucideIcons.packageOpen,
      trailingBadges: const [EstimateBadge()],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MetricStrip(
            metrics: [
              Metric('Stok', '${data.currentStock}'),
              Metric('Habis', data.stockoutLabel),
              Metric('Produksi', '${data.productionLeadDays} hari'),
            ],
          ),
          const SizedBox(height: 6),
          // Dasar hitungan wajib tampil (AGENTS.md §11.1 no. 10), cukup satu baris kecil.
          Text('Dasar: ${data.basisLabel}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          if (data.projection.length >= 2) ...[
            const SizedBox(height: 12),
            IkForecastChart(
              height: 170,
              history: const [],
              projection: [
                for (final p in data.projection) IkChartPoint(label: formatDayMonth(p.date), value: p.stock, date: p.date),
              ],
              basisLabel: data.basisLabel,
              startBy: data.startBy,
              stockoutDate: data.stockoutDate,
              late: data.isLate,
              unit: 'barang',
              showBasis: false,
            ),
          ],
          const SizedBox(height: 10),
          _StatusLine(data: data),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.s)),
            child: Text(data.suggestion, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Tombol utama lebih lebar supaya label tidak terlipat.
              Expanded(
                flex: 3,
                child: IkButton(
                  onPressed: onSavePlan == null ? null : () => onSavePlan!(data),
                  semanticsLabel: 'Simpan rencana produksi',
                  child: const Text('Simpan rencana'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: IkButton(
                  variant: IkButtonVariant.outline,
                  onPressed: onPreorder == null ? null : () => onPreorder!(data),
                  semanticsLabel: 'Tandai pre-order di marketplace',
                  child: const Text('Pre-order'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu baris status produksi: ikon + teks (status tidak hanya lewat warna).
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.data});

  final ForecastCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final late = data.isLate;
    final color = late ? c.riskHigh : c.textPrimary;
    final text = late
        ? 'Terlambat ${data.lateByDays} hari · siap ±${formatDayMonth(data.readyAt)}'
        : 'Mulai ${formatDayMonth(data.startBy)} · siap ±${formatDayMonth(data.readyAt)}';
    return Row(
      children: [
        Icon(late ? FLucideIcons.circleAlert : FLucideIcons.calendarClock, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color))),
      ],
    );
  }
}

/// Judul + keterangan ringkas sebuah peringatan, dibentuk dari payload backend.
/// Angka tidak dihitung di sini, hanya diformat. Payload tidak lengkap → judul asli.
({String headline, String? detail}) alertText(ProactiveAlertItem a) {
  final p = a.payload;
  final mp = Marketplace.tryFromApi(p['marketplace'])?.label;
  switch (a.kind) {
    case ProactiveAlertKind.salesAnomaly:
      final pct = readDouble(p, 'changePct');
      if (pct == null || mp == null) break;
      final name = readString(p, 'productName');
      final what = readString(p, 'productId') == null || name == null ? 'Omzet' : name;
      return (headline: what, detail: '$mp · ${pct < 0 ? 'turun' : 'naik'} ${formatPercent(pct.abs())}');
    case ProactiveAlertKind.lowStock:
      final name = readString(p, 'productName');
      final days = readInt(p, 'daysUntilStockout');
      if (name == null || days == null) break;
      final late = (readInt(p, 'lateByDays') ?? 0) > 0;
      return (headline: name, detail: 'Habis ±$days hari · ${late ? 'telat produksi' : 'produksi hari ini'}');
    case ProactiveAlertKind.shippingDeadline:
      final orders = asJsonList(p['orders']).length;
      if (orders == 0 || mp == null) break;
      final overdue = readInt(p, 'overdue') ?? 0;
      return (
        headline: 'Kirim $orders pesanan $mp',
        detail: overdue > 0 ? '$overdue lewat batas kirim' : 'Batas kirim < 24 jam',
      );
  }
  return (headline: a.title, detail: null);
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert, this.onAction, this.onMute});

  final ProactiveAlertItem alert;
  final ValueChanged<ProactiveAlertItem>? onAction;
  final ValueChanged<ProactiveAlertItem>? onMute;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final text = alertText(alert);
    final up = alert.kind == ProactiveAlertKind.salesAnomaly && (readDouble(alert.payload, 'changePct') ?? -1) > 0;
    return Semantics(
      button: true,
      hint: alert.actionLabel,
      child: InkWell(
        onTap: onAction == null ? null : () => onAction!(alert),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: c.tint(c.riskMedium), shape: BoxShape.circle),
                  child: Icon(
                    up ? FLucideIcons.trendingUp : ProactiveAlertsCard.iconFor(alert.kind),
                    size: 18,
                    color: c.riskMedium,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        text.headline,
                        maxLines: text.detail == null ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
                      ),
                      if (text.detail != null)
                        Text(
                          text.detail!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: c.textSecondary),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<bool>(
                  tooltip: 'Pilihan lain',
                  icon: Icon(FLucideIcons.ellipsisVertical, size: 18, color: c.textSecondary),
                  onSelected: (mute) {
                    final cb = mute ? onMute : onAction;
                    if (cb != null) cb(alert);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: false, child: Text(alert.actionLabel)),
                    const PopupMenuItem(value: true, child: Text('Bisukan 24 jam')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Peringatan proaktif yang dikirim agen tanpa ditanya (AGENTS.md §4 Alur 5).
/// Maks. [collapsedCount] baris; sisanya di balik "Lihat N lainnya".
class ProactiveAlertsCard extends StatefulWidget {
  const ProactiveAlertsCard({super.key, required this.data, this.onAction, this.onMute});

  final ProactiveAlertsCardData data;
  final ValueChanged<ProactiveAlertItem>? onAction;
  final ValueChanged<ProactiveAlertItem>? onMute;

  static const collapsedCount = 3;

  static IconData iconFor(ProactiveAlertKind k) => switch (k) {
        ProactiveAlertKind.shippingDeadline => FLucideIcons.clock,
        ProactiveAlertKind.lowStock => FLucideIcons.package,
        ProactiveAlertKind.salesAnomaly => FLucideIcons.trendingDown,
      };

  @override
  State<ProactiveAlertsCard> createState() => _ProactiveAlertsCardState();
}

class _ProactiveAlertsCardState extends State<ProactiveAlertsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final all = widget.data.alerts;
    final hidden = all.length - ProactiveAlertsCard.collapsedCount;
    final shown = _expanded || hidden <= 0 ? all : all.take(ProactiveAlertsCard.collapsedCount).toList();
    // Satu baris per peringatan: ketuk = aksi utama; menu ⋮ = aksi + bisukan.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadius.m),
            border: Border.all(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) Divider(height: 1, color: c.border),
                _AlertRow(alert: shown[i], onAction: widget.onAction, onMute: widget.onMute),
              ],
              if (hidden > 0) ...[
                Divider(height: 1, color: c.border),
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48, minWidth: double.infinity),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _expanded ? 'Sembunyikan' : 'Lihat $hidden lainnya',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primary),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _expanded ? FLucideIcons.chevronUp : FLucideIcons.chevronDown,
                            size: 18,
                            color: c.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.data.isSimulated) ...[const SizedBox(height: 8), const SimulationBadge()],
      ],
    );
  }
}
