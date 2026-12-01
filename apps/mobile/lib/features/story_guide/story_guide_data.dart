// Multilingual interactive storytelling scripts for Raju (రాజు) and Lakshmi (లక్ష్మి).
// Both characters collaborate across every screen of VillageNova to explain
// how to use each feature in warm, human, everyday language (English, Telugu, Hindi).

enum StorySpeaker {
  raju,
  lakshmi,
  both,
}

enum StoryGuideScreenId {
  welcome,
  auth,
  onboarding,
  home,
  myFarm,
  myLivestock,
  myEducation,
  myVillage,
  schemes,
  schemeTracker,
  ask,
}

class StoryStep {
  final StorySpeaker speaker;
  final String titleEn;
  final String titleTe;
  final String titleHi;
  final String messageEn;
  final String messageTe;
  final String messageHi;
  final String tipEn;
  final String tipTe;
  final String tipHi;
  final String? actionKey;
  final String? actionLabelEn;
  final String? actionLabelTe;
  final String? actionLabelHi;

  const StoryStep({
    required this.speaker,
    required this.titleEn,
    required this.titleTe,
    required this.titleHi,
    required this.messageEn,
    required this.messageTe,
    required this.messageHi,
    required this.tipEn,
    required this.tipTe,
    required this.tipHi,
    this.actionKey,
    this.actionLabelEn,
    this.actionLabelTe,
    this.actionLabelHi,
  });

  String title(String lang) {
    if (lang == 'te') return titleTe;
    if (lang == 'hi') return titleHi;
    return titleEn;
  }

  String message(String lang) {
    if (lang == 'te') return messageTe;
    if (lang == 'hi') return messageHi;
    return messageEn;
  }

  String tip(String lang) {
    if (lang == 'te') return tipTe;
    if (lang == 'hi') return tipHi;
    return tipEn;
  }

  String? actionLabel(String lang) {
    if (actionLabelEn == null) return null;
    if (lang == 'te') return actionLabelTe ?? actionLabelEn;
    if (lang == 'hi') return actionLabelHi ?? actionLabelEn;
    return actionLabelEn;
  }
}

class QuickStoryTopic {
  final String id;
  final StorySpeaker speaker;
  final String chipEn;
  final String chipTe;
  final String chipHi;
  final StoryStep step;

  const QuickStoryTopic({
    required this.id,
    required this.speaker,
    required this.chipEn,
    required this.chipTe,
    required this.chipHi,
    required this.step,
  });

  String chip(String lang) {
    if (lang == 'te') return chipTe;
    if (lang == 'hi') return chipHi;
    return chipEn;
  }
}

class StoryGuideCatalog {
  static String speakerName(StorySpeaker speaker, String lang) {
    switch (speaker) {
      case StorySpeaker.raju:
        if (lang == 'te') return 'రాజు • పొలం';
        if (lang == 'hi') return 'राजू • खेती साथी';
        return 'Raju • Farm Guide';
      case StorySpeaker.lakshmi:
        if (lang == 'te') return 'లక్ష్మి • గ్రామం';
        if (lang == 'hi') return 'लक्ष्मी • योजना साथी';
        return 'Lakshmi • Village Guide';
      case StorySpeaker.both:
        if (lang == 'te') return 'రాజు & లక్ష్మి';
        if (lang == 'hi') return 'राजू और लक्ष्मी';
        return 'Raju & Lakshmi';
    }
  }

  static String shortSpeakerName(StorySpeaker speaker, String lang) {
    switch (speaker) {
      case StorySpeaker.raju:
        if (lang == 'te') return 'రాజు';
        if (lang == 'hi') return 'राजू';
        return 'Raju';
      case StorySpeaker.lakshmi:
        if (lang == 'te') return 'లక్ష్మి';
        if (lang == 'hi') return 'लक्ष्मी';
        return 'Lakshmi';
      case StorySpeaker.both:
        if (lang == 'te') return 'రాజు & లక్ష్మి';
        if (lang == 'hi') return 'राजू • लक्ष्मी';
        return 'Raju & Lakshmi';
    }
  }

  static String normalizeLang(String? raw) {
    final lower = (raw ?? 'en').toLowerCase();
    if (lower.startsWith('te') || lower.contains('telugu') || lower.contains('తెలుగు')) {
      return 'te';
    }
    if (lower.startsWith('hi') || lower.contains('hindi') || lower.contains('हिन्दी')) {
      return 'hi';
    }
    return 'en';
  }

  static List<StoryStep> stepsFor(StoryGuideScreenId screenId) {
    switch (screenId) {
      case StoryGuideScreenId.welcome:
        return _welcomeSteps;
      case StoryGuideScreenId.auth:
        return _authSteps;
      case StoryGuideScreenId.onboarding:
        return _onboardingSteps;
      case StoryGuideScreenId.home:
        return _homeTourSteps;
      case StoryGuideScreenId.myFarm:
        return _myFarmSteps;
      case StoryGuideScreenId.myLivestock:
        return _myLivestockSteps;
      case StoryGuideScreenId.myEducation:
        return _myEducationSteps;
      case StoryGuideScreenId.myVillage:
        return _myVillageSteps;
      case StoryGuideScreenId.schemes:
        return _schemesSteps;
      case StoryGuideScreenId.schemeTracker:
        return _schemeTrackerSteps;
      case StoryGuideScreenId.ask:
        return _askSteps;
    }
  }

  static const List<StoryStep> _welcomeSteps = [
    StoryStep(
      speaker: StorySpeaker.both,
      titleEn: 'Namaskaram! Meet Raju & Lakshmi',
      titleTe: 'నమస్కారం! రాజు & లక్ష్మిని కలవండి',
      titleHi: 'नमस्कार! राजू और लक्ष्मी से मिलें',
      messageEn:
          'Welcome to VillageNova! I am Raju, your farming & livestock friend, and beside me is Lakshmi, your village notices & government schemes guide. Tap on either of us anytime for help!',
      messageTe:
          'గ్రామ నోవాకు స్వాగతం! నేను రాజు — మీ పొలం, పశువుల మిత్రుడిని. నా పక్కనే ఉన్న లక్ష్మి మీకు గ్రామ వార్తలు, ప్రభుత్వ పథకాల గురించి సులభంగా చెబుతుంది.',
      messageHi:
          'विलेज नोवा में आपका स्वागत है! मैं राजू हूँ, आपका खेती और पशुपालन साथी, और मेरे साथ हैं लक्ष्मी, जो गाँव की सूचनाएँ और सरकारी योजनाएँ समझाती हैं।',
      tipEn: 'First, pick the language you feel most comfortable reading and speaking.',
      tipTe: 'ముందుగా మీకు సులభంగా అర్థమయ్యే భాషను ఎంచుకోండి.',
      tipHi: 'सबसे पहले अपनी पसंद की भाषा चुनें।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'From Morning Weather to Harvest',
      titleTe: 'ఉదయం వాతావరణం నుండి కోత వరకు',
      titleHi: 'सुबह के मौसम से फसल कटाई तक',
      messageEn:
          'Inside VillageNova, I will warn you before rain or heatwaves, remind you when to fertilize your crop, inspect yellow leaves with our Leaf Doctor, and track daily milk yield.',
      messageTe:
          'వర్షం లేదా ఎండ హెచ్చరికలు, ఎరువులు వేసే సమయం, ఆకుల వ్యాధి పరీక్ష, పాడి పాల లెక్కలు — అన్నీ నేను రోజువారీగా మీకు గుర్తుచేస్తాను.',
      messageHi:
          'बारिश या लू की चेतावनी, खाद-पानी का सही समय, पत्ती रोग जाँच और रोज़ के दूध का हिसाब — मैं हर कदम पर आपकी मदद करूँगा।',
      tipEn: 'Tap "Step Into Your Village" to sign in with just your phone number.',
      tipTe: 'మీ ఫోన్ నంబర్‌తో ప్రవేశించడానికి "మీ గ్రామంలోకి అడుగుపెట్టండి" నొక్కండి.',
      tipHi: 'अपने फ़ोन नंबर से जुड़ने के लिए नीचे दिए गए बटन को दबाएँ।',
    ),
  ];

  static const List<StoryStep> _authSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Quick & Safe Phone Sign-In',
      titleTe: 'సురక్షితమైన ఫోన్ నంబర్ లాగిన్',
      titleHi: 'सुरक्षित और आसान फ़ोन लॉगिन',
      messageEn:
          'Type your 10-digit mobile number in the box below and press "Send Verification Code". No complicated password needed!',
      messageTe:
          'కింద ఉన్న బాక్స్‌లో మీ 10 అంకెల మొబైల్ నంబర్ టైప్ చేసి "కోడ్ పంపండి" నొక్కండి. కష్టమైన పాస్‌వర్డ్ అవసరం లేదు!',
      messageHi:
          'नीचे दिए गए बॉक्स में अपना 10 अंकों का मोबाइल नंबर लिखें और कोड भेजें बटन दबाएँ। किसी कठिन पासवर्ड की ज़रूरत नहीं!',
      tipEn: 'For quick testing, any 10-digit number receives a 6-digit OTP immediately.',
      tipTe: 'పరీక్ష కోసం ఏదైనా 10 అంకెల నంబర్‌కు వెంటనే 6 అంకెల OTP వస్తుంది.',
      tipHi: 'तुरंत जाँच के लिए किसी भी 10 अंकों के नंबर पर 6 अंकों का OTP मिलेगा।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Enter Your 6-Digit Code',
      titleTe: 'మీ 6 అంకెల OTP కోడ్ నమోదు చేయండి',
      titleHi: 'अपना 6 अंकों का OTP कोड डालें',
      messageEn:
          'Once your 6-digit OTP appears, enter it and tap "Verify & Continue". We will remember your farm, herd, and saved schemes every time you return!',
      messageTe:
          'మీ 6 అంకెల OTP వచ్చిన తర్వాత నమోదు చేసి "ధృవీకరించండి" నొక్కండి. మీ పొలం, పశువులు, పథకాల వివరాలు సురక్షితంగా ఉంటాయి!',
      messageHi:
          '6 अंकों का OTP डालकर आगे बढ़ें। आपकी खेती, पशु और योजनाओं की जानकारी हमेशा सुरक्षित रहेगी!',
      tipEn: 'Made a typo? Tap "Change phone number" to edit your number anytime.',
      tipTe: 'నంబర్ తప్పుగా పడితే "ఫోన్ నంబర్ మార్చండి" నొక్కి సరిదిద్దవచ్చు.',
      tipHi: 'नंबर बदलने के लिए नीचे दिए गए विकल्प को कभी भी दबा सकते हैं।',
    ),
  ];

  static const List<StoryStep> _onboardingSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Step 1: Tell Us Your Village',
      titleTe: 'దశ 1: మీ గ్రామం పేరు చెప్పండి',
      titleHi: 'कदम 1: अपना गाँव चुनें',
      messageEn:
          'Select your village and preferred language so I can bring you your exact panchayat announcements, nearest mandi rates, and local weather!',
      messageTe:
          'మీ గ్రామం మరియు భాషను ఎంచుకోండి — అప్పుడే మీ పంచాయతీ నోటీసులు, సమీప మార్కెట్ ధరలు, వాతావరణం సరిగ్గా వస్తాయి!',
      messageHi:
          'अपना गाँव और भाषा चुनें ताकि मैं आपको आपके पंचायत की सूचनाएँ और नजदीकी मंडी के भाव दिखा सकूँ!',
      tipEn: 'You can switch language anytime later from our story banner.',
      tipTe: 'భాషను ఎప్పుడైనా మా కథా బ్యానర్ నుండి మార్చుకోవచ్చు.',
      tipHi: 'आप बाद में भी कभी अपनी भाषा बदल सकते हैं।',
    ),
    StoryStep(
      speaker: StorySpeaker.both,
      titleEn: 'Step 2: Pick What Fits Your Family',
      titleTe: 'దశ 2: మీ కుటుంబ అవసరాలు ఎంచుకోండి',
      titleHi: 'कदम 2: अपनी भूमिका चुनें',
      messageEn:
          'Are you a Farmer, Livestock Rearer, Student, or Village Citizen? You can pick more than one — VillageNova shapes your home screen around your choices.',
      messageTe:
          'మీరు రైతు, పాడి రైతు, విద్యార్థి లేదా గ్రామ పౌరులా? ఒకటి కంటే ఎక్కువ ఎంచుకోవచ్చు — మీ ఎంపిక ప్రకారం హోమ్ స్క్రీన్ మారుతుంది.',
      messageHi:
          'क्या आप किसान, पशुपालक, छात्र या ग्राम नागरिक हैं? आप एक से ज़्यादा विकल्प चुन सकते हैं!',
      tipEn: 'Tap a card once to select it (it pops in green) and tap again to unselect.',
      tipTe: 'కార్డ్‌ను ఒకసారి నొక్కితే ఎంపికవుతుంది, మళ్లీ నొక్కితే తొలగుతుంది.',
      tipHi: 'कार्ड पर एक बार टैप करके चुनें, दोबारा टैप करके हटाएँ।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Step 3: Set Up Your Field Profile',
      titleTe: 'దశ 3: మీ పొలం వివరాలు నమోదు చేయండి',
      titleHi: 'कदम 3: अपने खेत की जानकारी दें',
      messageEn:
          'Share your acres, soil type, water source, and main crop. This lets me calculate accurate seed, fertilizer, and scheme eligibility just for your land!',
      messageTe:
          'మీ ఎకరాలు, నేల రకం, నీటి వనరు, ప్రధాన పంట చెబితే — మీ భూమికి సరిపడే ఎరువులు, పంట దశలు, పథకాలు కచ్చితంగా చూపిస్తాను!',
      messageHi:
          'अपनी ज़मीन (एकड़), मिट्टी, सिंचाई और मुख्य फसल बताएँ — ताकि मैं सही खाद-पानी और सरकारी योजनाओं की सलाह दे सकूँ!',
      tipEn: 'Tap "Complete Setup" and we will walk you straight into your village dashboard.',
      tipTe: '"సెటప్ పూర్తి చేయండి" నొక్కితే నేరుగా మీ గ్రామ డ్యాష్‌బోర్డ్‌లోకి వెళ్తాము.',
      tipHi: '"सेटअप पूरा करें" दबाते ही आपका डैशबोर्ड खुल जाएगा।',
    ),
  ];

  /// 6-Chapter Full Interactive Story Tour launched from Home!
  static const List<StoryStep> _homeTourSteps = [
    StoryStep(
      speaker: StorySpeaker.both,
      titleEn: 'Chapter 1: Your Morning Village Board',
      titleTe: 'అధ్యాయం 1: మీ ఉదయపు గ్రామ బోర్డు',
      titleHi: 'अध्याय 1: आपका सुबह का ग्राम बोर्ड',
      messageEn:
          'Good day! Here on your Home screen, check today\'s weather advisory first, tick off your top 3 morning actions, and watch your weekly farm & herd progress bar grow.',
      messageTe:
          'శుభోదయం! ఈ హోమ్ స్క్రీన్‌లో ముందుగా ఈరోజు వాతావరణ హెచ్చరిక చూడండి, ముఖ్యమైన 3 పనులు పూర్తి చేయండి, మీ వారపు పురోగతిని గమనించండి.',
      messageHi:
          'नमस्कार! होम स्क्रीन पर पहले आज का मौसम देखें, अपने ज़रूरी काम पूरे करें और साप्ताहिक प्रगति देखें।',
      tipEn: 'Tap the Bell icon at top-right anytime to see urgent alerts and reminders.',
      tipTe: 'పైన కుడివైపు ఉన్న గంట బటన్ నొక్కితే ముఖ్యమైన హెచ్చరికలు కనిపిస్తాయి.',
      tipHi: 'ऊपर दाईं ओर घंटी आइकन दबाकर सभी ज़रूरी अलर्ट देखें।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Chapter 2: My Farm & Leaf Doctor',
      titleTe: 'అధ్యాయం 2: నా పొలం & ఆకు వైద్యుడు',
      titleHi: 'अध्याय 2: मेरा खेत और पत्ती डॉक्टर',
      messageEn:
          'Open "My Farm" to follow your crop week-by-week from sowing to harvest. Spot yellow spots or pests? Tap Leaf Doctor to scan or describe the leaf and get safe treatment steps!',
      messageTe:
          '"నా పొలం"లో విత్తనం నుండి కోత వరకు ప్రతి వారం పనులు చూస్తాము. ఆకులపై మచ్చలు లేదా పురుగులు కనిపిస్తే ఆకు వైద్యుడిని నొక్కి తక్షణ పరిష్కారం పొందండి!',
      messageHi:
          '"मेरा खेत" में बुवाई से कटाई तक हर हफ्ते के काम देखें। पत्तियों पर धब्बे या कीट दिखें तो पत्ती डॉक्टर से तुरंत इलाज जानें!',
      tipEn: 'Every completed crop task updates your harvest readiness score.',
      tipTe: 'ప్రతి పంట పని పూర్తి చేస్తే మీ కోత సిద్ధత స్కోర్ పెరుగుతుంది.',
      tipHi: 'हर काम पूरा करने पर आपकी फसल तैयारी बढ़ती है।',
      actionKey: 'myFarm',
      actionLabelEn: 'Visit My Farm with Raju',
      actionLabelTe: 'రాజుతో నా పొలం చూడండి',
      actionLabelHi: 'राजू के साथ मेरा खेत देखें',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Chapter 3: My Livestock & 1962 Vet',
      titleTe: 'అధ్యాయం 3: నా పశువులు & 1962 వెట్',
      titleHi: 'अध्याय 3: मेरे पशु और 1962 पशु चिकित्सक',
      messageEn:
          'In the Livestock tab inside My Space, log morning & evening milk litres for your cows and buffaloes, never miss an FMD/HS vaccine date, and tap the red 1962 Vet button in emergencies!',
      messageTe:
          'పాడి పశువుల విభాగంలో ఉదయం, సాయంత్రం పాల లీటర్లు నమోదు చేయండి, టీకాల తేదీలు గుర్తుంచుకోండి, అత్యవసరమైతే ఎరుపు 1962 వెట్ బటన్ నొక్కండి!',
      messageHi:
          'पशुपालन टैब में गाय-भैंस का रोज़ का दूध दर्ज करें, टीकाकरण की तारीख याद रखें और आपातकाल में 1962 पशु चिकित्सक को कॉल करें!',
      tipEn: 'Regular milk logging shows weekly trends and helps boost dairy income.',
      tipTe: 'రోజూ పాల లెక్క వేస్తే వారపు ఆదాయం స్పష్టంగా తెలుస్తుంది.',
      tipHi: 'रोज़ दूध लिखने से साप्ताहिक आय का पूरा हिसाब मिलता है।',
      actionKey: 'myLivestock',
      actionLabelEn: 'Open My Livestock',
      actionLabelTe: 'నా పశువులు తెరవండి',
      actionLabelHi: 'मेरे पशु खोलें',
    ),
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Chapter 4: Village Notices & Mandi Prices',
      titleTe: 'అధ్యాయం 4: గ్రామ నోటీసులు & మార్కెట్ ధరలు',
      titleHi: 'अध्याय 4: गाँव की सूचनाएँ और मंडी भाव',
      messageEn:
          'Before heading to the market or panchayat office, check "My Village" with me! Read verified gram sabha notices, water/power updates, and today\'s crop mandi prices.',
      messageTe:
          'మార్కెట్ లేదా పంచాయతీకి వెళ్లే ముందు నాతో కలిసి "నా గ్రామం" చూడండి! ధృవీకరించిన గ్రామ సభ నోటీసులు, నీరు/కరెంటు అప్‌డేట్లు, ఈరోజు మార్కెట్ ధరలు ఇక్కడే ఉంటాయి.',
      messageHi:
          'मंडी या पंचायत जाने से पहले "मेरा गाँव" ज़रूर देखें! प्रमाणित ग्राम सभा सूचनाएँ और आज के ताज़ा मंडी भाव यहीं मिलते हैं।',
      tipEn: 'Compare nearby mandi rates to pick the best day to sell your produce.',
      tipTe: 'సమీప మార్కెట్ ధరలు పోల్చి మంచి ధరకు పంట అమ్ముకోండి.',
      tipHi: 'आसपास के मंडी भाव तुलना करके सही दाम पर फसल बेचें।',
      actionKey: 'myVillage',
      actionLabelEn: 'Explore My Village',
      actionLabelTe: 'నా గ్రామం చూడండి',
      actionLabelHi: 'मेरा गाँव देखें',
    ),
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Chapter 5: 25 Schemes & Application Tracker',
      titleTe: 'అధ్యాయం 5: 25 ప్రభుత్వ పథకాలు & ట్రాకర్',
      titleHi: 'अध्याय 5: 25 सरकारी योजनाएँ और ट्रैकर',
      messageEn:
          'Never miss money you are eligible for! I organize 25 Central & State schemes like PM-KISAN, Rythu Bharosa, and PMFBY with document checklists and voice-read application status.',
      messageTe:
          'మీకు అర్హత ఉన్న పథకాలను అస్సలు మిస్ అవ్వకండి! PM-KISAN, రైతు భరోసా, PMFBY వంటి 25 పథకాల డాక్యుమెంట్ చెక్‌లిస్ట్ మరియు వాయిస్ స్టేటస్ ఇక్కడే ఉన్నాయి.',
      messageHi:
          'अपनी पात्र योजनाओं का पूरा लाभ लें! PM-KISAN, फसल बीमा जैसी 25 योजनाओं की कागज़ात सूची और आवेदन स्थिति मैं बोलकर भी सुनाती हूँ।',
      tipEn: 'Tick your Aadhaar, Passbook & Land records inside the checklist before visiting MeeSeva.',
      tipTe: 'మీసేవకు వెళ్లే ముందు ఆధార్, పాస్‌బుక్ చెక్‌లిస్ట్‌లో టిక్ చేసుకోండి.',
      tipHi: 'CSC जाने से पहले आधार और बैंक पासबुक चेकलिस्ट में ज़रूर जाँचें।',
      actionKey: 'schemes',
      actionLabelEn: 'Browse Govt Schemes',
      actionLabelTe: 'ప్రభుత్వ పథకాలు చూడండి',
      actionLabelHi: 'सरकारी योजनाएँ देखें',
    ),
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Chapter 6: Scholarships & Youth Careers',
      titleTe: 'అధ్యాయం 6: స్కాలర్‌షిప్‌లు & యువత ఉపాధి',
      titleHi: 'अध्याय 6: छात्रवृत्ति और युवा करियर',
      messageEn:
          'For school & college youth in your family, open "Learn" inside My Space! Match ePASS, NSP & AICTE Pragati scholarships, take today\'s 3-question bilingual quiz, and explore Agri-Polytechnic & Agri-Drone ITI tracks.',
      messageTe:
          'మీ కుటుంబంలోని విద్యార్థులు, యువత కోసం "నా స్థలం"లోని "విద్య" ట్యాబ్ తెరవండి! ePASS, NSP స్కాలర్‌షిప్‌లు, రోజువారీ క్విజ్ మరియు వ్యవసాయ పాలిటెక్నిక్ కోర్సులు ఇక్కడే ఉన్నాయి.',
      messageHi:
          'परिवार के छात्रों और युवाओं के लिए "शिक्षा" टैब खोलें! ePASS, NSP छात्रवृत्ति, रोज़ का द्विभाषी क्विज़ और एग्री-ड्रोन ITI ट्रैक यहीं मिलेंगी।',
      tipEn: 'Tap the speaker button on any scholarship to get a Telugu/Hindi voice reminder before the deadline!',
      tipTe: 'ఏ స్కాలర్‌షిప్‌కైనా స్పీకర్ బటన్ నొక్కి తెలుగు వాయిస్ రిమైండర్ సెట్ చేసుకోండి!',
      tipHi: 'अंतिम तिथि से पहले वॉइस रिमाइंडर सेट करने के लिए स्पीकर बटन दबाएँ!',
      actionKey: 'myEducation',
      actionLabelEn: 'Open Education & Scholarships',
      actionLabelTe: 'విద్య & స్కాలర్‌షిప్‌లు తెరవండి',
      actionLabelHi: 'शिक्षा व छात्रवृत्ति खोलें',
    ),
    StoryStep(
      speaker: StorySpeaker.both,
      titleEn: 'Chapter 7: Talk to Us Anytime!',
      titleTe: 'అధ్యాయం 7: ఎప్పుడైనా మాతో మాట్లాడండి!',
      titleHi: 'अध्याय 7: कभी भी हमसे बात करें!',
      messageEn:
          'Have any question about yellow leaves, buffalo feed, weather, or subsidies? Tap the golden Voice Microphone button or "Ask" tab and speak in Telugu, Hindi, or English!',
      messageTe:
          'పంట వ్యాధులు, పశువుల దాణా, వాతావరణం లేదా పథకాలపై ఏ సందేహం ఉన్నా బంగారు మైక్ బటన్ నొక్కి తెలుగు, హిందీ లేదా ఇంగ్లీష్‌లో అడగండి!',
      messageHi:
          'फसल, पशु आहार, मौसम या सब्सिडी पर कोई भी सवाल हो — सुनहरा माइक बटन दबाएँ और अपनी भाषा में बोलकर पूछें!',
      tipEn: 'Tap the "Raju & Lakshmi" pill at the top of any screen whenever you want a quick guide.',
      tipTe: 'ఏ స్క్రీన్‌లోనైనా పైన ఉన్న "రాజు & లక్ష్మి" బటన్ నొక్కి సహాయం పొందవచ్చు.',
      tipHi: 'किसी भी स्क्रीन पर ऊपर "राजू और लक्ष्मी" बटन दबाकर मार्गदर्शन पाएँ।',
      actionKey: 'ask',
      actionLabelEn: 'Chat with Raju & Lakshmi',
      actionLabelTe: 'రాజు & లక్ష్మిని అడగండి',
      actionLabelHi: 'राजू और लक्ष्मी से पूछें',
    ),
  ];

  static const List<StoryStep> _myFarmSteps = [
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Track Your Crop Stage-by-Stage',
      titleTe: 'మీ పంట దశలను క్రమంగా అనుసరించండి',
      titleHi: 'अपनी फसल के हर चरण पर नज़र रखें',
      messageEn:
          'Here I show your active crop timeline — sowing, irrigation, top-dressing, pest watch, and harvest. Tap any task checkbox to mark it done and keep your field on schedule!',
      messageTe:
          'ఇక్కడ విత్తనం, నీరు, ఎరువులు, పురుగుల నివారణ మరియు కోత దశలు కనిపిస్తాయి. పని పూర్తవగానే చెక్‌బాక్స్ నొక్కి టిక్ చేయండి!',
      messageHi:
          'यहाँ बुवाई, सिंचाई, खाद, कीट निगरानी और कटाई की पूरी समय-सारिणी है। काम पूरा होते ही उस पर टिक करें!',
      tipEn: 'Switch to the "Livestock" tab at the top to manage your dairy cattle and goats.',
      tipTe: 'పైన ఉన్న "పశువులు" ట్యాబ్ నొక్కి మీ ఆవులు, గేదెలు, మేకల వివరాలు చూడండి.',
      tipHi: 'ऊपर "पशुपालन" टैब दबाकर अपनी गाय, भैंस और बकरियों का हिसाब देखें।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Use Leaf Doctor for Spot & Pest Checks',
      titleTe: 'ఆకుల మచ్చలకు "ఆకు వైద్యుడు" వాడండి',
      titleHi: 'पत्ती के दाग-कीट के लिए पत्ती डॉक्टर',
      messageEn:
          'Notice curled leaves, brown spots, or stem borer signs? Open the Leaf Doctor card to inspect symptoms and get organic + safe dosage remedies before the disease spreads.',
      messageTe:
          'ఆకులు ముడుచుకున్నా, పసుపు మచ్చలు కనిపించినా ఆకు వైద్యుడు కార్డ్ తెరవండి — వ్యాధి వ్యాపించకముందే సురక్షిత మందు మోతాదు చెబుతాను.',
      messageHi:
          'पत्ते मुड़ रहे हों या भूरे धब्बे दिखें तो पत्ती डॉक्टर खोलें — बीमारी फैलने से पहले सही और सुरक्षित उपचार मिलेगा।',
      tipEn: 'Always spray in early morning or late afternoon when winds are calm.',
      tipTe: 'గాలి తక్కువగా ఉన్న ఉదయం లేదా సాయంత్రం వేళల్లోనే మందు పిచికారీ చేయండి.',
      tipHi: 'दवा का छिड़काव हमेशा सुबह या शाम को शांत हवा में करें।',
    ),
  ];

  static const List<StoryStep> _myLivestockSteps = [
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Your Digital Dairy & Herd Register',
      titleTe: 'మీ డిజిటల్ పాడి & పశువుల పుస్తకం',
      titleHi: 'आपकी डिजिटल डेयरी और पशु डायरी',
      messageEn:
          'Add each cow, buffalo, goat, or poultry flock here. Tap "+ Log Milk" every morning and evening to record litres and fat % — I will total your daily yield automatically!',
      messageTe:
          'మీ ప్రతి ఆవు, గేదె లేదా మేకను ఇక్కడ చేర్చండి. ఉదయం, సాయంత్రం "+ పాలు నమోదు" నొక్కి లీటర్లు, ఫ్యాట్ రాస్తే రోజువారీ లెక్క ఆటోమేటిక్‌గా వస్తుంది!',
      messageHi:
          'अपनी हर गाय, भैंस या बकरी को यहाँ जोड़ें। रोज़ सुबह-शाम दूध और फैट दर्ज करें — मैं कुल उत्पादन अपने आप जोड़ दूँगा!',
      tipEn: 'Tap any animal card to view its vaccination schedule and health notes.',
      tipTe: 'ఏ పశువు కార్డ్‌నైనా నొక్కితే దాని టీకాల పట్టిక మరియు ఆరోగ్య వివరాలు కనిపిస్తాయి.',
      tipHi: 'किसी भी पशु कार्ड पर टैप करके उसके टीकों और सेहत का रिकॉर्ड देखें।',
    ),
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Timely Vaccines & 1962 Vet Helpline',
      titleTe: 'సమయానికి టీకాలు & 1962 వెట్ హెల్ప్‌లైన్',
      titleHi: 'समय पर टीकाकरण और 1962 हेल्पलाइन',
      messageEn:
          'Watch the Due / Overdue badges for FMD, HS, and BQ vaccines. If any animal stops eating or gets fever, tap the red "1962 Vet Helpline" banner for immediate government mobile vet support!',
      messageTe:
          'FMD, HS, BQ టీకాల గడువు బ్యాడ్జీలను గమనించండి. పశువు మేత మానేసినా, జ్వరం వచ్చినా ఎరుపు "1962 వెట్" బటన్ నొక్కి వెంటనే ప్రభుత్వ పశు వైద్యుడిని పిలవండి!',
      messageHi:
          'FMD, HS और BQ टीकों की तारीख ध्यान रखें। पशु बीमार दिखे तो लाल "1962 पशु चिकित्सक" बटन दबाकर तुरंत मोबाइल वेट वैन बुलाएँ!',
      tipEn: 'Mark each vaccination "Done" after the vet visits to auto-schedule the next booster.',
      tipTe: 'టీకా వేయించిన తర్వాత "పూర్తయింది" నొక్కితే తదుపరి తేదీ స్వయంగా సెట్ అవుతుంది.',
      tipHi: 'टीका लगवाने के बाद "पूर्ण" दबाएँ ताकि अगली तारीख अपने आप तय हो जाए।',
    ),
  ];

  static const List<StoryStep> _myEducationSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Match Rural Scholarships Instantly',
      titleTe: 'మీకు సరిపడే స్కాలర్‌షిప్‌లు వెంటనే చూడండి',
      titleHi: 'अपनी पात्र छात्रवृत्ति तुरंत जानें',
      messageEn:
          'Set your class (10th, Inter, Diploma, or Degree) at top! I automatically check ePASS, NSP, PM-YASASVI, NMMS, and AICTE Pragati (₹50,000/yr for girls) and alert you before closing dates.',
      messageTe:
          'పైన మీ తరగతి (10వ, ఇంటర్, డిప్లొమా లేదా డిగ్రీ) ఎంచుకోండి! ePASS, NSP, PM-YASASVI, బాలికల ప్రగతి స్కాలర్‌షిప్ అర్హతను నేనే సరిచూసి గడువుకు ముందే గుర్తుచేస్తాను.',
      messageHi:
          'ऊपर अपनी कक्षा चुनें! मैं ePASS, NSP, PM-YASASVI और बालिका प्रगति छात्रवृत्ति की पात्रता जाँचकर समय पर याद दिलाती हूँ।',
      tipEn: 'Tap "Voice Alert" on any scholarship to add a Telugu/Hindi voice reminder to your bell inbox!',
      tipTe: 'ఏ స్కాలర్‌షిప్‌పైనైనా "వాయిస్ అలర్ట్" నొక్కి మీ గంట ఇన్‌బాక్స్‌లో రిమైండర్ సేవ్ చేయండి!',
      tipHi: 'किसी भी छात्रवृत्ति पर "वॉइस अलर्ट" दबाकर रिमाइंडर सेव करें!',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Practice Quiz & Agri-Career Tracks',
      titleTe: 'రోజువారీ క్విజ్ & వ్యవసాయ ఉపాధి కోర్సులు',
      titleHi: 'दैनिक क्विज़ और ग्रामीण करियर ट्रैक',
      messageEn:
          'Spend 3 minutes on our bilingual Daily Practice Quiz to grow your study streak, and explore 40% Farmer Quota seats in PJTSAU Agri-Polytechnic and free PMKVY Agri-Drone Pilot training!',
      messageTe:
          'రోజూ 3 నిమిషాలు ద్విభాషా క్విజ్ ఆడి మీ స్ట్రీక్ పెంచుకోండి — PJTSAU వ్యవసాయ పాలిటెక్నిక్ 40% రైతు కోటా మరియు ఉచిత అగ్రి-డ్రోన్ శిక్షణ వివరాలు చూడండి!',
      messageHi:
          'रोज़ 3 मिनट का द्विभाषी क्विज़ खेलकर स्ट्रीक बढ़ाएँ और एग्री-पॉलिटेक्निक व मुफ़्त एग्री-ड्रोन ट्रेनिंग ट्रैक देखें!',
      tipEn: 'Tick your Study Milestones below to earn XP and keep your Aadhaar/MeeSeva docs exam-ready.',
      tipTe: 'కింద ఉన్న స్టడీ మైలురాళ్లను టిక్ చేసి XP పొందండి మరియు మీసేవ పత్రాలు సిద్ధం చేసుకోండి.',
      tipHi: 'नीचे दिए स्टडी माइलस्टोन टिक करें और XP जीतें।',
    ),
  ];

  static const List<StoryStep> _myVillageSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Verified Gram Panchayat & Alerts',
      titleTe: 'ధృవీకరించిన గ్రామ పంచాయతీ వార్తలు',
      titleHi: 'प्रमाणित ग्राम पंचायत और अलर्ट',
      messageEn:
          'Every notice here is organized by category — Gram Sabha meetings, water supply timing, power outages, and cyclone or storm alerts — so you never rely on rumors.',
      messageTe:
          'గ్రామ సభ సమావేశాలు, తాగునీటి సమయాలు, కరెంటు కోతలు, తుఫాను హెచ్చరికలు — అన్నీ ఇక్కడ నమ్మకంగా, వర్గాల వారీగా చూపిస్తాను.',
      messageHi:
          'ग्राम सभा बैठकें, पानी-बिजली का समय और मौसम चेतावनियाँ — सब कुछ यहाँ भरोसेमंद तरीके से श्रेणी के अनुसार मिलता है।',
      tipEn: 'Use the filter chips at the top to jump straight to Emergency or Agriculture notices.',
      tipTe: 'పైన ఉన్న ఫిల్టర్ చిప్స్ నొక్కి అత్యవసర లేదా వ్యవసాయ వార్తలను వెంటనే చూడండి.',
      tipHi: 'ऊपर दिए फ़िल्टर बटन से आपातकाल या कृषि सूचनाएँ तुरंत छाँटें।',
    ),
    StoryStep(
      speaker: StorySpeaker.raju,
      titleEn: 'Check Live Mandi Prices Before Selling',
      titleTe: 'అమ్మే ముందు మార్కెట్ ధరలు చూడండి',
      titleHi: 'फसल बेचने से पहले मंडी भाव जानें',
      messageEn:
          'Check today\'s modal price per quintal for Paddy, Cotton, Chilli, Turmeric, and Vegetables across nearby APMC mandis so you get the best bargain for your harvest!',
      messageTe:
          'సమీప మార్కెట్లలో వరి, పత్తి, మిర్చి, పసుపు మరియు కూరగాయల క్వింటాల్ ధరలు చూసి మంచి ధర ఉన్న రోజున అమ్ముకోండి!',
      messageHi:
          'धान, कपास, मिर्च, हल्दी और सब्ज़ियों के ताज़ा मंडी भाव देखकर अपनी उपज का सबसे अच्छा दाम पाएँ!',
      tipEn: 'Green upward arrows show prices rising compared to yesterday.',
      tipTe: 'ఆకుపచ్చ పై బాణం నిన్నటికంటే ధర పెరిగిందని చూపిస్తుంది.',
      tipHi: 'हरा ऊपर का तीर बताता है कि कल से भाव बढ़ा है।',
    ),
  ];

  static const List<StoryStep> _schemesSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Find Schemes Made For Your Family',
      titleTe: 'మీ కుటుంబానికి సరిపడే పథకాలు కనుగొనండి',
      titleHi: 'अपने परिवार के लिए सही योजनाएँ खोजें',
      messageEn:
          'Browse 25 Central & State schemes by category — Agriculture, Livestock, Education, Women, and Health. Tap any scheme card to see benefits, eligibility, and required documents!',
      messageTe:
          'వ్యవసాయం, పాడి, విద్య, మహిళలు, ఆరోగ్యం వారీగా 25 ప్రభుత్వ పథకాలు చూడండి. ఏ పథకాన్నైనా నొక్కి లాభాలు, అర్హత, కావాల్సిన పత్రాలు తెలుసుకోండి!',
      messageHi:
          'कृषि, पशुपालन, शिक्षा, महिला और स्वास्थ्य के अनुसार 25 योजनाएँ देखें। किसी भी कार्ड पर टैप करके लाभ और ज़रूरी कागज़ात जानें!',
      tipEn: 'Use the "Track Applications" button at top-right to monitor your submitted forms.',
      tipTe: 'మీరు దరఖాస్తు చేసిన పథకాల స్థితి చూడటానికి పైన ఉన్న "ట్రాకర్" బటన్ నొక్కండి.',
      tipHi: 'अपने आवेदन की स्थिति देखने के लिए ऊपर "ट्रैकर" बटन दबाएँ।',
    ),
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Smart Document Checklist',
      titleTe: 'స్మార్ట్ డాక్యుమెంట్ చెక్‌లిస్ట్',
      titleHi: 'स्मार्ट दस्तावेज़ चेकलिस्ट',
      messageEn:
          'Inside every scheme, tick off documents you already have (Aadhaar, Land Passbook, Bank Account, Caste/Income Certificate). I will highlight what is still missing before you go to MeeSeva!',
      messageTe:
          'ప్రతి పథకంలో మీ దగ్గర ఉన్న ఆధార్, పట్టాదార్ పాస్‌బుక్, బ్యాంక్ పుస్తకం టిక్ చేయండి — ఇంకా ఏం కావాలో నేను ముందే గుర్తుచేస్తాను!',
      messageHi:
          'जो कागज़ात आपके पास हैं उन्हें टिक करें — CSC केंद्र जाने से पहले मैं बता दूँगी कि कौन-सा कागज़ अभी बाकी है!',
      tipEn: 'Tap "Apply / Track This Scheme" to save it directly into your Application Tracker.',
      tipTe: 'పథకాన్ని మీ ట్రాకర్‌లో సేవ్ చేయడానికి "దరఖాస్తు / ట్రాక్ చేయండి" నొక్కండి.',
      tipHi: 'आवेदन को ट्रैक करने के लिए "ट्रैक करें" बटन दबाएँ।',
    ),
  ];

  static const List<StoryStep> _schemeTrackerSteps = [
    StoryStep(
      speaker: StorySpeaker.lakshmi,
      titleEn: 'Follow Every Step Until Money Arrives',
      titleTe: 'డబ్బు ఖాతాలో పడే వరకు ప్రతి దశ చూడండి',
      titleHi: 'राशि खाते में आने तक हर चरण ट्रैक करें',
      messageEn:
          'See all your active applications in one clear timeline: Applied → Document Check → Officer Verification → Sanctioned → Disbursed. Tap the speaker icon and I will read your status aloud!',
      messageTe:
          'దరఖాస్తు → పత్రాల పరిశీలన → అధికారి ధృవీకరణ → మంజూరు → ఖాతాలో జమ వరకు స్పష్టంగా చూడండి. స్పీకర్ బటన్ నొక్కితే నేనే చదివి వినిపిస్తాను!',
      messageHi:
          'आवेदन → जाँच → स्वीकृति → भुगतान तक हर चरण देखें। स्पीकर आइकन दबाएँ और मैं पूरी स्थिति बोलकर सुनाऊँगी!',
      tipEn: 'Tap "+ Add Application" to log a new scheme receipt number anytime.',
      tipTe: 'కొత్త దరఖాస్తు రసీదు నంబర్ జోడించడానికి "+ దరఖాస్తు చేర్చండి" నొక్కండి.',
      tipHi: 'नया आवेदन रसीद नंबर जोड़ने के लिए "+ जोड़ें" बटन दबाएँ।',
    ),
  ];

  static const List<StoryStep> _askSteps = [
    StoryStep(
      speaker: StorySpeaker.both,
      titleEn: 'Ask Raju & Lakshmi Anything!',
      titleTe: 'రాజు & లక్ష్మిని ఏదైనా అడగండి!',
      titleHi: 'राजू और लक्ष्मी से कुछ भी पूछें!',
      messageEn:
          'Type your question or tap the microphone to speak in Telugu, Hindi, or English! Ask Raju about crop yellowing, fertilizer doses, or milk yield — and ask Lakshmi about schemes, documents, or mandi rates.',
      messageTe:
          'తెలుగు, హిందీ లేదా ఇంగ్లీష్‌లో టైప్ చేయండి లేదా మైక్ నొక్కి మాట్లాడండి! పంటలు, ఎరువులు, పాడి గురించి రాజును — పథకాలు, పత్రాలు, ధరల గురించి లక్ష్మిని అడగండి.',
      messageHi:
          'अपनी भाषा में लिखें या माइक दबाकर बोलें! खेती, खाद और डेयरी के लिए राजू से — और योजनाओं, कागज़ात व मंडी भाव के लिए लक्ष्मी से पूछें।',
      tipEn: 'Tap any suggested question chip below to start an instant conversation.',
      tipTe: 'కింద ఉన్న సూచన ప్రశ్నలలో దేనినైనా నొక్కి వెంటనే సమాధానం పొందండి.',
      tipHi: 'नीचे दिए किसी भी सुझाव प्रश्न पर टैप करके तुरंत जवाब पाएँ।',
    ),
  ];

  /// Interactive "Tap a Question" quick topics available inside the Raju & Lakshmi Story Modal!
  static const List<QuickStoryTopic> quickTopics = [
    QuickStoryTopic(
      id: 'leaf',
      speaker: StorySpeaker.raju,
      chipEn: 'Yellow leaves?',
      chipTe: 'ఆకులు పసుపుగా ఉన్నాయా?',
      chipHi: 'पत्ते पीले पड़ रहे हैं?',
      step: StoryStep(
        speaker: StorySpeaker.raju,
        titleEn: 'Raju\'s Quick Leaf Check',
        titleTe: 'రాజు ఆకు పరీక్ష చిట్కా',
        titleHi: 'राजू की पत्ती जाँच सलाह',
        messageEn:
            'Open "My Space" → "My Farm" → tap the Leaf Doctor card! Select your crop symptom (yellow edges, brown spots, or pests) to get immediate organic and safe spray dosage.',
        messageTe:
            '"నా స్థలం" → "నా పొలం" → "ఆకు వైద్యుడు" నొక్కండి! మీ పంట ఆకు లక్షణాన్ని ఎంచుకుంటే వెంటనే సురక్షిత మందు మరియు మోతాదు చెబుతాను.',
        messageHi:
            '"मेरा स्थान" → "मेरा खेत" → "पत्ती डॉक्टर" खोलें! लक्षण चुनते ही सुरक्षित जैविक व दवा उपचार मिल जाएगा।',
        tipEn: 'Check underside of leaves in morning sunlight for tiny insects before spraying.',
        tipTe: 'మందు కొట్టే ముందు ఉదయం ఎండలో ఆకు కింద చిన్న పురుగులు ఉన్నాయో చూడండి.',
        tipHi: 'छिड़काव से पहले सुबह पत्ते के नीचे कीट ज़रूर जाँचें।',
        actionKey: 'myFarm',
        actionLabelEn: 'Go to My Farm',
        actionLabelTe: 'నా పొలం తెరవండి',
        actionLabelHi: 'मेरा खेत खोलें',
      ),
    ),
    QuickStoryTopic(
      id: 'milk',
      speaker: StorySpeaker.raju,
      chipEn: 'Log milk / 1962 Vet',
      chipTe: 'పాలు / 1962 వెట్',
      chipHi: 'दूध / 1962 डॉक्टर',
      step: StoryStep(
        speaker: StorySpeaker.raju,
        titleEn: 'Daily Milk & Emergency 1962 Vet',
        titleTe: 'రోజువారీ పాలు & 1962 పశు వైద్యుడు',
        titleHi: 'रोज़ का दूध और 1962 पशु चिकित्सक',
        messageEn:
            'Go to "My Space" and tap the "Livestock" switch at top! Tap "+ Log Milk" to save morning/evening litres, or tap the red 1962 Helpline card if an animal needs urgent vet care.',
        messageTe:
            '"నా స్థలం"లో పైన ఉన్న "పశువులు" ట్యాబ్ నొక్కండి! "+ పాలు నమోదు"తో ఉదయం/సాయంత్రం లీటర్లు రాయండి, అత్యవసరమైతే ఎరుపు 1962 వెట్ బటన్ నొక్కండి.',
        messageHi:
            '"मेरा स्थान" में ऊपर "पशुपालन" टैब चुनें! "+ दूध दर्ज करें" दबाएँ या आपातकाल में लाल 1962 बटन दबाएँ।',
        tipEn: 'Clean drinking water and mineral mixture boost milk fat % naturally.',
        tipTe: 'శుభ్రమైన నీరు, మినరల్ మిక్చర్ ఇస్తే పాల ఫ్యాట్ శాతం పెరుగుతుంది.',
        tipHi: 'साफ़ पानी और मिनरल मिक्सचर से दूध में फैट स्वाभाविक रूप से बढ़ता है।',
        actionKey: 'myLivestock',
        actionLabelEn: 'Open My Livestock',
        actionLabelTe: 'నా పశువులు తెరవండి',
        actionLabelHi: 'मेरे पशु खोलें',
      ),
    ),
    QuickStoryTopic(
      id: 'schemes',
      speaker: StorySpeaker.lakshmi,
      chipEn: 'PM-KISAN & Schemes',
      chipTe: 'PM-KISAN & పథకాలు',
      chipHi: 'PM-KISAN व योजनाएँ',
      step: StoryStep(
        speaker: StorySpeaker.lakshmi,
        titleEn: 'Lakshmi\'s Scheme Checklist Trick',
        titleTe: 'లక్ష్మి పథకాల చెక్‌లిస్ట్ చిట్కా',
        titleHi: 'लक्ष्मी की योजना चेकलिस्ट',
        messageEn:
            'Open the "Schemes" tab at the bottom, filter by "Agriculture" or "Livestock", and tap PM-KISAN or Rythu Bharosa. Tick your Aadhaar & Passbook, then tap Track to get voice status updates!',
        messageTe:
            'కింద ఉన్న "పథకాలు" ట్యాబ్ తెరిచి PM-KISAN లేదా రైతు భరోసా ఎంచుకోండి. ఆధార్, పాస్‌బుక్ టిక్ చేసి ట్రాకర్‌లో సేవ్ చేస్తే వాయిస్ అప్‌డేట్లు వస్తాయి!',
        messageHi:
            'नीचे "योजनाएँ" टैब खोलें, PM-KISAN या फसल बीमा चुनें, अपने दस्तावेज़ टिक करें और ट्रैकर में सेव करें!',
        tipEn: 'Keep your mobile number linked with Aadhaar for smooth DBT direct bank credit.',
        tipTe: 'నేరుగా బ్యాంకులో డబ్బు పడాలంటే ఆధార్‌కు మొబైల్ నంబర్ లింక్ ఉంచుకోండి.',
        tipHi: 'सीधे खाते में पैसे आने के लिए आधार से मोबाइल नंबर जुड़ा रखें।',
        actionKey: 'schemes',
        actionLabelEn: 'Open Schemes',
        actionLabelTe: 'పథకాలు తెరవండి',
        actionLabelHi: 'योजनाएँ खोलें',
      ),
    ),
    QuickStoryTopic(
      id: 'mandi',
      speaker: StorySpeaker.lakshmi,
      chipEn: 'Mandi & Notices',
      chipTe: 'మార్కెట్ & నోటీసులు',
      chipHi: 'मंडी भाव व सूचना',
      step: StoryStep(
        speaker: StorySpeaker.lakshmi,
        titleEn: 'Daily Mandi Rates & Gram Sabha',
        titleTe: 'రోజువారీ మార్కెట్ ధరలు & గ్రామ సభ',
        titleHi: 'ताज़ा मंडी भाव और ग्राम सभा',
        messageEn:
            'Tap the "Village" tab at the bottom to read verified panchayat notices and compare today\'s Mandi prices across nearby markets before transporting your produce.',
        messageTe:
            'కింద ఉన్న "గ్రామం" ట్యాబ్ నొక్కి ధృవీకరించిన పంచాయతీ వార్తలు మరియు సమీప మార్కెట్ ధరలను పోల్చి చూడండి.',
        messageHi:
            'नीचे "गाँव" टैब दबाकर प्रमाणित पंचायत सूचनाएँ और आसपास की मंडियों के आज के भाव देखें।',
        tipEn: 'Red alert badges highlight severe weather, power, or water announcements first.',
        tipTe: 'ఎరుపు బ్యాడ్జీలు ముఖ్యమైన వాతావరణ, నీరు, కరెంటు హెచ్చరికలను ముందుగా చూపిస్తాయి.',
        tipHi: 'लाल बैज सबसे पहले मौसम, पानी या बिजली के ज़रूरी अलर्ट दिखाते हैं।',
        actionKey: 'myVillage',
        actionLabelEn: 'Open My Village',
        actionLabelTe: 'నా గ్రామం తెరవండి',
        actionLabelHi: 'मेरा गाँव खोलें',
      ),
    ),
    QuickStoryTopic(
      id: 'education',
      speaker: StorySpeaker.lakshmi,
      chipEn: 'Scholarships & Jobs',
      chipTe: 'స్కాలర్‌షిప్ & ఉద్యోగం',
      chipHi: 'छात्रवृत्ति व करियर',
      step: StoryStep(
        speaker: StorySpeaker.lakshmi,
        titleEn: 'Scholarships & Rural Youth Careers',
        titleTe: 'స్కాలర్‌షిప్‌లు & యువత ఉపాధి మార్గాలు',
        titleHi: 'छात्रवृत्ति और ग्रामीण युवा करियर',
        messageEn:
            'Open "My Space" → tap the "🎓 Learn" tab! Update your class or toggle Girl Student to unlock AICTE Pragati (₹50k/yr), ePASS, NSP, daily bilingual quiz, and free Agri-Drone / Polytechnic courses.',
        messageTe:
            '"నా స్థలం" → "🎓 విద్య" ట్యాబ్ తెరవండి! ePASS, NSP, బాలికల ప్రగతి (₹50,000), రోజువారీ క్విజ్ మరియు ఉచిత అగ్రి-డ్రోన్/పాలిటెక్నిక్ కోర్సులు ఇక్కడే ఉన్నాయి.',
        messageHi:
            '"मेरा स्थान" → "🎓 शिक्षा" टैब खोलें! ePASS, NSP, बालिका प्रगति छात्रवृत्ति, दैनिक क्विज़ और मुफ़्त एग्री-ड्रोन कोर्स यहीं हैं।',
        tipEn: 'Always complete NSP One-Time Registration (OTR) with an Aadhaar-linked bank passbook.',
        tipTe: 'ఆధార్ లింక్ ఉన్న బ్యాంక్ పాస్‌బుక్‌తో NSP OTR ముందుగానే పూర్తి చేయండి.',
        tipHi: 'आधार लिंक बैंक पासबुक के साथ NSP OTR समय से पहले पूरा करें।',
        actionKey: 'myEducation',
        actionLabelEn: 'Open Learn & Scholarships',
        actionLabelTe: 'విద్య & స్కాలర్‌షిప్ తెరవండి',
        actionLabelHi: 'शिक्षा व छात्रवृत्ति खोलें',
      ),
    ),
  ];
}
