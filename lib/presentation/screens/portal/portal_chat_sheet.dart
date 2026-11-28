import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/app_theme.dart';
import '../../providers/branding_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/portal_provider.dart';
import 'portal_greeting.dart';

/// Opens the help assistant as a bottom sheet.
Future<void> showPortalChat(BuildContext context, {String page = 'home'}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _ChatSheet(page: page),
  );
}

class _Msg {
  final bool mine;
  final String text;
  final List<String> followUps;
  const _Msg(this.mine, this.text, [this.followUps = const []]);
}

class _ChatSheet extends StatefulWidget {
  final String page;
  const _ChatSheet({required this.page});

  @override
  State<_ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<_ChatSheet> {
  late final String _greeting;
  late final List<String> _suggestions;
  late final bool _isFil;
  late final AssistantFacts _facts;
  final _messages = <_Msg>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final info = context.read<BrandingProvider>().info;
    _isFil = context.read<LocaleProvider>().isFilipino;
    _facts = AssistantFacts(
      barangay: info.name,
      phone: info.phone,
      officeHours: info.officeHours,
      address: info.address,
      email: info.email,
    );
    _greeting = PortalGreeting.opening(info.name, widget.page, isFil: _isFil);
    _suggestions = PortalGreeting.suggestions(widget.page, isFil: _isFil);
    // Make sure the FAQs are ready before the first question.
    context.read<PortalProvider>().load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _messages.add(_Msg(true, text));
      _busy = true;
    });
    _scrollDown();

    final history = _messages
        .map((m) => {'role': m.mine ? 'user' : 'assistant', 'content': m.text})
        .toList();
    final start = history.length > 8 ? history.length - 8 : 0;
    final reply = await context
        .read<PortalProvider>()
        .askAssistant(history.sublist(start), facts: _facts, preferFil: _isFil);
    if (!mounted) return;
    setState(() {
      _messages.add(_Msg(false, reply.text, reply.followUps));
      _busy = false;
    });
    _scrollDown();
  }

  void _restart() {
    if (_busy) return;
    setState(_messages.clear);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final lastBot = _messages.isNotEmpty && !_messages.last.mine ? _messages.last : null;
    final chips = _messages.isEmpty ? _suggestions : (_busy ? const <String>[] : (lastBot?.followUps ?? const <String>[]));

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(14),
                children: [
                  _bubble(_Msg(false, _greeting)),
                  for (final m in _messages) _bubble(m),
                  if (_busy) const _TypingBubble(),
                ],
              ),
            ),
            if (chips.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ActionChip(
                    label: Text(chips[i], style: const TextStyle(fontSize: 12)),
                    onPressed: () => _send(chips[i]),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      maxLength: 500,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: _isFil ? 'I-type ang tanong mo...' : 'Type your question...',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: context.brand),
                    tooltip: _isFil ? 'Ipadala' : 'Send',
                    onPressed: _busy ? null : () => _send(),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(
                _isFil
                    ? 'Automated assistant. Para sa opisyal na usapin, kumpirmahin sa barangay office. Emergency? Tumawag sa 911.'
                    : 'Automated assistant. For official matters, confirm with the barangay office. Emergency? Call 911.',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        color: context.brand,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          const Icon(Icons.support_agent, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('BaraTrack Assistant',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(_isFil ? 'Online • Sumasagot agad' : 'Online • Replies instantly',
                    style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: _isFil ? 'Bagong usapan' : 'New chat',
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _restart,
            ),
          IconButton(
            tooltip: _isFil ? 'Isara' : 'Close',
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: m.mine ? context.brand : Colors.grey.shade200,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(m.mine ? 14 : 4),
            bottomRight: Radius.circular(m.mine ? 4 : 14),
          ),
        ),
        child: SelectableText(
          m.text,
          style: TextStyle(color: m.mine ? Colors.white : Colors.black87, height: 1.35),
        ),
      ),
    );
  }
}

/// Three bouncing dots while the assistant is "typing".
class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(14)),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Opacity(
                    opacity: (((_c.value * 3) - i) % 3) < 1 ? 1.0 : 0.3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: Colors.grey.shade600, shape: BoxShape.circle),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
