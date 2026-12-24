import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../app/theme.dart';
import '../../../../core/widgets/ik_ui.dart';
import '../../../../core/widgets/marketplace_chip.dart';
import '../../data/account_repository.dart';

/// Kepala kartu toko: ikon toko dalam kotak + nama + chip marketplace
/// (titik warna + nama, tanpa logo resmi). Dipakai di Toko terhubung dan
/// Hubungkan toko.
class StoreNameRow extends StatelessWidget {
  const StoreNameRow({super.key, required this.store});

  final ConnectedStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Row(
      children: [
        const IkIconTile(icon: FLucideIcons.store, size: 36),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: Text(store.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary)),
        ),
        const SizedBox(width: AppSpacing.xs),
        MarketplaceChip(marketplace: store.marketplace),
      ],
    );
  }
}
