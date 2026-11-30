import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../data/guide_knowledge.dart';
import '../../data/pois.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';

final demoChatProvider = Provider<bool>((ref) => const bool.fromEnvironment('DEMO_CHAT'));

/// Hướng dẫn viên ảo dùng Gemini qua FastAPI.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _Msg {
  const _Msg.user(this.text)
      : fromUser = true,
        answer = null;
  const _Msg.bot(this.answer)
      : fromUser = false,
        text = null;
  const _Msg.live(this.text)
      : fromUser = false,
        answer = null;
  final bool fromUser;
  final String? text;
  final GuideAnswer? answer;
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  static const _messageLimit = 4000;
  final _history = <Map<String, String>>[];
  String? _sessionId;
  CancelToken? _request;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Msg>[];
  bool _typing = false;

  @override
  void dispose() {
    _request?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || text.length > _messageLimit || _typing) return;
    setState(() {
      _messages.add(_Msg.user(text));
      _typing = true;
    });
    _input.clear();
    _toBottom();
    if (ref.read(demoChatProvider)) {
      setState(() {
        _messages.add(_Msg.bot(answerFor(text)));
        _typing = false;
      });
      _toBottom();
      return;
    }

    final token = CancelToken();
    _request = token;
    try {
      final result = await ref.read(dioProvider).post<Map<String, dynamic>>(
        '/chat',
        data: {'message': text, 'history': _history, if (_sessionId != null) 'session_id': _sessionId},
        options: Options(receiveTimeout: const Duration(seconds: 115)),
        cancelToken: token,
      );
      if (!mounted) return;
      _sessionId = result.data?['session_id'] as String? ?? _sessionId;
      final answer = result.data?['answer'];
      if (answer is! String || answer.trim().isEmpty) {
        _showError(text, const LText('Gemini returned an empty answer.', 'Gemini trả lời rỗng.'));
        return;
      }
      if (answer.length <= 16000) {
        _history.add({'question': text, 'answer': answer});
        if (_history.length > 6) _history.removeAt(0);
      }
      setState(() {
        _messages.add(_Msg.live(answer));
        _typing = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final message = switch (error.response?.statusCode) {
        401 => const LText('Sign in again to continue chatting.', 'Hãy đăng nhập lại để tiếp tục chat.'),
        429 => const LText('Too many messages. Try again in a moment.', 'Bạn gửi quá nhiều tin nhắn. Hãy chờ một chút rồi thử lại.'),
        504 => const LText('Gemini took too long. Please try again.', 'Gemini phản hồi quá lâu. Hãy thử lại.'),
        _ => const LText('Chat is temporarily unavailable. Please try again.', 'Chat tạm thời gián đoạn. Hãy thử lại.'),
      };
      _showError(text, message);
    } finally {
      _request = null;
    }
    _toBottom();
  }

  Future<void> _openHistory() async {
    try {
      final r = await ref.read(dioProvider).get<List<dynamic>>('/chat/sessions');
      final sessions = (r.data ?? []).cast<Map<String, dynamic>>();
      if (!mounted) return;
      final picked = await showModalBottomSheet<String>(
        context: context,
        builder: (c) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(c.t(const LText('Past conversations', 'Hội thoại trước đây')), style: Theme.of(c).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final s in sessions)
              ListTile(
                title: Text(s['summary'] as String? ?? 'Chat', maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${s['created_at']}'.substring(0, 16)),
                onTap: () => Navigator.pop(c, s['id'] as String),
              ),
          ],
        ),
      );
      if (picked == null) return;
      final msgsR = await ref.read(dioProvider).get<List<dynamic>>('/chat/sessions/$picked/messages');
      if (!mounted) return;
      setState(() {
        _sessionId = picked;
        _messages.clear();
        _history.clear();
        for (final m in (msgsR.data ?? []).cast<Map<String, dynamic>>()) {
          final isUser = m['role'] == 'user';
          _messages.add(isUser ? _Msg.user(m['content'] as String) : _Msg.live(m['content'] as String));
        }
      });
    } catch (_) {}
  }

  void _showError(String question, LText error) {
    setState(() {
      _messages.removeLast();
      _typing = false;
    });
    if (_input.text.isEmpty) _input.text = question;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(error))));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!ref.watch(demoChatProvider))
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: context.t(const LText('Chat history', 'Lịch sử chat')),
              onPressed: _openHistory,
            ),
        ],
        leading: IconButton(onPressed: () => context.canPop() ? context.pop() : context.go('/home'), icon: const Icon(Icons.arrow_back_rounded)),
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
                    if (m.fromUser) return _UserBubble(text: m.text!);
                    return _BotBubble(answer: m.answer, text: m.text);
                  },
                ),
        ),
        const Divider(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              Expanded(child: TextField(controller: _input, maxLength: _messageLimit, decoration: InputDecoration(hintText: l10n.askGuideHint, isDense: true, counterText: ''), textInputAction: TextInputAction.send, onSubmitted: _send)),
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
  const _BotBubble({this.answer, this.text});
  final GuideAnswer? answer;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final answer = this.answer;
    final pois = [if (answer != null) for (final id in answer.poiIds) ?poiOrNull(id)];
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.88),
        decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14), bottomLeft: Radius.circular(3), bottomRight: Radius.circular(14))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (text != null)
            SelectionArea(
              child: MarkdownBody(
                data: text!,
                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                  p: const TextStyle(height: 1.5, fontSize: 15),
                  h1: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  h2: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  h3: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  listIndent: 18,
                ),
                imageBuilder: (_, _, alt) => Text(alt ?? ''),
                onTapLink: (_, href, _) async {
                  final uri = href == null ? null : Uri.tryParse(href);
                  if (uri == null || !uri.hasAuthority || !{'https', 'http'}.contains(uri.scheme)) return;
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            )
          else
            Text(context.t(answer!.text), style: const TextStyle(height: 1.5, fontSize: 15)),
          if (answer != null) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.menu_book_outlined, size: 14, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(child: Text('${context.t(const LText('Source', 'Nguồn'))}: ${answer.source}', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
            ]),
          ],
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
