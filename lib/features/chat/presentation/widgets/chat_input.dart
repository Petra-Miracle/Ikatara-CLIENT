import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../../app/theme.dart';
import '../../application/chat_controller.dart';
import '../../application/slash_suggestions.dart';
import '../../data/speech_input.dart';
import '../../../stores/data/account_repository.dart';
import '../../../../core/widgets/ik_layout.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Input pill mengambang: "+" · teks · mikrofon/kirim, plus autocomplete
/// `/ikatara@...`. Pengingat "bisa keliru" ada di layar Bantuan.
class ChatInput extends ConsumerStatefulWidget {
  const ChatInput({super.key, required this.onSend, required this.onPlus, this.enabled = true});

  final ValueChanged<String> onSend;

  /// Tombol "+": menerima posisi kolom ketik di layar supaya menu bisa
  /// muncul tepat di atasnya.
  final ValueChanged<Rect> onPlus;

  /// false saat agen masih menjawab: penjual tetap bisa mengetik,
  /// tetapi pesan baru dikirim setelah jawaban selesai.
  final bool enabled;

  @override
  ConsumerState<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends ConsumerState<ChatInput> {
  // Isi awal dari provider supaya teks yang diketik tidak hilang.
  late final TextEditingController _text = TextEditingController(text: ref.read(chatDraftProvider));

  late final SpeechInput _speech = ref.read(speechInputProvider);
  final _pillKey = GlobalKey();

  void _openPlus() {
    final box = _pillKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    widget.onPlus(box.localToGlobal(Offset.zero) & box.size);
  }
  bool _listening = false;

  /// Bertambah tiap sesi: hasil yang telat dari sesi lama diabaikan.
  int _session = 0;

  Future<void> _listen() async {
    final session = ++_session;
    final before = _text.text.trim();
    setState(() => _listening = true);
    await _speech.start(
      onText: (words) {
        if (mounted && session == _session) _set(before.isEmpty ? words : '$before $words');
      },
      onDone: (error) {
        if (!mounted || session != _session) return;
        final stopped = !_listening; // penjual sudah menekan berhenti: tidak perlu pesan gagal
        setState(() => _listening = false);
        if (error != null && !stopped) showIkToast(context, error, error: true);
      },
    );
  }

  /// Selesai bicara: teksnya tetap di kolom untuk dicek dulu sebelum dikirim.
  void _stopListening() {
    if (!_listening) return;
    setState(() => _listening = false);
    _speech.stop().ignore();
  }

  @override
  void dispose() {
    if (_listening) _speech.stop().ignore();
    _text.dispose();
    super.dispose();
  }

  void _set(String value) {
    _text.value = TextEditingValue(text: value, selection: TextSelection.collapsed(offset: value.length));
    ref.read(chatDraftProvider.notifier).set(value);
  }

  void _submit() {
    final value = _text.text.trim();
    if (value.isEmpty || !widget.enabled) return;
    _stopListening();
    _session++;
    widget.onSend(value);
    _set('');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final draft = ref.watch(chatDraftProvider);
    // Sinkron bila draf diisi dari luar (mis. kartu saran).
    if (draft != _text.text) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && draft != _text.text) _set(draft);
      });
    }
    final catalog = ref.watch(storesProvider).value?.catalog ?? SlashCatalog.empty;
    final suggestions = slashSuggestions(draft, catalog: catalog);
    final hasText = draft.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Align(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: ikContentMaxWidth),
          padding: const EdgeInsets.fromLTRB(AppSpacing.s, AppSpacing.xxs, AppSpacing.s, AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (suggestions.isNotEmpty)
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final s in suggestions)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(label: Text(s), onPressed: () => _set(s)),
                        ),
                    ],
                  ),
                ),
              Container(
                key: _pillKey,
                decoration: BoxDecoration(
                  color: c.surface,
                  // Radius 28 = kapsul saat satu baris, tetap rapi saat teks
                  // memanjang sampai 4 baris.
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: c.border),
                  boxShadow: c.raisedShadow,
                ),
                padding: const EdgeInsets.all(6),
                // Input pill chat sengaja tetap TextField + IconButton Material: bentuk pill
                // mengambang khusus (AGENTS.md §11.1) dan tooltip ikon tidak ada padanannya di FTextField.
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _CircleButton(
                      tooltip: 'Lainnya',
                      icon: FLucideIcons.plus,
                      background: c.surfaceMuted,
                      foreground: c.textPrimary,
                      onPressed: _openPlus,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        onChanged: (v) {
                          // Mengetik saat bicara: ketikan menang, hasil suara berikutnya diabaikan.
                          if (_listening) {
                            _stopListening();
                            _session++;
                          }
                          ref.read(chatDraftProvider.notifier).set(v);
                        },
                        onSubmitted: (_) => _submit(),
                        textInputAction: TextInputAction.send,
                        minLines: 1,
                        maxLines: 4,
                        style: TextStyle(fontSize: 17, color: c.textPrimary),
                        decoration: InputDecoration(
                          hintText: _listening ? 'Mendengarkan...' : 'Tanya Ikatara...',
                          hintStyle: TextStyle(fontSize: 17, color: c.textSecondary),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    // Satu tombol utama bulat di kanan: bicara → berhenti → kirim.
                    if (_listening)
                      _CircleButton(
                        tooltip: 'Berhenti bicara',
                        icon: FLucideIcons.square,
                        background: c.riskHigh,
                        foreground: c.surface,
                        onPressed: _stopListening,
                      )
                    else if (hasText)
                      _CircleButton(
                        tooltip: widget.enabled ? 'Kirim' : 'Tunggu jawaban selesai',
                        icon: FLucideIcons.arrowUp,
                        background: widget.enabled ? c.primary : c.surfaceMuted,
                        foreground: widget.enabled ? c.onPrimary : c.textSecondary,
                        onPressed: widget.enabled ? _submit : null,
                      )
                    else
                      _CircleButton(
                        tooltip: 'Bicara',
                        icon: FLucideIcons.mic,
                        background: c.textPrimary,
                        foreground: c.surface,
                        onPressed: _listen,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Tombol bulat 48dp di dalam pill input.
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(48),
          shape: const CircleBorder(),
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background,
          disabledForegroundColor: foreground,
        ),
      );
}
