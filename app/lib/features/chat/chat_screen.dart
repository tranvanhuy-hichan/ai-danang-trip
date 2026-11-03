import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/guide_knowledge.dart';
import '../../data/pois.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';

/// Hướng dẫn viên ảo (F06): trả lời CHỈ dựa trên kho tri thức, luôn kèm nguồn; gợi ý địa điểm liên quan.
/// Hiện là bản mô phỏng RAG chạy offline; khi có backend sẽ gọi `POST /chat` (SSE).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _Msg {
  const _Msg.user(this.text)
      : fromUser = true,
        answer = null;
  const _Msg.bot(this.answer)
      : fromUser = false,
        text = null;
  final bool fromUser;
  final String? text;
  final GuideAnswer? answer;
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Msg>[];
  bool _typing = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_Msg.user(text));
      _typing = true;
    });
    _input.clear();
    _toBottom();
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    setState(() {
      _messages.add(_Msg.bot(answerFor(text)));
      _typing = false;
    });
    _toBottom();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_rounded)),
        title: Row(children: [
          const CircleAvatar(radius: 17, backgroundColor: AppColors.accentSoft, child: Icon(Icons.support_agent_rounded, color: AppColors.accent, size: 20)),
          const SizedBox(width: 10),
          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.localGuide, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
            Text(context.t(const LText('Answers from our local knowledge base', 'Trả lời từ kho tri thức địa phương')), style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w400)),
          ])),
        ]),
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider()),
      ),
      body: Column(children: [
        Expanded(
          child: _messages.isEmpty
              ? ListView(padding: const EdgeInsets.all(24), children: [
                  const SizedBox(height: 20),
                  const Center(child: CircleAvatar(radius: 34, backgroundColor: AppColors.accentSoft, child: Icon(Icons.support_agent_rounded, color: AppColors.accent, size: 36))),
                  const SizedBox(height: 16),
                  Text(l10n.askGuideHint, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(context.t(const LText('Culture, etiquette, food, weather plans and more.', 'Văn hoá, phép lịch sự, ẩm thực, kế hoạch ngày mưa và hơn thế nữa.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 24),
                  for (final s in guideSuggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 16)),
                        onPressed: () => _send(context.t(s)),
                        child: Row(children: [Expanded(child: Text(context.t(s), maxLines: 2, overflow: TextOverflow.ellipsis)), const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.accent)]),
                      ),
                    ),
                ])
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(20),
                  itemCount: _messages.length + (_typing ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == _messages.length) return const _TypingBubble();
                    final m = _messages[i];
                    return m.fromUser ? _UserBubble(text: m.text!) : _BotBubble(answer: m.answer!);
                  },
                ),
        ),
        const Divider(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              Expanded(child: TextField(controller: _input, decoration: InputDecoration(hintText: l10n.askGuideHint, isDense: true), textInputAction: TextInputAction.send, onSubmitted: _send)),
              const SizedBox(width: 10),
              Tooltip(
                message: l10n.send,
                child: Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                  child: InkWell(borderRadius: BorderRadius.circular(AppRadius.medium), onTap: () => _send(_input.text), child: const SizedBox(width: 46, height: 46, child: Icon(Icons.arrow_upward_rounded, color: Colors.white))),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          decoration: const BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(3))),
          child: Text(text, style: const TextStyle(color: Colors.white, height: 1.4)),
        ),
      );
}

class _BotBubble extends StatelessWidget {
  const _BotBubble({required this.answer});
  final GuideAnswer answer;

  @override
  Widget build(BuildContext context) {
    final pois = [for (final id in answer.poiIds) ?poiOrNull(id)];
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.88),
        decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14), bottomLeft: Radius.circular(3), bottomRight: Radius.circular(14))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t(answer.text), style: const TextStyle(height: 1.5, fontSize: 15)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.menu_book_outlined, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Expanded(child: Text('${context.t(const LText('Source', 'Nguồn'))}: ${answer.source}', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
          ]),
          if (pois.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: pois.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => openPoi(context, pois[i], 'chat-${pois[i].id}-${answer.hashCode}'),
                  child: Container(
                    width: 190,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Row(children: [
                      SizedBox(width: 56, height: 56, child: Photo(pois[i].image)),
                      const SizedBox(width: 10),
                      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(pois[i].nameFor(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.2)), const SizedBox(height: 2), Text(context.t(const LText('View place', 'Xem địa điểm')), style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600))])),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(color: AppColors.muted.withValues(alpha: 0.35 + 0.65 * (((_c.value * 3 - i) % 3) < 1 ? 1 - ((_c.value * 3 - i) % 3) : 0)), shape: BoxShape.circle),
                ),
            ]),
          ),
        ),
      );
}
