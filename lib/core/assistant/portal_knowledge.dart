import '../../data/repositories/portal_repository.dart';

/// Facts the built-in assistant may state. Filled from the barangay profile, with safe defaults.
class AssistantFacts {
  final String barangay;
  final String phone;
  final String officeHours;
  final String address;
  final String email;

  const AssistantFacts({
    this.barangay = 'Barangay Rosario',
    this.phone = '',
    this.officeHours = '',
    this.address = '',
    this.email = '',
  });

  String get phoneOrDefault => phone.trim().isNotEmpty ? phone.trim() : '0917-123-4567';

  String hours(bool fil) {
    if (officeHours.trim().isNotEmpty) return officeHours.trim();
    return fil ? 'Lunes hanggang Biyernes, 8:00 AM – 5:00 PM' : 'Monday to Friday, 8:00 AM – 5:00 PM';
  }
}

/// One assistant answer plus follow-up questions to show as quick-reply chips.
class AssistantReply {
  final String text;
  final List<String> followUps;
  const AssistantReply(this.text, [this.followUps = const []]);
}

class _Intent {
  final String id;
  final List<String> keys;
  final bool shortOnly; // only for short messages (greetings, thanks)
  const _Intent(this.id, this.keys, {this.shortOnly = false});
}

/// Free, offline help assistant: answers common questions in Filipino or English
/// from built-in knowledge first, then from the barangay's FAQs.
class PortalKnowledge {
  // ── Language detection ──
  static const _filWords = {
    'po', 'ang', 'ng', 'mga', 'paano', 'pano', 'ano', 'saan', 'kailan', 'hindi', 'ko', 'ako', 'ba',
    'sa', 'naman', 'salamat', 'bakit', 'magkano', 'kumusta', 'musta', 'nasaan', 'yung', 'ung', 'lang',
    'kasi', 'wala', 'meron', 'may', 'gusto', 'puwede', 'pwede', 'opo', 'nga', 'dito', 'diyan', 'nyo',
    'niyo', 'namin', 'natin', 'kayo', 'sila', 'siya', 'ito', 'iyan', 'mag', 'nang', 'para', 'akin',
  };
  static const _engWords = {
    'the', 'how', 'what', 'where', 'when', 'is', 'do', 'does', 'i', 'my', 'can', 'why', 'hello',
    'thanks', 'thank', 'you', 'are', 'a', 'an', 'to', 'of', 'did', 'not', 'please', 'which', 'who',
    'your', 'it', 'have', 'has', 'get', 'find', 'need', 'want', 'with', 'there', 'this', 'that',
  };

  static String _norm(String s) =>
      ' ${s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9ñ]+'), ' ').trim()} ';

  /// True when the message looks Filipino/Taglish; ties go to [preferFil].
  static bool isFilipino(String text, {bool preferFil = true}) {
    final words = _norm(text).trim().split(' ');
    var fil = 0, eng = 0;
    for (final w in words) {
      if (_filWords.contains(w)) fil++;
      if (_engWords.contains(w)) eng++;
    }
    if (fil == eng) return preferFil;
    return fil > eng;
  }

  // ── Intents (checked in order; emergency always wins) ──
  static const _intents = <_Intent>[
    _Intent('emergency', [
      'emergency', 'sunog', 'fire', 'saksak', 'sinaksak', 'stab', 'stabbed', 'baril', 'binaril', 'gun',
      'shooting', 'holdap', 'hold up', 'robbery', 'nakawan', 'ninakawan', 'aksidente', 'accident',
      'saklolo', 'nalulunod', 'drowning', 'sugatan', 'injured', 'bugbog', 'binugbog', 'nag aamok',
      'amok', 'baha', 'flood', 'lindol', 'earthquake', 'ambulance', 'ambulansya', 'heart attack',
    ]),
    _Intent('greeting', [
      'hi', 'hello', 'hey', 'helo', 'kumusta', 'kamusta', 'musta', 'good morning', 'good afternoon',
      'good evening', 'magandang umaga', 'magandang tanghali', 'magandang hapon', 'magandang gabi', 'yo',
    ], shortOnly: true),
    _Intent('thanks', ['salamat', 'thank', 'thanks', 'thank you', 'ty', 'tnx', 'maraming salamat', 'ok', 'okay', 'sige'],
        shortOnly: true),
    _Intent('difference', ['difference', 'pagkakaiba', 'kaibahan', 'case', 'kaso', 'vs', 'versus']),
    _Intent('track', [
      'track', 'tracking', 'reference', 'reference number', 'ref', 'status', 'nasaan na', 'update',
      'progress', 'sundan', 'balita', 'tracking code', 'code ng reklamo',
    ]),
    _Intent('hearing', [
      'hearing', 'pagdinig', 'lupon', 'mediation', 'mediate', 'pamamagitan', 'katarungang', 'pambarangay',
      'kp', 'summon', 'summons', 'patawag', 'ipatawag', 'conciliation', 'pagkakasundo', 'areglo',
      'settle', 'settlement', 'cfa', 'certificate to file action',
    ]),
    _Intent('otp', ['otp', 'verification', 'verify', 'code', 'verification code', 'resend', 'hindi dumating', 'did not receive', 'not receive']),
    _Intent('password', ['password', 'forgot', 'nakalimutan', 'reset', 'change password', 'palitan']),
    _Intent('account', [
      'register', 'registration', 'account', 'sign up', 'signup', 'magparehistro', 'rehistro',
      'create', 'gumawa', 'login', 'log in', 'sign in', 'mag login',
    ]),
    _Intent('file', [
      'file', 'mag file', 'reklamo', 'complaint', 'complain', 'report', 'ireport', 'i report', 'blotter',
      'magreklamo', 'ireklamo', 'idemanda', 'kaso laban',
    ]),
    _Intent('hours', [
      'office hours', 'opening hours', 'oras', 'bukas', 'closed', 'sarado', 'anong oras', 'what time',
      'schedule', 'saturday', 'sabado', 'linggo', 'sunday', 'weekend', 'holiday',
    ]),
    _Intent('contact', [
      'contact', 'hotline', 'phone', 'phone number', 'contact number', 'tawag', 'tumawag', 'call', 'email',
      'address', 'location', 'saan ang barangay', 'where is the barangay', 'barangay hall', 'opisina', 'office',
      'numero', 'cellphone', 'landline',
    ]),
    _Intent('fees', ['fee', 'fees', 'bayad', 'magkano', 'cost', 'price', 'libre', 'free', 'presyo', 'charge']),
    _Intent('documents', [
      'clearance', 'certificate', 'certification', 'cedula', 'indigency', 'residency', 'permit',
      'barangay id', 'sertipiko',
    ]),
    _Intent('app', ['download', 'apk', 'app', 'install', 'android', 'iphone', 'ios', 'offline', 'internet', 'signal']),
    // Generic 'help' questions: last, so specific topics win ties.
    _Intent('about', [
      'sino ka', 'who are you', 'what can you do', 'ano kaya mo', 'ano ang kaya mo', 'ano ang baratrack',
      'what is baratrack', 'ano ba ito', 'help', 'tulungan', 'tulong',
    ]),
    _Intent('privacy', ['privacy', 'data', 'personal', 'ligtas', 'safe', 'secure', 'confidential', 'kumpidensyal']),
  ];

  /// Best built-in intent for [text], or null.
  static String? detectIntent(String text) {
    final t = _norm(text);
    final wordCount = t.trim().isEmpty ? 0 : t.trim().split(' ').length;
    String? best;
    var bestScore = 0;
    for (final intent in _intents) {
      if (intent.shortOnly && wordCount > 4) continue;
      var score = 0;
      for (final k in intent.keys) {
        if (t.contains(' $k ')) score += k.contains(' ') ? 2 : 1;
      }
      if (score == 0) continue;
      if (intent.id == 'emergency') return 'emergency';
      // "case" alone is not enough to mean "difference between complaint and case".
      if (intent.id == 'difference' && !(t.contains(' difference ') || t.contains(' pagkakaiba ') ||
          t.contains(' kaibahan ') || t.contains(' vs ') || t.contains(' versus '))) {
        continue;
      }
      if (score > bestScore) {
        bestScore = score;
        best = intent.id;
      }
    }
    return best;
  }

  static List<String> defaultFollowUps(bool fil) => fil
      ? const ['Paano mag-file ng reklamo?', 'Paano i-track ang reklamo ko?', 'Ano ang office hours?']
      : const ['How do I file a complaint?', 'How do I track my complaint?', 'What are the office hours?'];

  static AssistantReply _intentReply(String id, bool fil, AssistantFacts f) {
    final b = f.barangay;
    final phone = f.phoneOrDefault;
    switch (id) {
      case 'emergency':
        return AssistantReply(
          fil
              ? '🚨 Kung emergency po ito, tumawag agad sa 911 o sa barangay hotline $phone, o pumunta sa pinakamalapit na barangay hall. '
                  'Pindutin din ang "Hotlines (24/7)" para sa numero ng PNP, BFP at Rescue.'
              : '🚨 If this is an emergency, call 911 or the barangay hotline $phone right away, or go to the nearest barangay hall. '
                  'Tap "Hotlines (24/7)" for the PNP, Fire (BFP) and Rescue numbers.',
        );
      case 'greeting':
        return AssistantReply(
          fil ? 'Hello po! 😊 Ano ang maitutulong ko sa inyo ngayon?' : 'Hi there! 😊 What can I help you with today?',
          defaultFollowUps(fil),
        );
      case 'thanks':
        return AssistantReply(
          fil ? 'Walang anuman po! May iba pa ba kayong tanong?' : "You're welcome! Anything else I can help with?",
          defaultFollowUps(fil),
        );
      case 'about':
        return AssistantReply(
          fil
              ? 'Ako ang BaraTrack assistant ng $b. Matutulungan ko kayo sa: pag-file ng reklamo, pag-track gamit ang reference number, '
                  'hearing at Lupon, OTP at password, office hours, at contact ng barangay.'
              : "I'm the BaraTrack assistant of $b. I can help with: filing a complaint, tracking it with your reference number, "
                  'hearings and the Lupon, OTP and password problems, office hours, and how to contact the barangay.',
          defaultFollowUps(fil),
        );
      case 'difference':
        return AssistantReply(
          fil
              ? 'Ang REKLAMO ay ang ulat na ifinile ninyo. Kapag tinanggap ito ng barangay at kailangang pag-usapan ng magkabilang panig, '
                  'nagiging KASO ito na dadaan sa pagdinig o mediation ng Punong Barangay at Lupon Tagapamayapa.'
              : 'A COMPLAINT is the report you file. Once the barangay accepts it and both sides need to meet, it becomes a CASE '
                  'that goes through hearing or mediation with the Punong Barangay and the Lupon Tagapamayapa.',
          fil
              ? const ['Paano ko malalaman ang petsa ng hearing?', 'Paano i-track ang reklamo ko?']
              : const ['How will I know my hearing date?', 'How do I track my complaint?'],
        );
      case 'track':
        return AssistantReply(
          fil
              ? 'Pumunta sa "Track Your Application", ilagay ang reference number at apelyido ninyo. '
                  'Makikita ninyo ang status: Filed → Under Review → Mediation → Resolved. '
                  'Ang reference number ay ibinibigay pagka-file ng reklamo at nasa "My Complaints" din kung naka-login kayo.'
              : 'Open "Track Your Application" and enter your reference number and last name. '
                  "You'll see the status: Filed → Under Review → Mediation → Resolved. "
                  'You get the reference number right after filing, and it is also listed under "My Complaints" when you are logged in.',
          fil
              ? const ['Ano ang pagkakaiba ng reklamo at kaso?', 'Paano ko malalaman ang petsa ng hearing?']
              : const ['What is the difference between a complaint and a case?', 'How will I know my hearing date?'],
        );
      case 'hearing':
        return AssistantReply(
          fil
              ? 'Sa ilalim ng Katarungang Pambarangay, ipapatawag ng Punong Barangay ang magkabilang panig para sa mediation. '
                  'Kung hindi magkasundo, dadalhin ito sa Lupon (Pangkat). Makikita ninyo ang petsa ng hearing sa "My Hearings" '
                  'at sa "Track Your Application" kapag naka-schedule na.'
              : 'Under the Katarungang Pambarangay process, the Punong Barangay calls both sides for mediation. '
                  'If there is no settlement, it moves to the Lupon (Pangkat). Your hearing date appears under "My Hearings" '
                  'and in "Track Your Application" once it is scheduled.',
          fil ? const ['Paano i-track ang reklamo ko?', 'Ano ang office hours?'] : const ['How do I track my complaint?', 'What are the office hours?'],
        );
      case 'otp':
        return AssistantReply(
          fil
              ? 'Hintayin ang 60 segundo at pindutin ang "Resend Code". Tingnan din ang Spam o Promotions folder ng email ninyo. '
                  'Hanggang 5 code lang kada oras. Huwag ibigay ang OTP kahit kanino — kahit sa barangay staff.'
              : 'Wait 60 seconds, then tap "Resend Code". Also check your Spam or Promotions folder. '
                  'You can request up to 5 codes per hour. Never share your OTP with anyone — not even barangay staff.',
          fil ? const ['Nakalimutan ko ang password', 'Paano gumawa ng account?'] : const ['I forgot my password', 'How do I create an account?'],
        );
      case 'password':
        return AssistantReply(
          fil
              ? 'Sa login screen, pindutin ang "Forgot Password?", ilagay ang email ninyo, at sundin ang 3 hakbang gamit ang code na ipapadala sa email. '
                  'Gumamit ng password na may 8+ characters, may malaking letra at numero.'
              : 'On the login screen, tap "Forgot Password?", enter your email, and follow the 3 steps using the code we email you. '
                  'Use at least 8 characters with a capital letter and a number.',
          fil ? const ['Hindi dumating ang OTP'] : const ['I did not receive the OTP'],
        );
      case 'account':
        return AssistantReply(
          fil
              ? 'Pindutin ang "Register", ilagay ang pangalan, email, mobile number at password, sagutan ang simpleng math captcha, '
                  'at i-verify ang email gamit ang 6-digit OTP. Pagkatapos, puwede na kayong mag-login.'
              : 'Tap "Register", fill in your name, email, mobile number and password, answer the simple math captcha, '
                  'then verify your email with the 6-digit OTP. After that you can log in.',
          fil ? const ['Hindi dumating ang OTP', 'Paano mag-file ng reklamo?'] : const ['I did not receive the OTP', 'How do I file a complaint?'],
        );
      case 'file':
        return AssistantReply(
          fil
              ? 'Mag-login, piliin ang "File a Complaint", ilagay ang detalye ng insidente at ang inirereklamo, at mag-attach ng ebidensya kung meron. '
                  'Makakatanggap kayo ng reference number para ma-track ito. Gumagana rin ito offline — ise-send kapag may internet na.'
              : 'Log in, choose "File a Complaint", enter the incident details and the person involved, and attach evidence if you have any. '
                  "You'll get a reference number to track it. It also works offline — it sends once you're back online.",
          fil
              ? const ['Paano i-track ang reklamo ko?', 'Ano ang pagkakaiba ng reklamo at kaso?']
              : const ['How do I track my complaint?', 'What is the difference between a complaint and a case?'],
        );
      case 'hours':
        return AssistantReply(
          fil
              ? 'Bukas ang barangay hall ng $b: ${f.hours(true)}. Para sa emergency, 24/7 ang hotline $phone.'
              : 'The $b barangay hall is open ${f.hours(false)}. For emergencies, the hotline $phone is available 24/7.',
          fil ? const ['Paano makipag-ugnayan sa barangay?'] : const ['How do I contact the barangay?'],
        );
      case 'contact':
        final extra = [
          if (f.address.trim().isNotEmpty) (fil ? 'Address: ' : 'Address: ') + f.address.trim(),
          if (f.email.trim().isNotEmpty) 'Email: ${f.email.trim()}',
        ].join('\n');
        return AssistantReply(
          (fil
                  ? 'Puwede ninyong tawagan ang $b sa $phone, o pumunta sa barangay hall (${f.hours(true)}). '
                      'Nasa "Contact" page din ang buong detalye.'
                  : 'You can call $b at $phone, or visit the barangay hall (${f.hours(false)}). '
                      'Full details are on the "Contact" page.') +
              (extra.isNotEmpty ? '\n$extra' : ''),
          fil ? const ['Ano ang office hours?'] : const ['What are the office hours?'],
        );
      case 'fees':
        return AssistantReply(
          fil
              ? 'Libre po ang paggamit ng BaraTrack app at portal. Para sa anumang bayarin sa barangay, mangyaring magtanong nang direkta sa barangay office ($phone).'
              : 'Using the BaraTrack app and portal is free. For any barangay fees, please ask the barangay office directly ($phone).',
        );
      case 'documents':
        return AssistantReply(
          fil
              ? 'Ang BaraTrack ay para sa reklamo, blotter at hearing. Para sa clearance, certificate o cedula, pumunta po sa barangay hall (${f.hours(true)}) o tumawag sa $phone.'
              : 'BaraTrack handles complaints, blotter and hearings. For clearances, certificates or cedula, please visit the barangay hall (${f.hours(false)}) or call $phone.',
        );
      case 'app':
        return AssistantReply(
          fil
              ? 'I-download ang Android app sa "Download APK" button sa homepage, o i-scan ang QR code. '
                  'Gumagana ito kahit walang internet — ang mga reklamo ay naka-save at awtomatikong ise-send kapag may signal na.'
              : 'Get the Android app from the "Download APK" button on the homepage, or scan the QR code. '
                  'It works without internet — complaints are saved and sent automatically once you have signal.',
        );
      case 'privacy':
        return AssistantReply(
          fil
              ? 'Ginagamit lamang ang inyong datos para sa serbisyo ng barangay at hindi ibinabahagi sa labas. '
                  'Kailangan ang reference number AT apelyido para makita ang status ng reklamo.'
              : 'Your data is used only for barangay services and is not shared outside. '
                  'Both the reference number AND last name are needed to view a complaint status.',
        );
    }
    return fallback(fil, f);
  }

  static AssistantReply fallback(bool fil, AssistantFacts f) => AssistantReply(
        fil
            ? 'Pasensya na po, hindi ko pa alam ang sagot diyan. Puwede ninyo akong tanungin tungkol sa pag-file o pag-track ng reklamo, '
                'hearing, OTP, password, o office hours. Para sa ibang tanong, tumawag sa barangay office: ${f.phoneOrDefault}.'
            : "Sorry, I don't know the answer to that yet. You can ask me about filing or tracking a complaint, hearings, OTP, "
                'passwords, or office hours. For anything else, please call the barangay office: ${f.phoneOrDefault}.',
        defaultFollowUps(fil),
      );

  // ── FAQ matching (for questions the admin added that built-ins don't cover) ──
  static const _stop = {
    'paano', 'pano', 'ang', 'mga', 'ano', 'ako', 'the', 'how', 'what', 'and', 'for', 'can', 'you', 'are',
    'kung', 'may', 'mag', 'nang', 'para', 'ito', 'yung', 'ung', 'did', 'not', 'does', 'where', 'when',
    'why', 'who', 'this', 'that', 'with', 'from', 'your', 'have', 'kayo', 'namin', 'natin', 'lang',
  };
  static const _synonyms = {
    'complaint': 'reklamo', 'complaints': 'reklamo', 'case': 'kaso', 'hearing': 'pagdinig',
    'forgot': 'nakalimutan', 'receive': 'dumating', 'received': 'dumating', 'account': 'account',
    'privacy': 'impormasyon', 'information': 'impormasyon', 'safe': 'ligtas', 'date': 'petsa',
    'schedule': 'petsa', 'create': 'gagawa', 'evidence': 'ebidensya',
  };

  static Set<String> _terms(String text) {
    final out = <String>{};
    for (final w in _norm(text).trim().split(' ')) {
      if (w.length <= 2 || _stop.contains(w)) continue;
      out.add(w);
      final syn = _synonyms[w];
      if (syn != null) out.add(syn);
    }
    return out;
  }

  static FaqItem? matchFaq(String question, List<FaqItem> faqs) {
    final words = _terms(question);
    if (words.isEmpty) return null;
    FaqItem? best;
    var bestScore = 0;
    for (final item in faqs) {
      final q = _norm(item.question);
      final a = _norm(item.answer);
      var score = 0;
      for (final w in words) {
        if (q.contains(w)) {
          score += 2;
        } else if (a.contains(w)) {
          score += 1;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }
    return bestScore >= 2 ? best : null;
  }

  /// Answers [question] without any server call.
  static AssistantReply answer(
    String question, {
    required List<FaqItem> faqs,
    AssistantFacts facts = const AssistantFacts(),
    bool preferFil = true,
  }) {
    final fil = isFilipino(question, preferFil: preferFil);
    final intent = detectIntent(question);
    if (intent != null) return _intentReply(intent, fil, facts);
    final faq = matchFaq(question, faqs);
    if (faq != null) return AssistantReply(faq.answer, defaultFollowUps(fil));
    return fallback(fil, facts);
  }
}
