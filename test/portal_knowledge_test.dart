import 'package:flutter_test/flutter_test.dart';
import 'package:baratrack/core/assistant/portal_knowledge.dart';
import 'package:baratrack/data/repositories/portal_repository.dart';

void main() {
  const faqs = [
    FaqItem(id: 1, question: 'Paano ako gagawa ng account?', answer: 'I-tap ang Create a Resident Account at i-verify gamit ang 6-digit OTP.'),
    FaqItem(id: 2, question: 'Hindi dumating ang OTP. Ano ang gagawin?', answer: 'Hintayin ang 60 segundo at pindutin ang Resend Code.'),
    FaqItem(id: 7, question: 'Saan makukuha ang barangay ID?', answer: 'Sa barangay hall, dalhin ang valid ID.'),
  ];

  group('intent detection', () {
    test('suggested chips all get a real answer', () {
      expect(PortalKnowledge.detectIntent('What are the office hours?'), 'hours');
      expect(PortalKnowledge.detectIntent('Ano ang office hours?'), 'hours');
      expect(PortalKnowledge.detectIntent('I did not receive the OTP'), 'otp');
      expect(PortalKnowledge.detectIntent('Hindi dumating ang OTP'), 'otp');
      expect(PortalKnowledge.detectIntent('How do I file a complaint?'), 'file');
      expect(PortalKnowledge.detectIntent('Paano mag-file ng reklamo?'), 'file');
      expect(PortalKnowledge.detectIntent('Where do I find my reference number?'), 'track');
      expect(PortalKnowledge.detectIntent('What is the difference between a complaint and a case?'), 'difference');
      expect(PortalKnowledge.detectIntent('Ano ang pagkakaiba ng reklamo at kaso?'), 'difference');
      expect(PortalKnowledge.detectIntent('I forgot my password'), 'password');
    });

    test('emergencies always win', () {
      expect(PortalKnowledge.detectIntent('may sunog dito sa amin, paano mag report'), 'emergency');
      expect(PortalKnowledge.detectIntent('someone was stabbed'), 'emergency');
    });

    test('greetings and thanks only for short messages', () {
      expect(PortalKnowledge.detectIntent('hello po'), 'greeting');
      expect(PortalKnowledge.detectIntent('salamat po'), 'thanks');
      expect(PortalKnowledge.detectIntent('hello paano i-track ang reklamo ko gamit ang reference number'), 'track');
    });
  });

  group('language', () {
    test('replies in the language of the question', () {
      expect(PortalKnowledge.isFilipino('Paano mag-file ng reklamo?'), isTrue);
      expect(PortalKnowledge.isFilipino('How do I file a complaint?', preferFil: true), isFalse);
      final en = PortalKnowledge.answer('What are the office hours?', faqs: faqs);
      expect(en.text, contains('Monday to Friday'));
      final fil = PortalKnowledge.answer('Ano ang office hours?', faqs: faqs);
      expect(fil.text, contains('Lunes hanggang Biyernes'));
    });
  });

  test('uses barangay profile facts when available', () {
    final r = PortalKnowledge.answer('contact number ng barangay?',
        faqs: faqs, facts: const AssistantFacts(phone: '(078) 111-2222'));
    expect(r.text, contains('(078) 111-2222'));
  });

  test('falls back to admin FAQs, then to a helpful message', () {
    expect(PortalKnowledge.answer('saan makukuha ang barangay ID', faqs: faqs).text, isNotEmpty);
    final unknown = PortalKnowledge.answer('what is the weather on mars', faqs: faqs, preferFil: false);
    expect(unknown.text, startsWith('Sorry'));
    expect(unknown.followUps, isNotEmpty);
  });
}
