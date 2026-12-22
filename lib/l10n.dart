import 'package:flutter/widgets.dart';

import 'ramadan.dart';
import 'wird.dart';

/// Interface languages. The Quran and the adhkar themselves are never
/// translated; only buttons, titles and messages are.
enum AppLang {
  so('Soomaali'),
  en('English');

  const AppLang(this.label);
  final String label;

  static AppLang parse(String? name) =>
      name == 'en' ? AppLang.en : AppLang.so;

  /// Text in this language. The English wording is the key; {0}, {1}… are
  /// replaced by [args].
  String t(String english, [List<Object?> args = const []]) {
    var s = this == AppLang.en ? english : somali[english] ?? english;
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll('{$i}', '${args[i]}');
    }
    return s;
  }

  String days(int n) => t(n == 1 ? '{0} day' : '{0} days', [n]);

  /// "5 ayat", "1 hizb", …
  String amount(WirdUnit u, int n) => t(
      switch (u) {
        WirdUnit.ayah => n == 1 ? '{0} ayah' : '{0} ayat',
        WirdUnit.page => n == 1 ? '{0} page' : '{0} pages',
        WirdUnit.hizb => '{0} hizb',
        WirdUnit.juz => '{0} juz',
      },
      [n]);

  String unit(WirdUnit u) => t(switch (u) {
        WirdUnit.ayah => 'Ayat',
        WirdUnit.page => 'Pages',
        WirdUnit.hizb => 'Hizb',
        WirdUnit.juz => 'Juz',
      });

  /// Name of an adhkar group; [english] comes from adhkar.json.
  String adhkarGroup(String id, String english) =>
      this == AppLang.en ? english : somaliAdhkar[id] ?? english;

  /// "Arbaco, 16 Diseembar".
  String date(DateTime d) =>
      '${_days[this]![d.weekday - 1]}, ${d.day} ${_months[this]![d.month - 1]}';

  /// "9 Rajab 1448".
  String hijriDate(HijriDate h) =>
      '${h.day} ${_hijriMonths[this]![h.month - 1]} ${h.year}';

  /// "Diseembar 2026".
  String month(DateTime d) => '${_months[this]![d.month - 1]} ${d.year}';

  /// First letters of Monday…Sunday.
  List<String> get weekdays => this == AppLang.en
      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
      : const ['I', 'T', 'A', 'Kh', 'J', 'S', 'Ax'];
}

const _hijriMonths = {
  AppLang.en: [
    'Muharram', 'Safar', 'Rabi‘ al-Awwal', 'Rabi‘ al-Akhir', 'Jumada al-Ula',
    'Jumada al-Akhirah', 'Rajab', 'Sha‘ban', 'Ramadan', 'Shawwal',
    'Dhu al-Qa‘dah', 'Dhu al-Hijjah',
  ],
  AppLang.so: [
    'Muxarram', 'Safar', 'Rabiicul Awwal', 'Rabiicul Aakhir', 'Jamaadal Uulaa',
    'Jamaadal Aakhir', 'Rajab', 'Shacbaan', 'Ramadaan', 'Shawwaal',
    'Dul Qacda', 'Dul Xijja',
  ],
};

const _days = {
  AppLang.so: ['Isniin', 'Talaado', 'Arbaco', 'Khamiis', 'Jimce', 'Sabti', 'Axad'],
  AppLang.en: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
};
const _months = {
  AppLang.so: ['Janaayo', 'Febraayo', 'Maarso', 'Abriil', 'Maajo', 'Juun', 'Luulyo', 'Agoosto', 'Sebtembar', 'Oktoobar', 'Nofembar', 'Diseembar'],
  AppLang.en: ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
};

/// Makes the chosen language available to every screen.
class L10n extends InheritedWidget {
  const L10n({super.key, required this.lang, required super.child});
  final AppLang lang;

  @override
  bool updateShouldNotify(L10n old) => old.lang != lang;
}

extension Translate on BuildContext {
  AppLang get lang =>
      dependOnInheritedWidgetOfExactType<L10n>()?.lang ?? AppLang.so;

  String t(String english, [List<Object?> args = const []]) =>
      lang.t(english, args);
}

const somaliAdhkar = {
  'morning': 'Subaxdii',
  'evening': 'Galabtii',
  'after_salah': 'Salaadda kadib',
  'sleep': 'Hurdada ka hor',
  'waking': 'Markaad toosto',
  'wudu': 'Weysada kadib',
  'home': 'Guriga',
  'masjid': 'Aadaanka iyo masjidka',
  'istikhara': 'Istikhaarada',
  'food': 'Cuntada',
  'travel': 'Safarka',
  'worry': 'Walwalka iyo dhibka',
  'money': 'Deynta iyo suuqa',
  'sick': 'Booqashada bukaanka',
};

const somali = {
  // navigation and common
  'Home': 'Hoyga',
  'Quran': 'Quraan',
  'Study': 'Cilmi',
  'Adhkar': 'Adkaar',
  'Bookmarks': 'Calaamado',
  'Settings': 'Dejinta',
  'Search': 'Raadi',
  'Search the Quran': 'Ka raadi Quraanka',
  'Dark mode': 'Habka mugdiga',
  'Language': 'Luqadda',
  'Cancel': 'Ka noqo',
  'Go': 'Tag',
  'Save': 'Kaydi',
  'Change': 'Beddel',
  'Done': 'Dhammeeyey',
  // amounts
  '{0} day': '{0} maalin',
  '{0} days': '{0} maalmood',
  '{0} ayah': '{0} aayad',
  '{0} ayat': '{0} aayadood',
  '{0} page': '{0} bog',
  '{0} pages': '{0} bog',
  '{0} hizb': '{0} xizbi',
  '{0} juz': '{0} juz',
  'Ayat': 'Aayado',
  'Pages': 'Bogag',
  'Hizb': 'Xizbi',
  'Juz': 'Juz',
  'page {0}': 'bogga {0}',
  'pages {0}–{1}': 'bogagga {0}–{1}',
  'Page {0}': 'Bogga {0}',
  'Juz {0}': 'Juzka {0}',
  'Night reading': 'Akhriska habeenkii',
  'A dark page and soft letters, for reading in the dark':
      'Bog madow iyo xarfo khafiif ah, si mugdiga loogu akhriyo',
  'Hizb {0}': 'Xizbiga {0}',
  'Last page of the juz': 'Bogga ugu dambeeya ee juzka',
  '{0} pages left in the juz': '{0} bog ayaa ka haray juzka',
  // reading history
  'Reading history': 'Taariikhda akhriska',
  'Previous month': 'Bishii hore',
  'Next month': 'Bisha xigta',
  'The plan was finished': 'Qorshaha waa la dhammeeyay',
  'The plan was not finished on this day':
      'Maalintan qorshaha lama dhammayn',
  // prayers
  'Prayers': 'Salaadaha',
  'Today': 'Maanta',
  'Yesterday': 'Shalay',
  'Day before': 'Maalintii ka horreysay',
  'Day after': 'Maalinta xigta',
  'The time of {0} has not come yet': 'Waqtiga {0} weli ma gelin',
  // memorising
  'Memorising': 'Xifdinta',
  'Learn it in four steps': 'Ku baro afar tallaabo',
  'Read it, fill in the missing words, say it by heart, then join it to the ones before.':
      'Akhri, buuxi ereyada maqan, qalbiga ka akhri, kadibna ku xir kuwii ka horreeyay.',
  'New lesson': 'Cashar cusub',
  'Today’s new lesson': 'Casharka cusub ee maanta',
  'Done for today': 'Maanta waa dhammaatay',
  'You know the whole Quran': 'Quraanka oo dhan waad xifdisay',
  'New ayat each day: {0}': 'Aayado cusub maalintii: {0}',
  'How many new ayat each day?': 'Immisa aayadood oo cusub maalintii?',
  'Start the lesson': 'Bilow casharka',
  'Read it aloud, at least three times, until it is easy.':
      'Kor u akhri, ugu yaraan saddex jeer, ilaa ay kuu fududaato.',
  'Read it and say the missing words. Tap a line to see the word.':
      'Akhri oo sheeg ereyada maqan. Taabo xarriiqda si aad erayga u aragto.',
  'Say it by heart, then tap to compare.':
      'Qalbiga ka akhri, kadib taabo oo isu barbar dhig.',
  'Say them together without stopping, then tap to compare.':
      'Isku mar akhri adigoon joogsan, kadib taabo oo isu barbar dhig.',
  'Read again': 'Mar kale akhri',
  'Show': 'Muuji',
  'Fill in': 'Buuxi',
  'By heart': 'Qalbiga',
  'Together': 'Isku xir',
  'New ayat you know: {0}': 'Aayado cusub oo aad xifdisay: {0}',
  'They come back tomorrow for review.':
      'Berri ayay muraajaco ugu soo noqonayaan.',
  'Review': 'Muraajaco',
  'Tap only the ayat you made a mistake in.':
      'Taabo oo keliya aayadaha aad ku khaldantay.',
  'Say them all by heart, then show them and compare.':
      'Dhammaan qalbiga ka akhri, kadib muuji oo isu barbar dhig.',
  'All without a mistake': 'Dhammaan waa sax',
  'Next · mistakes: {0}': 'Xiga · khaladaad: {0}',
  'First words': 'Ereyga koowaad',
  'Show all': 'Dhammaan muuji',
  'Start memorising': 'Bilow xifdinta',
  'Review today: {0}': 'Maanta muraajacee: {0}',
  'Today’s review': 'Muraajacada maanta',
  'Nothing to review today': 'Maanta muraajaco ma jirto',
  'Start the review': 'Bilow muraajacada',
  'Memorise a surah or a page': 'Xifdi suurad ama bog',
  'My surahs': 'Suuradahayga',
  'Add': 'Ku dar',
  'ayat known': 'aayadood oo aad xifdisay',
  'whole surahs': 'suuradood oo dhan',
  'mistakes left': 'khalad oo hadhay',
  '{0} of {1} ayat': '{0} / {1} aayadood',
  'Review: {0}': 'Muraajaco: {0}',
  'Tomorrow': 'Berri',
  'in {0} days': '{0} maalmood kadib',
  'Choose': 'Dooro',
  'A surah, some ayat of it, or a page.':
      'Suurad, qaar ka mid ah aayadaheeda, ama bog.',
  'Say it by heart': 'Qalbiga ka akhri',
  'Come back': 'Ku soo noqo',
  'What you know returns less often, a mistake returns the same day.':
      'Wixii aad xifdiday si dhif ah ayay u soo noqdaan, khaladkana isla maalintaas.',
  '{0} with mistakes': '{0} khalad leh',
  'Surah': 'Suurad',
  'Page': 'Bog',
  'From ayah': 'Laga bilaabo',
  'To ayah': 'Ilaa aayadda',
  'Start': 'Bilow',
  'I know them already': 'Horay ayaan u xifdiyay',
  'Added to what you know': 'Waxaa lagu daray waxaad xifdisay',
  'Take off the list': 'Ka saar liiska',
  'Take off the list?': 'Ma laga saaraa liiska?',
  'What you marked in {0} is removed.':
      'Waxaad ku calaamadisay {0} waa la tirtirayaa.',
  'I made a mistake': 'Waan ku khaldamay',
  'I know it': 'Waan xifdiyay',
  'Masha Allah': 'Maashaa Allaah',
  'You remembered {0} of {1}': 'Waxaad xusuusatay {0} oo ka mid ah {1}',
  'Repeat the mistakes ({0})': 'Ku celi khaladaadka ({0})',
  // notes
  'Note': 'Qoraal',
  'Notes': 'Qoraallo',
  'Write your note': 'Halkan ku qor',
  'Delete': 'Tirtir',
  'Note deleted': 'Qoraalka waa la tirtiray',
  'Choose the ayah to write about': 'Dooro aayadda aad wax ku qorayso',
  // qibla
  'Qibla': 'Qiblada',
  'North': 'Waqooyi',
  'North-east': 'Waqooyi-bari',
  'East': 'Bari',
  'South-east': 'Koonfur-bari',
  'South': 'Koonfur',
  'South-west': 'Koonfur-galbeed',
  'West': 'Galbeed',
  'North-west': 'Waqooyi-galbeed',
  'N': 'W',
  'E': 'B',
  'S': 'K',
  'W': 'G',
  'From {0}': 'Marka aad joogto {0}',
  'Use the compass': 'Isticmaal kombaska',
  'You are facing the Qibla': 'Waxaad u jeeddaa Qiblada',
  'Turn until the Kaaba is at the top':
      'Isku wareeji ilaa Kacbadu kor joogto',
  'North is at the top here': 'Halkan waqooyigu kor buu joogaa',
  'The compass was not allowed. Close the app, open it again and allow it.':
      'Kombaska lama oggolaan. App-ka xir, mar kale fur, kadibna oggolow.',
  'This device gives no compass. Use the direction from north.':
      'Qalabkani kombas ma bixinayo. Isticmaal jihada laga tiriyo waqooyiga.',
  'Hold the phone flat, away from metal and magnets. A phone compass can be some degrees off.':
      'Telefoonka si siman u hay, kana fogee biraha iyo birlabta. Kombaska telefoonku dhowr digrii wuu khaldami karaa.',
  // prayer notices
  'Time of {0}': 'Waqtiga salaadda {0}',
  'Prayer notices': 'Ogeysiiska salaadda',
  'At each of the five prayers. Needs internet.':
      'Shanta salaadood mid kasta. Internet ayuu u baahan yahay.',
  'Not connected. Check the internet and try again.':
      'Lama xiriirin. Internet-ka hubi oo mar kale isku day.',
  'The phone does not allow notices. Allow them in the settings of the phone.':
      'Telefoonku ogeysiiska ma oggola. Ka oggolow dejinta telefoonka.',
  'Works in the app on the home screen of an iPhone with iOS 16.4 or newer.':
      'Wuxuu ka shaqeeyaa app-ka shaashadda iPhone-ka ee leh iOS 16.4 ama ka cusub.',
  // home
  'Day streak': 'Maalmo isku xiga',
  'Today is done': 'Maanta waad dhammaysay',
  'Read today to keep it': 'Maanta akhri si aanu u go’in',
  'Read your plan to start': 'Qorshahaaga akhri si aad u bilowdo',
  'Best {0}': 'Ugu badan {0}',
  'Daily plan': 'Qorshaha maalinlaha ah',
  'Choose how much to read each day: ayat, pages, hizb or juz. Every day continues where you stopped.':
      'Dooro inta aad maalin walba akhrinayso: aayado, bogag, xizbi ama juz. Maalin walba waxay ka bilaabmaysaa meeshii aad ku joogsatay.',
  'Set my daily plan': 'Samayso qorshahaaga',
  'Today’s plan · {0}': 'Qorshaha maanta · {0}',
  'Next plan · {0}': 'Qorshaha xiga · {0}',
  'Continue': 'Sii wad',
  'Read': 'Akhri',
  'Continue reading': 'Sii wad akhriska',
  'Dua of the day': 'Ducada maanta',
  'From Hisn al-Muslim': 'Laga soo qaatay Xisnul Muslim',
  'Today’s progress': 'Horumarka maanta',
  'Morning adhkar': 'Adkaarta subaxda',
  'Evening adhkar': 'Adkaarta galabta',
  // prayer times
  'Prayer times': 'Waqtiyada salaadda',
  'Fajr': 'Subax',
  'Sunrise': 'Qorrax',
  'Dhuhr': 'Duhur',
  'Asr': 'Casar',
  'Maghrib': 'Maqrib',
  'Isha': 'Cishe',
  'in {0} min': '{0} daqiiqo kadib',
  'in {0} h {1} min': '{0} saac iyo {1} daqiiqo kadib',
  'Adhan {0}': 'Addinka {0}',
  'Iqama {0}': 'Aqinka {0}',
  'Iqama': 'Aqinka',
  'Adhan': 'Addinka',
  'Adhan and iqama': 'Addinka iyo aqinka',
  'As at your mosque': 'Sida masaajidkaaga',
  'Choose your city first.': 'Marka hore dooro magaaladaada.',
  'Make the times those of your mosque. Each day follows it.': 'Waqtiyada ka dhig kuwa masaajidkaaga. Maalin kasta sidaas ayay raacaysaa.',
  'Prayer times and iqama': 'Waqtiyada salaadda iyo aqinka',
  'The small time under it': 'Waqtiga yar ee ka hooseeya',
  'The iqama. Tap the prayer card, then Adhan and iqama, to make the times those of your mosque.': 'Waa aqinka. Taabo kaarka salaadda, kadibna Addinka iyo aqinka, si aad waqtiyada ugu dhigto sida masaajidkaaga.',
  'Choose your city': 'Dooro magaaladaada',
  'No times for this place today': 'Meeshan maanta waqtiyo looma xisaabin karo',
  'Use my location': 'Isticmaal meesha aan joogo',
  'The phone did not give the location. Search your city above.':
      'Taleefanku meesha ma bixin. Magaaladaada kor ka raadi.',
  'Not found. Choose the nearest big town.':
      'Lama helin. Dooro magaalada weyn ee kuugu dhow.',
  'Way of calculation': 'Habka xisaabinta',
  'Later Asr (Hanafi)': 'Casarka dambe (Xanafi)',
  'Worked out on the phone, without internet. Your mosque may differ by some minutes.':
      'Taleefanka ayaa xisaabiya, internet la’aan. Masjidkaagu dhowr daqiiqo ayuu ka duwanaan karaa.',
  'Places from GeoNames (geonames.org), CC BY 4.0':
      'Magaalooyinka: GeoNames (geonames.org), CC BY 4.0',
  'Today is Friday': 'Maanta waa Jimce',
  'Read Surah Al-Kahf': 'Akhri Suuradda Al-Kahf',
  'Last read · page {0}': 'Akhriskii u dambeeyay · bogga {0}',
  'All surahs': 'Suuradaha',
  'Daily adhkar': 'Adkaarta',
  // wird
  'Congratulations!': 'Hambalyo!',
  'Masha Allah, you finished today’s plan: {0}. May Allah accept it from you.':
      'Maashaa Allaah, waxaad dhammaysay qorshihii maanta: {0}. Allaha kaa aqbalo.',
  'Masha Allah, you have completed the whole Quran. May Allah accept it from you.':
      'Maashaa Allaah, waxaad khatimtay Quraanka oo dhan. Allaha kaa aqbalo.',
  'Streak: {0}': 'Isku xiga: {0}',
  'Finish': 'Dhammee',
  'Stop': 'Jooji',
  'Not finished yet': 'Weli ma dhammayn',
  'Reset plan': 'Dib u bilow qorshaha',
  'Reset the plan?': 'Qorshaha dib ma u bilowdaa?',
  'Reset': 'Dib u bilow',
  'The plan and your place in it are removed, and you can make a new one. Your streak and bookmarks stay.':
      'Qorshaha iyo meesha aad ka joogtay waa la tirayaa, mid cusub ayaadna samaysan kartaa. Maalmaha isku xiga iyo calaamadahaagu way kuu harayaan.',
  'How much do you want to read every day?':
      'Immisa ayaad rabtaa inaad maalin walba akhrido?',
  'Finish the whole Quran in': 'Quraanka oo dhan ku dhammee',
  'Whole Quran: {0}': 'Quraanka oo dhan: {0}',
  'Less': 'Ka yaree',
  'More': 'Ku dar',
  'From: {0}': 'Laga bilaabo: {0}',
  'To: {0}': 'Ilaa: {0}',
  'Start from a surah': 'Ka bilow suurad',
  'Start where I last read': 'Ka bilow akhriskii u dambeeyay',
  // reading
  'Reading mode': 'Habka akhriska',
  'Mushaf': 'Mushaf',
  'Ayah by Ayah': 'Aayad aayad',
  'Go to ayah': 'U tag aayadda',
  'No notes yet.\nOpen the Quran, tap an ayah, then Note.':
      'Weli qoraal ma jiro.\nFur Quraanka, taabo aayad, kadibna Qoraal.',
  'No bookmarks yet.\nOpen the Quran and tap an ayah.':
      'Weli calaamado ma jiraan.\nFur Quraanka oo taabo aayad.',
  'Search it, or let the phone find it.':
      'Raadi, ama taleefanka ha helo.',
  'The whole Quran in about {0}': 'Quraanka oo dhan qiyaastii {0}',
  'Where do you live?': 'Xaggee ku nooshahay?',
  'For the prayer times and the Qibla. It stays in this phone.':
      'Waqtiyada salaadda iyo qiblada ayaa loogu baahan yahay. Taleefankan ayay ku jirtaa oo keliya.',
  'Begin with a little. You can change it in Settings.':
      'Wax yar ku bilow. Dejinta ayaad ka beddeli kartaa.',
  'Later': 'Mar dambe',
  'Save your data': 'Kaydi xogtaada',
  'What you saved is only in this phone. Copy it and paste it in Notes, or move it to a newly added app.':
      'Waxa aad kaydsatay taleefankan oo keliya ayay ku jiraan. Koobi garee oo Notes ku dheji, ama u rar app-ka oo dib loogu daray.',
  'Write a word in Somali or Arabic, the name of a surah, an ayah or a page.':
      'Ku qor erey Soomaali ama Carabi ah, magac suuradeed, aayad ama bog.',
  'For example': 'Tusaale',
  'Word, surah, 2:255…': 'Erey, suurad, 2:255…',
  'Remove bookmark': 'Ka saar calaamadda',
  'Copy the meaning': 'Koobi macnaha',
  'Share': 'La wadaag',
  'Read in {0}': 'Ku akhri {0}',
  'Read ayah by ayah': 'U akhri aayad aayad',
  'Read page by page': 'U akhri bog bog',
  'Go to page': 'U tag bogga',
  'Larger text  A+': 'Far weyn  A+',
  'Smaller text  A−': 'Far yar  A−',
  'Light / dark': 'Iftiin / mugdi',
  'How bold the letters are': 'Sida ay xarfuhu u madow yihiin',
  'Normal': 'Caadi',
  'Bold': 'Madow',
  'Very bold': 'Aad u madow',
  'Full screen': 'Shaashad buuxda',
  'Leave full screen': 'Ka bax shaashadda buuxda',
  'Zoom in': 'Soo dhowee',
  'Zoom out': 'Ka fogee',
  'Whole page': 'Bogga oo dhan',
  'Next page': 'Bogga xiga',
  'Previous page': 'Bogga hore',
  'Surah {0}': 'Suuradda {0}',
  'Bookmark': 'Calaamadee',
  'Ayah {0} bookmarked': 'Aayadda {0} waa la calaamadeeyay',
  'Page {0} bookmarked': 'Bogga {0} waa la calaamadeeyay',
  'Bookmark added': 'Waa la calaamadeeyay',
  'No bookmarks yet.\nOpen a dhikr and tap the bookmark icon at the top.':
      'Weli calaamado ma jiraan.\nDikri fur, kadibna taabo astaanta calaamadda ee kore.',
  'Bookmark removed': 'Calaamaddii waa laga saaray',
  'Search Surah': 'Raadi suurad',
  'No Surah found': 'Suurad lama helin',
  'No matches': 'Waxba lama helin',
  'First 300 ayat': '300 ee aayadood ee ugu horreeya',
  // adhkar
  'Start again': 'Ka bilow',
  'Tasbih': 'Tasbiix',
  'Hisn al-Muslim': 'Xisnul Muslim',
  'Hisn': 'Xisnul',
  'Duas': 'Ducooyin',
  'More duas': 'Ducooyin kale',
  'Somali translation': 'Tarjumadda Af-Soomaaliga',
  'Colour where the riwayat differ': 'Midab u yeel meelaha riwaayaduhu ku kala duwan yihiin',
  'Ad-Duri and Hafs, while reading': 'Ad-Duuri iyo Xafs, marka la akhrinayo',
  'Under each ayah': 'Aayad kasta hoosteeda',
  'Hafs': 'Xafs',
  'Somali translation: Abdullah Hasan Yaqoub · QuranEnc.com · {0}':
      'Tarjumaad: Cabdullaahi Xasan Yacquub · QuranEnc.com · {0}',
  'Hadith': 'Xadiis',
  'Hadith of the day': 'Xadiiska maanta',
  'All hadith': 'Dhammaan xadiisyada',
  'Rulings': 'Axkaam',
  'Fasting': 'Soon',
  'Zakat': 'Sako',
  'Surahs': 'Suuradaha',
  'You are reading here': 'Halkan ayaad akhrinaysaa',
  'Purity': 'Daahirnimo',
  'Prayer': 'Salaad',
  'In Arabic': 'Af-Carabi',
  'According to the Shafi‘i school. Ask a scholar about what is not clear to you.':
      'Waa sida mad-habka Shaaficiga. Wixii kaa mugdi gala weydii qof culimada ka mid ah.',
  'After two books of the Shafi‘i school: Safinat an-Naja and Matn Abi Shuja':
      'Waxaa laga soo koobay laba kitaab oo mad-habka Shaaficiga ah: Safiinatu-n-Najaa iyo Matnu Abii Shujaac',
  'Hadith in Somali, explained': 'Xadiisyo Af-Soomaali ah oo la sharxay',
  'Explanation': 'Sharaxaad',
  'Lessons': 'Faa’iidooyinka',
  'Search hadith': 'Raadi xadiis',
  'Read more': 'Akhri dhammaan',
  'HadeethEnc.com · downloaded {0}': 'HadeethEnc.com · la soo dejiyey {0}',
  'Search in Arabic': 'Ku raadi Carabi',
  'Previous dhikr': 'Dikrigii hore',
  'Next dhikr': 'Dikriga xiga',
  'Masha Allah, you finished: {0}. May Allah accept it from you.':
      'Maashaa Allaah, waad dhammaysay: {0}. Allaha kaa aqbalo.',
  'Count': 'Tiri',
  'No limit': 'Xad la’aan',
  'Rounds: {0} · Total: {1}': 'Wareeg: {0} · Wadarta: {1}',
  'One less': 'Mid ka jar',
  'Undo': 'Soo celi',
  'The counter starts again': 'Tiradii dib ayay u bilaabatay',
  'Once': 'Hal mar',
  'Others': 'Kale',
  '{0} of {1} done': '{0} / {1} dhammaaday',
  'Read them one by one': 'Mid mid u akhri',
  'Read them all': 'Dhammaan hal bog ku akhri',
  'Show all {0}': 'Tus dhammaan {0}',
  'Only the main ones': 'Kuwa muhiimka ah oo keliya',
  'Said': 'Waa la dhihay',
  'Ayat al-Kursi': 'Aayatul Kursi',
  'Al-Ikhlas, Al-Falaq, An-Nas': 'Al-Ikhlaas, Al-Falaq, An-Naas',
  '{0} times': '{0} jeer',
  // settings
  '{0} every day': 'Maalin walba {0}',
  'Not set yet': 'Weli lama dejin',
  'Best streak: {0}': 'Maalmihii ugu badnaa ee isku xiga: {0}',
  'Days completed: {0} · Khatmas: {1}':
      'Maalmaha la dhammeeyay: {0} · Khatmo: {1}',
  'Reading': 'Akhriska',
  'Text size': 'Cabbirka farta',
  'About': 'Ku saabsan',
  'Colours': 'Midabka',
  'Light': 'Iftiin',
  'Dark': 'Mugdi',
  'As the phone': 'Sida taleefanka',
  'No copy was made yet': 'Weli koobi lama samayn',
  'Last copy: {0}': 'Koobigii ugu dambeeyay: {0}',
  'How to use the app': 'Sida loo isticmaalo app-ka',
  'Share the app': 'App-ka la wadaag',
  'The address of the app is copied':
      'Ciwaanka app-ka waa la koobiyeeyay',
  'Version {0}': 'Nooca {0}',
  'Maanshe Quran was made so that reading, understanding and memorising the Quran become easy every day, in Somali. Once it is in your phone it works without internet: at home, on a journey, and where there is no connection.':
      'Maanshe Quran waxaa loo sameeyay in akhriska, fahamka iyo xifdinta Quraanka ay maalin walba fududaadaan, Af-Soomaali ahaan. Marka uu taleefankaaga ku jiro, internet la’aan ayuu shaqeeyaa: guriga, safarka, iyo meel aan xiriir lahayn.',
  'You can read the Quran in two riwayat, Ad-Duri from Abu ‘Amr and Hafs from ‘Asim, page by page as in a mushaf or ayah by ayah with its meaning in Somali. The words in which the two differ are coloured, and a tap shows how the other riwaya reads them. The search finds a Somali or an Arabic word, a surah, an ayah or a page.':
      'Quraanka waxaad ku akhrin kartaa laba riwaayo: Ad-Duuri ee Abu Camr iyo Xafs ee Caasim. Waxaad u akhrin kartaa bog bog sida mushafka, ama aayad aayad oo macnaheeda Soomaaliga ahi la socdo. Ereyada ay labada riwaayo ku kala duwan yihiin midab ayay leeyihiin, taabashaduna waxay ku tusaysaa sida riwaayadda kale u akhrido. Raadintu waxay helaysaa erey Soomaali ama Carabi ah, suurad, aayad ama bog.',
  'The daily plan shares out the Quran in the amount you choose, remembers where you stopped, and counts the days you kept to it. Memorising goes in small lessons, and tells you when each ayah is to be reviewed, so that it is not forgotten. If you do not read Arabic yet, there are lessons from the first letter on.':
      'Qorshaha maalinlaha ah wuxuu Quraanka u qaybiyaa inta aad doorato, wuxuu xasuustaa meesha aad joogsatay, wuxuuna tiriyaa maalmaha aad ku dhegganayd. Xifdintu waxay ku socotaa casharro yaryar, waxayna kuu sheegtaa goorta aayad kasta la muraajacaynayo si aan loo iloobin. Haddii aadan weli Carabi akhrin, waxaa jira casharro ka bilaabma xarafka ugu horreeya.',
  'For the rest of the day there are the prayer times, the Qibla and a record of your prayers, the adhkar of the morning and the evening, many duas, a tasbih, hadith in Somali with their explanation, and the rulings of purity, prayer, fasting and zakat in short. You can bookmark an ayah, write a note to it, and share it with others.':
      'Maalintaada inteeda kale waxaa kuu jira waqtiyada salaadda, qiblada iyo diiwaanka salaadahaaga, adkaarta subaxdii iyo galabtii, ducooyin badan, tasbiix, xadiisyo Af-Soomaali ah oo la sharxay, iyo axkaamta daahirnimada, salaadda, soonka iyo sakada oo kooban. Aayad waad calaamadayn kartaa, qoraal waad ku dari kartaa, dadka kalena waad la wadaagi kartaa.',
  'There are no advertisements, and no account is needed. Your plan, notes and bookmarks stay in your phone.':
      'Xayeysiis ma leh, akoonna uma baahna. Qorshahaaga, qoraalladaada iyo calaamadahaagu taleefankaaga ayay ku jiraan.',
  'Tap an ayah': 'Aayad taabo',
  'Bookmark it, write a note, copy its meaning or share it.':
      'Calaamadee, qoraal ku dar, macnaha koobi garee, ama la wadaag.',
  'Tap a coloured word': 'Taabo ereyga midabka leh',
  'It shows how the other riwaya reads it.':
      'Wuxuu ku tusayaa sida riwaayadda kale u akhrido.',
  'Tap the name of the surah': 'Taabo magaca suuradda',
  'Choose another surah without going back.':
      'Dooro suurad kale adigoon dib u noqon.',
  'The three dots': 'Saddexda dhibcood',
  'Read the same ayah in the other riwaya, search, or see your notes.':
      'Isla aayadda ku akhri riwaayadda kale, wax raadi, ama qoraalladaada fur.',
  'The letters at the top': 'Xarfaha kor ku yaal',
  'Text size, full screen, and page by page or ayah by ayah.':
      'Cabbirka farta, shaashad buuxda, iyo bog bog ama aayad aayad.',
  'The play button': 'Badhanka socodsiinta',
  'The pages turn by themselves, at the speed you choose.':
      'Boggagu iskood ayay u rogmadaan, xawaaraha aad doorato.',
  'Tap a prayer time': 'Taabo waqtiga salaadda',
  'It is marked as prayed. Another tap takes the mark away.':
      'Waxaa lagu calaamadiyaa in la tukaday. Taabasho kale ayaa ka saarta.',
  'Tap the days in a row': 'Taabo maalmaha isku xiga',
  'The calendar of what you read each day.':
      'Jadwalka waxa aad maalin walba akhriday.',
  'Once a month copy your data in Settings and paste it in Notes. If the phone is lost, it is not.':
      'Bishii mar xogtaada Dejinta ka koobi garee, Notes-na ku dheji. Haddii taleefanku lumo, xogtu ma lumayso.',
  'Your data': 'Xogtaada',
  'In the old app': 'App-ka hore',
  'In the new app': 'App-ka cusub',
  'Come back here and tap “Copy my data”.':
      'Halkan ku soo noqo oo taabo “Koobi garee xogtayda”.',
  'Open this address in Safari, tap Share, then “Add to Home Screen”. Do not delete the old app yet.':
      'Cinwaankan ku fur Safari, taabo Share, kadibna “Add to Home Screen”. App-ka hore weli ha tirtirin.',
  'Copy my data': 'Koobi garee xogtayda',
  'Copied': 'Waa la koobiyeeyay',
  'Open Settings, then this page, and tap “Put back”. If the iPhone asks, allow Paste.':
      'Fur Dejinta, kadibna boggan, oo taabo “Ku soo celi”. Haddii iPhone-ku ku weydiiyo, oggolow Paste.',
  'See that everything is there, then delete the old app.':
      'Hubi in wax walba yimaadeen, kadibna tirtir app-ka hore.',
  'Or paste the copied text here': 'Ama halkan ku dheji qoraalkii la koobiyeeyay',
  'Put back': 'Ku soo celi',
  'Copy all of the text below.': 'Koobi garee qoraalka hoose oo dhan.',
  'Paste the copied text in the field.': 'Qoraalkii la koobiyeeyay ku dheji meesha bannaan.',
  'Put the data here?': 'Xogta halkan ma la keenaa?',
  'It takes the place of what this app has now.':
      'Waxay beddelaysaa waxa hadda app-kan ku jira.',
  'Done. Your plan, days and bookmarks are here.':
      'Waa dhammaaday. Qorshahaagii, maalmihii iyo calaamadihii waa joogaan.',
  'This is not a whole copy. Copy it again in the old app.':
      'Qoraalku ma dhamma. Mar kale ka soo koobi garee app-ka hore.',
  'Developer': 'Horumariyaha',
  'Surah map': 'Khariidadda suuradaha',
  'Not started': 'Lama bilaabin',
  'Whole': 'Dhammaystiran',
  'of the Quran': 'Quraanka',
  'Your memorising': 'Xifdintaada',
  'Start your memorising': 'Bilow xifdintaada',
  'Hadith in Somali, translated and explained: HadeethEnc.com':
      'Xadiisyo Af-Soomaali ah oo la tarjumay laguna sharxay: HadeethEnc.com',
  'Categories': 'Qaybaha',
  '{0} hadiths': '{0} xadiis',
  '{0} topics': '{0} qaybood',
  'Ad-Duri and Hafs · works without internet':
      'Ad-Duuri iyo Xafs · internet la’aan ayuu shaqeeyaa',
  'Before sleep': 'Hurdada ka hor',
  'Read Surah Al-Mulk': 'Akhri Suuradda Al-Mulk',
  'Khatma in Ramadan': 'Khatmada Ramadaan',
  'Day {0} of Ramadan': 'Maalinta {0}aad ee Ramadaan',
  'Ramadan in about {0}': 'Ramadaan: {0} ka hadhay',
  '{0} khatma': '{0} khatmo',
  '{0} khatmas': '{0} khatmo',
  'About {0} after each prayer': 'Qiyaastii {0} salaad kasta ka dib',
  'Ramadan: {0} left': 'Ramadaan: waxaa ka hadhay {0}',
  'Ramadan in about {0}. Choose this on its first day.':
      'Ramadaan waxaa ka hadhay qiyaastii {0}. Tan dooro maalinta ugu horreysa.',
  'Close': 'Xir',
  'Slower': 'Ka gaabi',
  'Faster': 'Ka dhakhsee',
  'Speed': 'Xawaare',
  'Pause': 'Jooji',
  'Play': 'Sii wad',
  'Scroll by itself': 'Iskiis ha u socdo',
  'Turn pages by itself': 'Boggu iskiis ha u rogmado',
  '{0} a page': '{0} bog kasta',
  'Keep a copy of your data': 'Kaydi koobi xogtaada ah',
  'Your plan, days, memorising and bookmarks are only in this phone. Copy them and paste the text in Notes, once a month.':
      'Qorshahaaga, maalmahaaga, xifdintaada iyo calaamadahaagu waxay ku jiraan taleefankan oo keliya. Bishiiba hal mar koobi garee, qoraalkana ku dheji Notes.',
  'Khatma {0}': 'Khatmada {0}aad',
  '{0} / 30 juz': '{0} / 30 juz',
  'Set a daily plan and the juz fill up as you read.':
      'Samee qorshe maalinle ah, juz-yaduna way buuxsamayaan markaad akhrido.',
  'Learn to read Arabic': 'Baro akhriska Carabiga',
  'Abu ‘Amr · Ad-Duri': 'Abu Camr · Ad-Duuri',
  'Hafs from ‘Asim': 'Xafs · Caasim',
  'Assalamu alaikum': 'Assalaamu calaykum',
  'Last read': 'Meeshii u dambaysay',
  'Ad-Duri · Hafs': 'Ad-Duuri · Xafs',
  'Morning and evening': 'Subax iyo galab',
  'Direction of the Kaaba': 'Jihada Kacbada',
  '{0} of 5 today': '{0} ka mid ah 5 maanta',
  'All': 'Dhammaan',
  'Vowels': 'Shaqal',
  'Letters': 'Xaraf',
  'Words': 'Eray',
  'Vowel': 'Shaqal',
  'Letter': 'Xaraf',
  'Word': 'Eray',
  'Written apart': 'Kala qoris',
  'Where they differ': 'Meelaha ay ku kala duwan yihiin',
  'Ad-Duri and Hafs side by side': 'Ad-Duuri iyo Xafs dhinac dhinac',
  'Ad-Duri and Hafs differ in {0} ayat of {1} surahs. Tap a surah to see them.': 'Ad-Duuri iyo Xafs waxay ku kala duwan yihiin {0} aayadood oo ku jira {1} suuradood. Suurad taabo si aad u aragto.',
  'Next surah: {0}': 'Suuradda xigta: {0}',
  'Not in it': 'Kuma jiro',
  'Letters, vowels, practice': 'Xarfaha, xarakaadka, layli',
  'Step by step, to read the Quran yourself. The examples are from the Quran in this app.': 'Tallaabo tallaabo, si aad Quraanka adigu u akhrido. Tusaalooyinku waxay ka yimaadeen Quraanka app-kan ku jira.',
  'The letters': 'Xarfaha',
  '28 letters and their shapes': '28 xaraf iyo qaababkooda',
  'Short vowels': 'Xarakaadka gaagaaban',
  'Fatha, kasra, damma': 'Fatxa, kasra, damma',
  'Sukun': 'Sukuun',
  'A letter without a vowel': 'Xaraf aan xarako lahayn',
  'Long vowels': 'Xarakaadka dheer',
  'Madd: aa, ii, uu': 'Madd: aa, ii, uu',
  'Tanween': 'Tanwiin',
  'an, in, un at the end of a word': 'an, in, un dhammaadka erayga',
  'Shadda': 'Shadda',
  'A doubled letter': 'Xaraf labanlaaban',
  'Practice': 'Layli',
  'Read and choose': 'Akhri oo dooro',
  'The Latin letters only show the sound roughly. Learn the true sound from a teacher.': 'Xarfaha Latin-ka ahi codka si qiyaas ah ayay u muujiyaan. Codka saxda ah macallin ka baro.',
  'Arabic has 28 letters and is read from right to left. Tap a letter to see its shapes.': 'Carabigu wuxuu leeyahay 28 xaraf, waxaana laga akhriyaa midig ilaa bidix. Xaraf taabo si aad u aragto qaababkiisa.',
  'Sound: “{0}”': 'Codka: “{0}”',
  'Alone': 'Keligiis',
  'Middle': 'Dhexe',
  'End': 'Dhammaad',
  'This letter does not join the letter after it.': 'Xarafkan kuma xirmo xarafka ka dambeeya.',
  'A vowel is a small mark above or below a letter.': 'Xarakadu waa calaamad yar oo xarafka korkiisa ama hoostiisa ah.',
  'Fatha (بَ) is a small line above the letter: “a”.': 'Fatxa (بَ) waa xariiq yar oo xarafka korkiisa ah: “a”.',
  'Kasra (بِ) is a small line below the letter: “i”.': 'Kasra (بِ) waa xariiq yar oo xarafka hoostiisa ah: “i”.',
  'Damma (بُ) is a small waw above the letter: “u”.': 'Damma (بُ) waa waaw yar oo xarafka korkiisa ah: “u”.',
  'Sukun (بْ) means the letter has no vowel: it is stopped on.': 'Sukuun (بْ) waxay muujinaysaa in xarafku aanu xarako lahayn: waa lagu joogsadaa.',
  'In the mushaf of this app sukun is a small head: بۡ': 'Mushafka app-kan, sukuuntu waa madax yar: بۡ',
  'A long vowel is held for two counts.': 'Xarakada dheer laba xarako ayaa la jiidaa.',
  'Fatha with alif after it: “aa”. Kasra with yaa after it: “ii”. Damma with waw after it: “uu”.': 'Fatxa oo alif ka dambeyso: “aa”. Kasra oo yaa ka dambeyso: “ii”. Damma oo waaw ka dambeyso: “uu”.',
  'In the mushaf a small alif above a letter (بٰ) is also a long “aa”.': 'Mushafka, alif yar oo xarafka korkiisa ah (بٰ) sidoo kale waa “aa” dheer.',
  'Tanween is a doubled vowel at the end of a word. It adds an “n” sound.': 'Tanwiinku waa xarako labanlaaban oo dhammaadka erayga ah. Waxay ku daraysaa cod “n” ah.',
  'Two fathas (بً): “an”. Two kasras (بٍ): “in”. Two dammas (بٌ): “un”.': 'Laba fatxa (بً): “an”. Laba kasra (بٍ): “in”. Laba damma (بٌ): “un”.',
  'Shadda (بّ) doubles the letter: once without a vowel, then with its vowel.': 'Shadda (بّ) xarafka ayay labanlaabaysaa: mar aan xarako lahayn, kadibna xarakadiisa.',
  'The vowel is written with the shadda.': 'Xarakada waxaa lagu qoraa shadda agteeda.',
  'See and say': 'Eeg oo dheh',
  'With every letter': 'Xaraf kasta',
  'In the Quran': 'Quraanka dhexdiisa',
  'Practise this': 'Ku tababar tan',
  'How is this read?': 'Sidee loo akhriyaa?',
  'Next': 'Xiga',
  'Previous': 'Hore',
  'All right. Well done!': 'Dhammaan waa sax. Mahadsanid!',
  'Good. Practise once more.': 'Waa fiican. Mar kale ku tababar.',
  'Read the lesson again, then try once more.': 'Casharka mar kale akhri, kadibna isku day.',
  'Again': 'Mar kale',
  'Back to the lessons': 'Ku noqo casharrada',
  'Next lesson: {0}': 'Casharka xiga: {0}',
  'Continue here': 'Halkan ka sii wad',
};
