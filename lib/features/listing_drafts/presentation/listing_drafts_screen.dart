import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../core/widgets/state_views.dart';
import '../data/listing_drafts_repository.dart';
import 'listing_draft_screen.dart';

/// Draf produk yang tersimpan dan belum dipasang (Alur 3), supaya bisa
/// dilanjutkan tanpa mencari kartunya di chat.
class ListingDraftsScreen extends ConsumerWidget {
  const ListingDraftsScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, ListingDraft draft) async {
    final proposed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ListingDraftScreen(draftId: draft.id)),
    );
    if (!context.mounted) return;
    ref.invalidate(listingDraftsProvider);
    // Kartu persetujuannya ada di chat.
    if (proposed == true) context.go(AppRoutes.chat);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drafts = ref.watch(listingDraftsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Draf produk')),
      body: switch (drafts) {
        AsyncData(:final value) => RefreshIndicator(
            onRefresh: () => ref.refresh(listingDraftsProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (value.isEmpty)
                  const EmptyState(
                    icon: FLucideIcons.package,
                    title: 'Belum ada draf',
                    subtitle: 'Buat dari kartu tren di chat',
                  )
                else
                  IkGroup(
                    children: [
                      for (final d in value)
                        IkRow(
                          title: d.title,
                          subtitle: Text([d.category, if (d.price != null) formatRupiah(d.price!)].join(' · ')),
                          trailing: Icon(FLucideIcons.chevronRight, size: 18, color: context.ikatera.textSecondary),
                          onTap: () => _open(context, ref, d),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        AsyncError(:final error) => ErrorState(
            title: 'Gagal memuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: () => ref.invalidate(listingDraftsProvider),
          ),
        _ => const Center(child: IkProgress()),
      },
    );
  }
}
