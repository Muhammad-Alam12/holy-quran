/// Static About / Privacy / Terms / Disclaimer texts (English and Urdu).
class LegalDoc {
  const LegalDoc(this.title, this.sections);
  final String title;
  final List<(String, String)> sections;
}

class LegalTexts {
  LegalTexts._();

  static LegalDoc of(String kind, {required bool urdu}) =>
      (urdu ? _ur : _en)[kind] ?? (urdu ? _ur : _en)['about']!;

  static const _en = <String, LegalDoc>{
    'about': LegalDoc('About application', [
      (
        '',
        'Shia Islamic Companion brings the Holy Quran, the duas and ziyarat of Mafatih al-Jinan and Sahifa Sajjadiya, the Fourteen Masumeen (a), a Shia Islamic calendar with its a\'mal, Jafari prayer times, Qibla and a tasbeeh counter together in one offline app.',
      ),
      (
        'Content sources',
        'Quran text and translations are bundled from open datasets. Duas and ziyarat come from Ahlul Bayt Treasures (MIT), the duas.pro Shia Duas API and the Arabic text of Mafatih al-Jinan (al-Kawthar digital edition). Biographical facts and dates are taken from wikishia and the WOFIS "Brief History of the Fourteen Infallibles". Each text shows its own source inside the app.',
      ),
      (
        'Fonts',
        'Amiri, Amiri Quran, Scheherazade New, Noto Naskh Arabic, Noto Nastaliq Urdu, Gulzar, Noto Sans Arabic, Poppins, Inter, Roboto, Lato and Merriweather — all under the SIL Open Font License 1.1 and bundled for offline use.',
      ),
    ]),
    'privacy': LegalDoc('Privacy Policy', [
      (
        '',
        'This app works offline and does not create accounts, collect personal data, show ads or use analytics.',
      ),
      (
        'Data stored on your device',
        'Your settings, favourites, bookmarks, reading position, tasbeeh counts and the location you set are saved only on this device. Uninstalling the app removes them.',
      ),
      (
        'Location',
        'If you choose "Use my current location", the phone\'s location is read once to calculate prayer times and the Qibla direction on the device. It is never sent anywhere.',
      ),
      (
        'Sharing',
        'Text is shared only when you tap Share, through the apps you choose.',
      ),
    ]),
    'terms': LegalDoc('Terms and Conditions', [
      (
        '',
        'The app is provided free of charge, "as is", for personal devotional and educational use.',
      ),
      (
        'Religious content',
        'Texts are reproduced from the published sources named in the app. Please report any error so it can be corrected.',
      ),
      (
        'Liability',
        'The developer is not liable for any loss arising from use of the app, including reliance on calculated prayer times, Qibla direction or Hijri dates.',
      ),
    ]),
    'disclaimer': LegalDoc('Disclaimer', [
      (
        'Dates',
        'Hijri dates are calculated (Umm al-Qura) and can differ by a day or two from local moon sighting. Use the Hijri adjustment and follow your marja and local centre. Where historians report different dates for an event, the app says so.',
      ),
      (
        'Prayer times',
        'Prayer times are calculated with the selected Shia method. Confirm them with your local mosque or centre.',
      ),
      (
        'Translations',
        'Urdu translations from duas.pro appear to be machine-assisted and have not been reviewed by a scholar. Some newly added texts are Arabic only.',
      ),
      (
        'Religious rulings',
        'This app is not a source of religious rulings. Refer to your marja for any question of practice.',
      ),
    ]),
  };

  static const _ur = <String, LegalDoc>{
    'about': LegalDoc('ایپ کے بارے میں', [
      (
        '',
        'شیعہ اسلامی ساتھی میں قرآن مجید، مفاتیح الجنان اور صحیفۂ سجادیہ کی دعائیں اور زیارات، چہاردہ معصومینؑ، اعمال کے ساتھ شیعہ اسلامی کیلنڈر، جعفری اوقاتِ نماز، قبلہ اور تسبیح ایک ہی آف لائن ایپ میں موجود ہیں۔',
      ),
      (
        'مواد کے ماخذ',
        'قرآن کا متن اور تراجم کھلے ڈیٹا سیٹس سے لیے گئے ہیں۔ دعائیں اور زیارات اہل البیت ٹریژرز (MIT)، duas.pro اور مفاتیح الجنان کے عربی متن (الکوثر ڈیجیٹل ایڈیشن) سے ہیں۔ سوانحی معلومات اور تاریخیں ویکی شیعہ سے لی گئی ہیں۔ ہر متن کے ساتھ اس کا ماخذ ایپ میں درج ہے۔',
      ),
      (
        'فونٹس',
        'تمام فونٹس SIL Open Font License 1.1 کے تحت ہیں اور آف لائن استعمال کے لیے ایپ میں شامل ہیں۔',
      ),
    ]),
    'privacy': LegalDoc('رازداری کی پالیسی', [
      (
        '',
        'یہ ایپ آف لائن کام کرتی ہے؛ نہ اکاؤنٹ بناتی ہے، نہ ذاتی معلومات جمع کرتی ہے، نہ اشتہارات دکھاتی ہے۔',
      ),
      (
        'آپ کے فون پر محفوظ معلومات',
        'ترتیبات، پسندیدہ، بک مارکس، تلاوت کا مقام، تسبیح اور مقام صرف اسی فون پر محفوظ رہتے ہیں۔',
      ),
      (
        'مقام',
        'اگر آپ موجودہ مقام استعمال کریں تو وہ صرف اوقاتِ نماز اور قبلہ کے حساب کے لیے فون پر ہی استعمال ہوتا ہے اور کہیں نہیں بھیجا جاتا۔',
      ),
    ]),
    'terms': LegalDoc('شرائط و ضوابط', [
      ('', 'یہ ایپ ذاتی عبادت اور تعلیم کے لیے مفت فراہم کی گئی ہے۔'),
      (
        'مذہبی مواد',
        'متون ایپ میں مذکور شائع شدہ ماخذوں سے لیے گئے ہیں۔ کسی غلطی کی اطلاع دیں تاکہ درست کی جا سکے۔',
      ),
      (
        'ذمہ داری',
        'حساب شدہ اوقاتِ نماز، قبلہ یا ہجری تاریخوں پر انحصار سے ہونے والے کسی نقصان کی ذمہ داری ڈویلپر پر نہیں۔',
      ),
    ]),
    'disclaimer': LegalDoc('اعلانِ دستبرداری', [
      (
        'تاریخیں',
        'ہجری تاریخیں حساب سے نکالی گئی ہیں اور چاند دیکھنے کے مطابق ایک دو دن کا فرق ہو سکتا ہے۔ ہجری تاریخ کی ترتیب استعمال کریں اور اپنے مرجع و مقامی مرکز کی پیروی کریں۔ جہاں مورخین کی روایات مختلف ہیں، ایپ میں اس کی وضاحت ہے۔',
      ),
      (
        'اوقاتِ نماز',
        'اوقاتِ نماز منتخب شیعہ طریقے سے حساب کیے گئے ہیں؛ مقامی مسجد یا مرکز سے تصدیق کریں۔',
      ),
      (
        'تراجم',
        'duas.pro کے اردو تراجم بظاہر مشینی معاونت سے ہیں اور کسی عالم سے نظرثانی شدہ نہیں۔ کچھ نئے متون صرف عربی میں ہیں۔',
      ),
      (
        'شرعی احکام',
        'یہ ایپ شرعی احکام کا ماخذ نہیں؛ عمل کے مسائل میں اپنے مرجع سے رجوع کریں۔',
      ),
    ]),
  };
}
