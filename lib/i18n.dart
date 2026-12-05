import 'data/models.dart';

/// UI strings in English, Malayalam and Hindi.
class S {
  final Lang lang;
  const S(this.lang);

  String _t(String en, String ml, String hi) => switch (lang) { Lang.en => en, Lang.ml => ml, Lang.hi => hi };

  String get appName => _t('Theyyam Calendar', 'തെയ്യം കലണ്ടർ', 'थेय्यम कैलेंडर');
  String get tagline => _t('Festivals of North Malabar', 'വടക്കേ മലബാറിലെ തെയ്യം ഉത്സവങ്ങൾ', 'उत्तर मालाबार के उत्सव');
  String get search => _t('Search Theyyam, Kavu or Place', 'തെയ്യം, കാവ്, സ്ഥലം തിരയുക', 'थेय्यम, कावु या स्थान खोजें');
  String get home => _t('Home', 'ഹോം', 'होम');
  String get calendar => _t('Calendar', 'കലണ്ടർ', 'कैलेंडर');
  String get explore => _t('Explore', 'കണ്ടെത്തുക', 'खोजें');
  String get saved => _t('Saved', 'സേവ് ചെയ്തവ', 'सहेजे गए');
  String get theyyams => _t('Theyyams', 'തെയ്യങ്ങൾ', 'थेय्यम');
  String get kavus => _t('Kavus', 'കാവുകൾ', 'कावु');
  String get places => _t('Places', 'സ്ഥലങ്ങൾ', 'स्थान');
  String get festivals => _t('Festivals', 'ഉത്സവങ്ങൾ', 'उत्सव');
  String get today => _t('Today', 'ഇന്ന്', 'आज');
  String get tomorrow => _t('Tomorrow', 'നാളെ', 'कल');
  String get happeningToday => _t('Happening today', 'ഇന്ന് നടക്കുന്നവ', 'आज हो रहे हैं');
  String get upcoming => _t('Upcoming Festivals', 'വരാനിരിക്കുന്ന ഉത്സവങ്ങൾ', 'आगामी उत्सव');
  String get thisWeek => _t('This week', 'ഈ ആഴ്ച', 'इस सप्ताह');
  String get viewAll => _t('View all', 'എല്ലാം', 'सभी देखें');
  String get season => _t('Theyyam Season', 'തെയ്യക്കാലം', 'थेय्यम सीज़न');
  String get seasonMonths => _t('Thulam – Edavam · Oct – May', 'തുലാം – ഇടവം', 'तुलाम – इडवम · अक्टूबर – मई');
  String festivalsCount(int n) => _t('$n festival${n == 1 ? '' : 's'}', '$n ഉത്സവങ്ങൾ', '$n उत्सव');
  String theyyamCount(int n) => _t('$n Theyyam${n == 1 ? '' : 's'}', '$n തെയ്യങ്ങൾ', '$n थेय्यम');
  String liveNow(int n) => _t('$n kaliyattams today', 'ഇന്ന് $n കളിയാട്ടങ്ങൾ', 'आज $n कलियाट्टम');
  String get festivalCalendar => _t('Festival Calendar', 'ഉത്സവ കലണ്ടർ', 'उत्सव कैलेंडर');
  String get festivalsOn => _t('Festivals on', 'ഉത്സവങ്ങൾ', 'उत्सव');
  String get noFestivalsDay => _t('No Theyyam festivals listed for this day.', 'ഈ ദിവസം തെയ്യം ഉത്സവങ്ങളൊന്നുമില്ല.', 'इस दिन कोई थेय्यम उत्सव नहीं है।');
  String get browseByDate => _t('Browse Theyyam festivals by date', 'തീയതി പ്രകാരം തെയ്യം ഉത്സവങ്ങൾ', 'तारीख के अनुसार थेय्यम उत्सव');
  String get discover => _t('Discover Theyyams, Kavus and Places', 'തെയ്യങ്ങൾ, കാവുകൾ, സ്ഥലങ്ങൾ', 'थेय्यम, कावु और स्थान');
  String get getDirections => _t('Directions', 'വഴി കാണുക', 'रास्ता देखें');
  String get remindMe => _t('Remind Me', 'ഓർമ്മിപ്പിക്കുക', 'याद दिलाएं');
  String get reminderOn => _t('Reminder on', 'ഓർമ്മപ്പെടുത്തൽ ഓൺ', 'रिमाइंडर चालू');
  String get share => _t('Share', 'ഷെയർ', 'शेयर');
  String get schedule => _t('Schedule', 'സമയക്രമം', 'कार्यक्रम');
  String day(int n) => _t('Day $n', 'ദിവസം $n', 'दिन $n');
  String get notice => _t('Notice', 'അറിയിപ്പ്', 'सूचना');
  String get about => _t('About the festival', 'ഉത്സവത്തെ കുറിച്ച്', 'उत्सव के बारे में');
  String get malayalamDate => _t('Malayalam calendar', 'മലയാള തീയതി', 'मलयालम कैलेंडर');
  String get nakshatram => _t('Nakshatram', 'നക്ഷത്രം', 'नक्षत्र');
  String get readOnWiki => _t('Read on Theyyam Wiki', 'തെയ്യം വിക്കിയിൽ വായിക്കുക', 'थेय्यम विकी पर पढ़ें');
  String appearsIn(int n) => _t('Performed at $n upcoming festival${n == 1 ? '' : 's'}', '$n ഉത്സവങ്ങളിൽ കെട്ടിയാടുന്നു', '$n आगामी उत्सवों में');
  String get nothingSaved => _t('Nothing saved yet', 'ഒന്നും സേവ് ചെയ്തിട്ടില്ല', 'अभी कुछ सहेजा नहीं गया');
  String get nothingSavedHint => _t('Tap the bookmark on any festival or Theyyam to keep it here.', 'ഏതെങ്കിലും ഉത്സവത്തിലോ തെയ്യത്തിലോ ബുക്ക്മാർക്ക് അമർത്തുക.', 'किसी भी उत्सव या थेय्यम पर बुकमार्क दबाएं।');
  String get noResults => _t('No matches. Try a kavu, Theyyam or place name.', 'ഫലങ്ങളില്ല. മറ്റൊരു പേര് ശ്രമിക്കുക.', 'कोई परिणाम नहीं। कोई और नाम आज़माएं।');
  String get searchPrompt => _t('Search across all festivals', 'എല്ലാ ഉത്സവങ്ങളിലും തിരയുക', 'सभी उत्सवों में खोजें');
  String get language => _t('Language', 'ഭാഷ', 'भाषा');
  String get updateReady => _t('The update is ready to install.', 'അപ്‌ഡേറ്റ് ഇൻസ്റ്റാൾ ചെയ്യാൻ തയ്യാറാണ്.', 'अपडेट इंस्टॉल करने के लिए तैयार है।');
  String get restart => _t('Restart', 'വീണ്ടും തുറക്കുക', 'फिर से शुरू करें');
  String get later => _t('Later', 'പിന്നീട്', 'बाद में');
  String get privacyPolicy => _t('Privacy policy', 'സ്വകാര്യതാ നയം', 'गोपनीयता नीति');
  String get settings => _t('Settings', 'ക്രമീകരണങ്ങൾ', 'सेटिंग्स');
  String get reminders => _t('Reminders', 'ഓർമ്മപ്പെടുത്തലുകൾ', 'रिमाइंडर');
  String get festivalAlerts => _t('Get festival alerts', 'ഉത്സവ അറിയിപ്പുകൾ', 'उत्सव अलर्ट पाएं');
  String get alertsHint => _t('Choose when we should remind you about this festival.', 'ഈ ഉത്സവത്തെക്കുറിച്ച് എപ്പോൾ ഓർമ്മിപ്പിക്കണം?', 'इस उत्सव के बारे में कब याद दिलाएं?');
  String get weekBefore => _t('1 week before', 'ഒരാഴ്ച മുമ്പ്', '1 सप्ताह पहले');
  String get twoDaysBefore => _t('2 days before', '2 ദിവസം മുമ്പ്', '2 दिन पहले');
  String get onTheDay => _t('On the Theyyam day', 'തെയ്യം ദിവസം', 'थेय्यम के दिन');
  String get saveReminder => _t('Save reminder', 'സേവ് ചെയ്യുക', 'रिमाइंडर सहेजें');
  String get removeReminder => _t('Remove reminder', 'നീക്കം ചെയ്യുക', 'रिमाइंडर हटाएं');
  String get reminderSaved => _t('Reminder saved', 'ഓർമ്മപ്പെടുത്തൽ സേവ് ചെയ്തു', 'रिमाइंडर सहेजा गया');
  String get reminderRemoved => _t('Reminder removed', 'ഓർമ്മപ്പെടുത്തൽ നീക്കി', 'रिमाइंडर हटाया गया');
  String get remindersOnlyApp => _t('Reminders work in the Android app.', 'ഓർമ്മപ്പെടുത്തലുകൾ ആൻഡ്രോയിഡ് ആപ്പിൽ മാത്രം.', 'रिमाइंडर Android ऐप में काम करते हैं।');
  String get allPast => _t('All reminder times have already passed.', 'ഓർമ്മപ്പെടുത്തൽ സമയം കഴിഞ്ഞു.', 'रिमाइंडर का समय बीत चुका है।');
  String get savedToast => _t('Saved', 'സേവ് ചെയ്തു', 'सहेजा गया');
  String get removedToast => _t('Removed from saved', 'നീക്കം ചെയ്തു', 'हटाया गया');
  String get updated => _t('Updated from theyyamcalendar.in', 'theyyamcalendar.in ൽ നിന്ന് പുതുക്കി', 'theyyamcalendar.in से अपडेट किया गया');
  String get offline => _t('Offline — showing saved data', 'ഓഫ്‌ലൈൻ — സേവ് ചെയ്ത വിവരങ്ങൾ', 'ऑफ़लाइन — सहेजा गया डेटा');
  String get ongoing => _t('Ongoing', 'നടക്കുന്നു', 'जारी');
  String inDays(int n) => _t('In $n days', '$n ദിവസത്തിനുള്ളിൽ', '$n दिन में');
  String dayOf(int n, int total) => _t('Day $n of $total', '$total ദിവസത്തിൽ $n-ാം ദിവസം', '$total में से दिन $n');
  String get allDistricts => _t('All districts', 'എല്ലാ ജില്ലകളും', 'सभी ज़िले');
  String get website => _t('Visit website', 'വെബ്സൈറ്റ്', 'वेबसाइट');
  String get community => _t('Join WhatsApp community', 'വാട്സാപ്പ് കൂട്ടായ്മ', 'व्हाट्सऐप समुदाय');
  String get dataCredit => _t('Festival data from theyyamcalendar.in · Photos from Wikimedia Commons',
      'ഉത്സവ വിവരങ്ങൾ: theyyamcalendar.in · ചിത്രങ്ങൾ: തെയ്യം വിക്കി',
      'उत्सव डेटा: theyyamcalendar.in · फ़ोटो: थेय्यम विकी');
  String get photoCredits => _t('Photo credits', 'ഫോട്ടോ കടപ്പാട്', 'फ़ोटो श्रेय');
  String get photoCreditsHint => _t('Photographs from Wikimedia Commons, used under their free licences. Tap to view the original.',
      'വിക്കിമീഡിയ കോമൺസിൽ നിന്നുള്ള സ്വതന്ത്ര ലൈസൻസ് ചിത്രങ്ങൾ. യഥാർത്ഥ ചിത്രം കാണാൻ അമർത്തുക.',
      'विकिमीडिया कॉमन्स की मुक्त लाइसेंस वाली तस्वीरें। मूल देखने के लिए टैप करें।');
  String get viewNotice => _t('View notice', 'നോട്ടീസ് കാണുക', 'सूचना देखें');
  String get refresh => _t('Refresh data', 'വിവരങ്ങൾ പുതുക്കുക', 'डेटा रीफ़्रेश करें');
  String get theyyamsAt => _t('Theyyams', 'തെയ്യങ്ങൾ', 'थेय्यम');
  String get festivalsHere => _t('Festivals here', 'ഇവിടുത്തെ ഉത്സവങ്ങൾ', 'यहाँ के उत्सव');
  String get kavuPage => _t('Open kavu page', 'കാവ് പേജ് തുറക്കുക', 'कावु पेज खोलें');
  String get enter => _t('Enter', 'പ്രവേശിക്കുക', 'प्रवेश करें');
  String get noUpcoming => _t('No upcoming festivals right now.', 'ഇപ്പോൾ വരാനിരിക്കുന്ന ഉത്സവങ്ങളില്ല.', 'अभी कोई आगामी उत्सव नहीं।');
  String get past => _t('Completed', 'കഴിഞ്ഞു', 'संपन्न');

  List<String> get weekdaysShort => switch (lang) {
        Lang.en => const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
        Lang.ml => const ['ഞാ', 'തി', 'ചൊ', 'ബു', 'വ്യാ', 'വെ', 'ശ'],
        Lang.hi => const ['रवि', 'सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि'],
      };

  List<String> get months => switch (lang) {
        Lang.en => const ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
        Lang.ml => const ['ജനുവരി', 'ഫെബ്രുവരി', 'മാർച്ച്', 'ഏപ്രിൽ', 'മേയ്', 'ജൂൺ', 'ജൂലൈ', 'ഓഗസ്റ്റ്', 'സെപ്റ്റംബർ', 'ഒക്ടോബർ', 'നവംബർ', 'ഡിസംബർ'],
        Lang.hi => const ['जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर'],
      };

  String monthShort(int m) => lang == Lang.en ? months[m - 1].substring(0, 3) : months[m - 1];

  String date(DateTime d) => '${d.day} ${monthShort(d.month)} ${d.year}';

  String range(DateTime a, DateTime b) {
    if (a == b) return date(a);
    if (a.year == b.year && a.month == b.month) return '${a.day} – ${b.day} ${monthShort(a.month)} ${a.year}';
    if (a.year == b.year) return '${a.day} ${monthShort(a.month)} – ${b.day} ${monthShort(b.month)} ${a.year}';
    return '${date(a)} – ${date(b)}';
  }

  String timeWord(String w) => switch (w) {
        'dawn' => _t('Early morning', 'പുലർച്ചെ', 'तड़के'),
        'morning' => _t('Morning', 'രാവിലെ', 'सुबह'),
        'noon' => _t('Noon', 'ഉച്ചയ്ക്ക്', 'दोपहर'),
        'evening' => _t('Evening', 'വൈകുന്നേരം', 'शाम'),
        'night' => _t('Night', 'രാത്രി', 'रात'),
        _ => _t('Then', 'തുടർന്ന്', 'इसके बाद'),
      };
}
