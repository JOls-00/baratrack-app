import 'package:flutter/foundation.dart';
import '../../core/assistant/portal_knowledge.dart';
import '../../data/repositories/portal_repository.dart';

export '../../core/assistant/portal_knowledge.dart' show AssistantReply, AssistantFacts;

class PortalProvider with ChangeNotifier {
  final PortalRepository _repository;
  PortalProvider(this._repository);

  List<FaqCategory> _faqs = [];
  List<PortalAnnouncement> _announcements = [];
  bool _loading = false;
  bool _loaded = false;

  List<FaqCategory> get faqs => _faqs;
  List<PortalAnnouncement> get announcements => _announcements;
  bool get isLoading => _loading;

  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    notifyListeners();
    try {
      _faqs = await _repository.getFaqs();
    } catch (_) {}
    try {
      _announcements = await _repository.getAnnouncements();
    } catch (_) {}
    _loading = false;
    _loaded = true;
    notifyListeners();
  }

  Future<TrackResult> track(String reference, String lastName) =>
      _repository.track(reference.trim().toUpperCase(), lastName.trim());

  /// Set once the server reports the AI is switched off, so later messages answer instantly.
  bool _aiOff = false;

  /// Emergencies and simple greetings are answered locally right away; other questions try the
  /// server AI first and fall back to the free built-in assistant (built-in knowledge + FAQs).
  Future<AssistantReply> askAssistant(
    List<Map<String, String>> history, {
    AssistantFacts facts = const AssistantFacts(),
    bool preferFil = true,
  }) async {
    final last = history.isNotEmpty ? (history.last['content'] ?? '') : '';
    final intent = PortalKnowledge.detectIntent(last);
    final instant = intent == 'emergency' || intent == 'greeting' || intent == 'thanks';

    if (!_aiOff && !instant) {
      final ai = await _repository.chat(history);
      if (ai.disabled) _aiOff = true;
      if (ai.reply != null) return AssistantReply(ai.reply!);
    }
    if (!_loaded) await load();
    return PortalKnowledge.answer(
      last,
      faqs: [for (final c in _faqs) ...c.items],
      facts: facts,
      preferFil: preferFil,
    );
  }
}
