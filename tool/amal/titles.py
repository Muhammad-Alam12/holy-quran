"""English titles (app-written) and Hijri day/night for each Mafatih
al-Jinan month section. Urdu titles are Mafatih's own (mafatih.duas.co)."""
import re

MONTH_EN = ['Muharram', 'Safar', "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Thaniya",
            'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhu al-Qa'dah", 'Dhu al-Hijjah']
SLUG_MONTH = {'muharram': 1, 'safar': 2, 'rabi-awal': 3, 'rabi-sani': 4, 'jamadi-awal': 5, 'jamadi-sani': 6,
              'rajab': 7, 'shaban': 8, 'ramadan': 9, 'shawal': 10, 'zeeqad': 11, 'zilhajj': 12}


def ordinal(n):
    return f"{n}{'th' if 11 <= n % 100 <= 13 else {1: 'st', 2: 'nd', 3: 'rd'}.get(n % 10, 'th')}"


NAMED = {
    'muharram-common': ("A'mal of the month of Muharram", None, None),
    'shabe-ashoor': ('Night of Ashura (eve of 10th Muharram)', 10, 'night'),
    'ashoor-amaal': ("A'mal of the day of Ashura", 10, 'day'),
    'ashoor-false-ahadees': ('Fabricated reports about the day of Ashura', 10, 'day'),
    'ziarat-ashoora': ('Ziyarat Ashura (day of Ashura)', 10, 'day'),
    'dua-alqama': ("Dua Alqama (after Ziyarat Ashura)", 10, 'day'),
    'ziarat-ashoora-2': ('Ziyarat Ashura Ghayr Ma\'rufa (less-known Ziyarat Ashura)', 10, 'day'),
    'ziarat-ashoor-end': ('Ziyarat at the end of the day of Ashura', 10, 'day'),
    'safar-common': ("Common a'mal of the month of Safar", None, None),
    'safar-day20': ("20th Safar – day of Arba'in", 20, 'day'),
    'safar-day-last': ('Last day of Safar', 'last', 'day'),
    'rabi-awal-1to14': ("A'mal of 1st to 14th Rabi al-Awwal", None, None),
    'rabi-awal-17': ("A'mal of 17th Rabi al-Awwal – birth of the Prophet (s)", 17, 'day'),
    'ziarat-ameer-maulid-nabi': ("Ziyarat of Imam Ali (a) on the Prophet's (s) birthday", 17, 'day'),
    'rabi-sani': ("A'mal of the month of Rabi al-Thani", None, None),
    'jamadi-awal': ("A'mal of the month of Jumada al-Ula", None, None),
    'rajab-merits': ('Merits of the month of Rajab', None, None),
    'rajab-daily-duas': ('Daily duas of Rajab', None, None),
    'ziarat-rajabiya': ('Ziyarat Rajabiyya', None, None),
    'rajab-regular-dua': ('Dua after every prayer in Rajab', None, None),
    'rajab-common2': ("More common a'mal of Rajab", None, None),
    'raghaib': ("A'mal of Laylat al-Raghaib (first Thursday night of Rajab)", None, 'night'),
    'ziarat-rajab15': ('Ziyarat of Imam Husayn (a) on 15th Rajab (second ziyarat)', 15, 'day'),
    'umm-daud': ("A'mal Umm Dawud (15th Rajab)", 15, 'day'),
    'rajab-night27': ("27th Rajab night – Laylat al-Mab'ath", 27, 'night'),
    'rajab-day27': ("27th Rajab – day of the Mab'ath (Bi'tha)", 27, 'day'),
    'rajab-day-last': ('Last day of Rajab', 'last', 'day'),
    'shaban-roza': ("Merit of fasting in Sha'ban", None, None),
    'shaban-common': ("Common a'mal of Sha'ban", None, None),
    'shaban-salawat': ("Sha'ban salawat at noon (zawal)", None, None),
    'shaban-munajat': ("Munajat Sha'baniyya", None, None),
    'shaban-night15': ("15th Sha'ban night – Laylat al-Nisf (birth of Imam al-Mahdi (aj))", 15, 'night'),
    'ziarat-shaban15': ("Ziyarat of Imam Husayn (a) on 15th Sha'ban", 15, 'night'),
    'shaban-end': ("A'mal of the end of Sha'ban", 'last', None),
    'shaban-last-night-dua': ("Dua of the last night of Sha'ban", 'last', 'night'),
    'ramadan-merits': ('Merits of the month of Ramadan', None, None),
    'ramadan-common': ('Duas after every prayer in Ramadan', None, None),
    'ramadan-iftar': ("A'mal at the time of iftar", None, None),
    'ramadan-nights-common1': ('Surahs and dua of every night of Ramadan', None, 'night'),
    'dua-iftatah': ('Dua Iftitah (every night of Ramadan)', None, 'night'),
    'ramadan-nights-common2': ('Other duas of the nights of Ramadan', None, 'night'),
    'ramadan-nights-common3': ('Prayers of every night of Ramadan', None, 'night'),
    'ramadan-sahar-amaal': ('Sahari meal and Surah al-Qadr', None, 'night'),
    'dua-sahar-baha': ('Dua Sahar (Baha)', None, 'night'),
    'dua-thumali': ('Dua Abu Hamza al-Thumali', None, 'night'),
    'dua-sahar-uddat': ("Dua Sahar 'Ya Uddati'", None, 'night'),
    'dua-sahar-mafza': ("Dua Sahar 'Ya Mafza'i'", None, 'night'),
    'ramadan-sahar-tasbihat': ('Tasbihat at sahar', None, 'night'),
    'roza-niyat': ('Intention (niyyah) of the fast', None, None),
    'ramadan-days-common1': ('Daily dua of Ramadan narrated by Shaykh Tusi and Sayyid Ibn Tawus', None, 'day'),
    'ramadan-days-tasbih': ('Daily tasbihat of Ramadan', None, 'day'),
    'ramadan-days-salawat': ('Salawat on the Prophet (s) on the days of Ramadan', None, 'day'),
    'ramadan-days-common2': ('Another daily dua of Ramadan', None, 'day'),
    'ramadan-days-common3': ('Other duas and adhkar of the days of Ramadan', None, 'day'),
    'ramadan-moon-sighting': ('Duas on sighting the new moon of Ramadan', 1, 'night'),
    'awal-mah': ('Prayer of the first day of the month', 1, 'day'),
    'shabe-qadr': ("Common a'mal of the Nights of Qadr", None, 'night'),
    'ramadan-last10-common': ('Common duas of the last ten nights of Ramadan', None, 'night'),
    'ramadan-juma-last': ("Dua of the last Friday of Ramadan (Jumu'at al-Wida)", None, 'day'),
    'ramadan-night-last': ('Last night of Ramadan', 'last', 'night'),
    'ramadan-day-last': ('30th Ramadan – last day', 30, 'day'),
    'dua-ramadan-wida': ('Dua of farewell to Ramadan', 'last', None),
    'ramadan-nights-namaz': ('Prayers for each night of Ramadan', None, 'night'),
    'shawal-night1': ('Night of Eid al-Fitr', 1, 'night'),
    'shawal-day1': ('1st Shawwal – Eid al-Fitr', 1, 'day'),
    'zeeqad-common': ("A'mal of the month of Dhu al-Qa'dah", None, None),
    'zeeqad-day25': ("25th Dhu al-Qa'dah – Dahw al-Ard", 25, 'day'),
    'zeeqad-day-last': ("Last day of Dhu al-Qa'dah", 'last', 'day'),
    'zilhajj-first10': ("A'mal of the first ten days of Dhu al-Hijjah", None, None),
    'zilhajj-night9': ('Night of Arafah (9th Dhu al-Hijjah)', 9, 'night'),
    'amaal-roz-arafa': ("A'mal of the day of Arafah", 9, 'day'),
    'dua-arafa': ('Dua Arafah of Imam Husayn (a)', 9, 'day'),
    'zilhajj-day10': ('10th Dhu al-Hijjah – Eid al-Adha', 10, 'day'),
    'zilhajj-day18': ('18th Dhu al-Hijjah – Eid al-Ghadir', 18, 'day'),
    'zilhajj-day24': ('24th Dhu al-Hijjah – day of Mubahala', 24, 'day'),
    'zilhajj-day-last': ('Last day of Dhu al-Hijjah', 'last', 'day'),
}


def title(slug, month):
    """(English title, day (int | 'last' | None), 'day'|'night'|None)."""
    if slug in NAMED:
        return NAMED[slug]
    m = re.match(r'ramadan-(day|night)(\d+)-dua$', slug)
    if m:
        kind, n = m.group(1), int(m.group(2))
        return (f'Dua for the {ordinal(n)} {kind} of Ramadan', n, kind)
    m = re.match(r'[a-z-]+?-(day|night)(\d+)$', slug)
    if m:
        kind, n = m.group(1), int(m.group(2))
        name = MONTH_EN[month - 1]
        t = f'{ordinal(n)} {name}' if kind == 'day' else f'Night of {ordinal(n)} {name}'
        return (t, n, kind)
    raise KeyError(slug)
