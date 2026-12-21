"""Builds assets/ahkam/ahkam.json: the rules of purity and prayer, in short.

    python tool/build_ahkam.py <safina.txt> <ghaya.txt>

The two files are the plain text of two old Shafi'i primers, both long out of
copyright: Safinat an-Naja (Salim ibn Sumayr al-Hadrami, d. 1271 AH) and
al-Ghaya wat-Taqrib (Abu Shuja', d. 593 AH). The Arabic of every rule is cut
out of them between two of its own phrases, never typed here. The Somali and
the English are our own rendering of it, point by point.
"""
import json
import re
import sys

SAFINA, GHAYA = 'safina', 'ghaya'

# part, id, Somali name, English name, how the Arabic begins and what follows
# it, the book, the points. A point is (Somali, English); a heading inside a
# rule is ('# ...', '# ...').
RULES = [
    ('purity', 'istinja', 'Sida loo istinjoodo', 'How it is done',
     'والاستنجاء واجب', 'ويجتنب استقبال', GHAYA, [
        ('Waa waajib marka la kaadiyo ama la saxaroodo.',
         'It is obligatory after urine and stool.'),
        ('Waxaa ugu fiican in marka hore dhagax la isticmaalo, kadibna biyo.',
         'Best is to use stones first and then water.'),
        ('Biyo keliya way ku filan yihiin.', 'Water alone is enough.'),
        ('Saddex dhagax oo meesha nadiifiya way ku filan yihiin.',
         'Three stones that clean the place are enough.'),
        ('Haddii mid keliya la isticmaalayo, biyaha ayaa fiican.',
         'If only one of the two is used, water is better.'),
     ]),
    ('purity', 'istinja_stones', 'Shuruudaha istinjada dhagaxa',
     'Conditions of cleaning with stones',
     'شروط إجزاء الحجر', '(فصل', SAFINA, [
        ('In saddex dhagax la isticmaalo.', 'Three stones are used.'),
        ('In meeshu nadiif noqoto.', 'The place becomes clean.'),
        ('In aanay najaasadu qallalin.', 'The impurity has not dried.'),
        ('In aanay najaasadu meel kale u guurin.',
         'It has not moved to another place.'),
        ('In aanay najaaso kale ku darsamin.',
         'No other impurity has come upon it.'),
        ('In aanay ka gudbin meesha ay ka soo baxdo iyo hareeraheeda.',
         'It has not spread beyond the place it comes from and its edges.'),
        ('In aanay biyo gaarin.', 'No water has reached it.'),
        ('In dhagaxyadu daahir yihiin.', 'The stones are pure.'),
     ]),
    ('purity', 'toilet', 'Aadaabta musqusha', 'Manners of the toilet',
     'ويجتنب استقبال', '(فصل', GHAYA, [
        ('Qiblada ha u jeesan, dhabarkana ha u jeedin, marka bannaanka la joogo.',
         'In the open, do not face the Qibla or turn the back to it.'),
        ('Ha ku kaadin, hana ku saxaroon biyo fadhiya.',
         'Not in standing water.'),
        ('Ha ku samayn geed miro leh hoostiis.', 'Not under a fruit tree.'),
        ('Ha ku samayn jidka iyo harka.', 'Not on a road or in the shade.'),
        ('Ha ku samayn god.', 'Not into a hole.'),
        ('Ha hadlin inta aad kaadinayso.', 'Do not speak meanwhile.'),
        ('Qorraxda iyo dayaxa ha u jeesan, dhabarkana ha u jeedin.',
         'Do not face the sun or the moon, or turn the back to them.'),
     ]),
    ('purity', 'wudu_fard', 'Waajibaadka weysada', 'Obligations of wudu',
     'فروض الوضوء ستة', '(فصل', SAFINA, [
        ('Niyada', 'The intention'),
        ('Wejiga oo la mayro', 'Washing the face'),
        ('Gacmaha oo la mayro ilaa xusullada',
         'Washing the arms with the elbows'),
        ('Madaxa oo qayb ka mid ah la masaxo', 'Wiping a part of the head'),
        ('Lugaha oo la mayro ilaa anqawyada',
         'Washing the feet with the ankles'),
        ('Sida ay u kala horreeyaan oo la raaciyo', 'Keeping this order'),
     ]),
    ('purity', 'wudu_sunan', 'Sunnooyinka weysada', 'Sunnahs of wudu',
     'وسننه عشرة أشياء', '(فصل', GHAYA, [
        ('Bisinka', 'Saying Bismillah'),
        ('Calaacalaha oo la mayro inta aan weelka la gelin',
         'Washing the hands before putting them into the vessel'),
        ('Luqluqashada iyo sanka oo biyo la geliyo',
         'Rinsing the mouth and drawing water into the nose'),
        ('Madaxa oo dhan oo la masaxo', 'Wiping the whole head'),
        ('Dhegaha oo la masaxo, gudaha iyo dibadda, biyo cusub',
         'Wiping the ears, inside and outside, with new water'),
        ('Garka cufan oo faraha la dhex mariyo',
         'Passing the fingers through a thick beard'),
        ('Faraha gacmaha iyo lugaha oo la dhex mariyo',
         'Washing between the fingers and the toes'),
        ('Midigta oo laga hormariyo bidixda', 'The right before the left'),
        ('Saddex jeer oo la mayro', 'Three times each'),
        ('Isku xigsiinta', 'No break in it'),
     ]),
    ('purity', 'wudu_conditions', 'Shuruudaha weysada', 'Conditions of wudu',
     'شروط الوضوء عشرة', '(فصل', SAFINA, [
        ('Muslim in uu yahay qofku', 'Being a Muslim'),
        ('In uu wax kala garanayo', 'Being able to tell things apart'),
        ('In aanay jirin caado iyo dhiigga dhalmada',
         'Being free of menstruation and bleeding after birth'),
        ('In aanay jirin wax biyaha u diidaya jirka',
         'Nothing that keeps the water from the skin'),
        ('In aanay xubinta saarnayn wax biyaha beddela',
         'Nothing on the limb that changes the water'),
        ('In uu ogyahay in weysadu waajib tahay',
         'Knowing that wudu is obligatory'),
        ('In aanu waajib ka mid ah u haysan sunno',
         'Not taking one of its obligations for a sunnah'),
        ('Biyo daahir ah oo wax daahiriya', 'Purifying water'),
        ('Waqtiga oo gala, qofka xadathkiisu joogtada yahay (sida kaadi-celin la’aanta)',
         'For someone who cannot keep wudu: that the time has begun'),
        ('Isku xigsiinta, isla qofkaas', 'For the same person: no break in it'),
     ]),
    ('purity', 'wudu_breaks', 'Waxyaabaha weysada buriya',
     'What breaks wudu',
     'نواقض الوضوء أربعة', '(فصل', SAFINA, [
        ('Wax kasta oo ka soo baxa labada dariiq (hore iyo gadaal), sida neef, marka laga reebo manida (iyadu qubays ayay waajibisaa)',
         'Whatever comes out in front or behind, wind too, except semen (it calls for ghusl)'),
        ('Miyirka oo taga, hurdo ama wax kale, marka laga reebo qof fadhiya oo dhulka si fiican ugu fadhiya',
         'Losing the mind by sleep or otherwise, except the sleep of one who sits firmly on the ground'),
        ('Nin iyo naag qaan-gaar ah oo aan mahram isku ahayn oo jirkoodu is taabto, wax u dhexeeya la’aan',
         'The skin of a grown man and a grown woman who are not mahram to each other touching with nothing between'),
        ('Cawrada (hore ama gadaal) oo lagu taabto calaacasha ama faraha gudahooda',
         'Touching the private parts, front or back, with the palm or the inside of the fingers'),
     ]),
    ('purity', 'ghusl_causes', 'Waxyaabaha qubayska waajibiya',
     'What makes ghusl obligatory',
     'موجبات الغسل ستة', '(فصل', SAFINA, [
        ('Galmada, xataa haddii aanay mani iman',
         'Intercourse, also without semen'),
        ('Manida oo soo baxda', 'Semen coming out'),
        ('Caadada (xaydka)', 'Menstruation'),
        ('Dhiigga dhalmada (nifaaska)', 'Bleeding after birth'),
        ('Dhalmada', 'Giving birth'),
        ('Dhimashada', 'Death'),
     ]),
    ('purity', 'ghusl_fard', 'Waajibaadka qubayska', 'Obligations of ghusl',
     'فروض الغسل اثنان', '(فصل', SAFINA, [
        ('Niyada', 'The intention'),
        ('Biyaha oo jirka oo dhan la gaarsiiyo',
         'Water reaching the whole body'),
     ]),
    ('purity', 'ghusl_sunan', 'Sunnooyinka qubayska', 'Sunnahs of ghusl',
     'وسننه خمسة أشياء', '(فصل', GHAYA, [
        ('Bisinka', 'Saying Bismillah'),
        ('Weysada oo laga hormariyo', 'Wudu before it'),
        ('Gacanta oo jirka la mariyo', 'Passing the hand over the body'),
        ('Isku xigsiinta', 'No break in it'),
        ('Midigta oo laga hormariyo bidixda', 'The right before the left'),
     ]),
    ('purity', 'forbidden', 'Waxa xaaraan ah weyso ama qubays la’aan',
     'What is forbidden without wudu or ghusl',
     'من انتقض وضوء', '(فصل', SAFINA, [
        ('# Qofka aan weyso lahayn', '# Without wudu'),
        ('Salaadda', 'Prayer'),
        ('Dawaafka', 'Tawaf'),
        ('Mus-xafka oo la taabto', 'Touching the mushaf'),
        ('Mus-xafka oo la qaado', 'Carrying the mushaf'),
        ('# Qofka janaabada leh', '# In janaba'),
        ('Afartaas kore', 'Those four'),
        ('Masaajidka oo la fadhiyo', 'Staying in the mosque'),
        ('Quraanka oo la akhriyo', 'Reciting the Quran'),
        ('# Haweeneyda caadada qabta', '# In menstruation'),
        ('Lixdaas kore', 'Those six'),
        ('Soonka', 'Fasting'),
        ('In la furo (dalaaqda)', 'Being divorced'),
        ('Masaajidka oo la dhex maro, haddii ay ka baqayso inay wasakhayso',
         'Passing through the mosque if she fears to soil it'),
        ('In laga raaxaysto inta u dhexaysa xudunta iyo jilibka',
         'Enjoyment of what is between the navel and the knee'),
     ]),
    ('purity', 'tayammum', 'Tayamumka: goorta la sameeyo',
     'Tayammum: when it is done',
     'أسباب التيمم ثلاثة', 'غير المحترم', SAFINA, [
        ('Biyo la waayo', 'There is no water'),
        ('Jirro', 'Illness'),
        ('Biyaha oo loo baahan yahay cabbitaanka dad ama xoolo',
         'The water is needed for people or animals to drink'),
     ]),
    ('purity', 'tayammum_fard', 'Waajibaadka tayamumka',
     'Obligations of tayammum',
     'فروض التيمم خمسة', '(فصل', SAFINA, [
        ('Carrada oo la soo qaado', 'Taking up the earth'),
        ('Niyada', 'The intention'),
        ('Wejiga oo la masaxo', 'Wiping the face'),
        ('Gacmaha oo la masaxo ilaa xusullada',
         'Wiping the arms to the elbows'),
        ('Wejiga oo laga hormariyo gacmaha', 'The face before the arms'),
     ]),
    ('purity', 'tayammum_breaks', 'Waxyaabaha tayamumka buriya',
     'What breaks tayammum',
     'مبطلات التيمم', '(فصل', SAFINA, [
        ('Wax kasta oo weysada buriya', 'Whatever breaks wudu'),
        ('Diinta oo laga baxo', 'Leaving Islam'),
        ('In la moodo in biyo la helay, haddii biyo la’aan loo tayamumay',
         'Thinking that there is water, if it was done for want of water'),
     ]),
    ('purity', 'water', 'Biyaha', 'Water',
     'الماء قليل وكثير', '(فصل', SAFINA, [
        ('Biyo yar waa wax ka yar laba qullo; biyo badan waa laba qullo iyo wixii ka badan.',
         'Little water is less than two qullas; much water is two qullas or more.'),
        ('Biyaha yar najaaso ku dhacda way najaasaysaa, xataa haddii aanay isbeddelin.',
         'Little water becomes impure when an impurity falls into it, even if it does not change.'),
        ('Biyaha badan ma najaasoobaan ilaa dhadhankoodu, midabkoodu ama urtoodu isbeddesho.',
         'Much water becomes impure only when its taste, colour or smell changes.'),
     ]),
    ('purity', 'najasa', 'Najaasada iyo sida loo daahiriyo',
     'Impurities and how they are cleaned',
     'النجاسات ثلاث: مغلظة', '(فصل) أقل الحيض', SAFINA, [
        ('# Tan culus: eyga iyo doofaarka', '# Heavy: dog and pig'),
        ('Marka hore najaasada laga saaro, kadibna toddoba jeer la mayro, mid ka mid ahna carro lagu daro.',
         'It is removed, then washed seven times, one of them with earth.'),
        ('# Tan fudud: kaadida wiilka aan laba jir gaarin ee aan caano mooyee wax kale cunin',
         '# Light: urine of a boy under two who takes nothing but milk'),
        ('Najaasada laga saaro, kadibna biyo lagu rusheeyo ilaa ay qariyaan.',
         'It is removed, then water is sprinkled until it covers it.'),
        ('# Tan dhexe: inta kale oo dhan', '# Middle: all others'),
        ('Haddii la arko: midabka, urta iyo dhadhanka waa in la tirtiro.',
         'If it is seen: its colour, smell and taste must go.'),
        ('Haddii aan midab, ur iyo dhadhan lahayn: in biyo la mariyo way ku filan tahay.',
         'If it has no colour, smell or taste: water running over it is enough.'),
     ]),
    ('purity', 'menses', 'Muddada caadada iyo dhiigga dhalmada',
     'How long menstruation and bleeding after birth last',
     'أقل الحيض', '(فصل', SAFINA, [
        ('# Caadada', '# Menstruation'),
        ('Ugu yaraan: maalin iyo habeen', 'At least: a day and a night'),
        ('Badanaa: lix ama toddoba maalmood', 'Mostly: six or seven days'),
        ('Ugu badnaan: 15 maalmood iyo habeennadooda',
         'At most: 15 days with their nights'),
        ('Nadiifnimada laba caado u dhexaysa ugu yaraan: 15 maalmood',
         'Purity between two: at least 15 days'),
        ('# Dhiigga dhalmada', '# After birth'),
        ('Ugu yaraan: in yar oo keliya', 'At least: a moment'),
        ('Badanaa: 40 maalmood', 'Mostly: 40 days'),
        ('Ugu badnaan: 60 maalmood', 'At most: 60 days'),
     ]),
    # ---------------------------------------------------------------- prayer
    ('prayer', 'conditions', 'Shuruudaha salaadda', 'Conditions of prayer',
     'شروط الصلاة ثمانية', 'الأحداث اثنان', SAFINA, [
        ('In la leeyahay weyso, qubayskii waajibayna la qubaystay',
         'Having wudu, and ghusl where it was due'),
        ('In dharka, jirka iyo meeshu najaaso ka nadiif yihiin',
         'No impurity on the clothes, the body and the place'),
        ('Cawrada oo la asturo', 'Covering the awrah'),
        ('Qiblada oo loo jeesto', 'Facing the Qibla'),
        ('Waqtiga oo gala', 'The time having begun'),
        ('In la ogyahay in salaaddu waajib tahay',
         'Knowing that it is obligatory'),
        ('In aan waajib ka mid ah loo haysan sunno',
         'Not taking one of its obligations for a sunnah'),
        ('Waxyaabaha buriya oo laga fogaado', 'Avoiding what breaks it'),
     ]),
    ('prayer', 'awrah', 'Cawrada salaadda', 'The awrah in prayer',
     'العورات أربع', 'وعورة الحرة والأمة', SAFINA, [
        ('Ninka: inta u dhexaysa xudunta iyo jilibka',
         'A man: what is between the navel and the knee'),
        ('Haweeneyda: jirka oo dhan, wejiga iyo calaacalaha mooyee',
         'A woman: the whole body except the face and the hands'),
     ]),
    ('prayer', 'pillars', 'Arkaanta salaadda', 'Pillars of prayer',
     'أركان الصلاة سبعة عشر', '(فصل', SAFINA, [
        ('Niyada', 'The intention'),
        ('Takbiirta xirashada (Allaahu Akbar)', 'The opening takbir'),
        ('Istaagga salaadda waajibka ah, qofkii awooda',
         'Standing in an obligatory prayer, for those who can'),
        ('Faatixada oo la akhriyo', 'Reciting Al-Fatihah'),
        ('Rukuucda', 'Bowing (ruku)'),
        ('Rukuucda oo lagu degganaado', 'Being still in it'),
        ('Ka soo toosidda rukuucda', 'Rising from it'),
        ('Toosidda oo lagu degganaado', 'Being still in it'),
        ('Sujuudda, laba jeer', 'Prostrating twice'),
        ('Sujuudda oo lagu degganaado', 'Being still in it'),
        ('Fadhiga labada sujuudood u dhexeeya',
         'Sitting between the two prostrations'),
        ('Fadhigaas oo lagu degganaado', 'Being still in it'),
        ('Attaxiyaadka dambe', 'The last tashahhud'),
        ('Fadhiga attaxiyaadka dambe', 'Sitting for it'),
        ('Nabiga ﷺ oo lagu salliyo dhexdiisa',
         'The blessing on the Prophet ﷺ in it'),
        ('Salaamta', 'The salam'),
        ('Sida ay u kala horreeyaan oo la raaciyo', 'Keeping this order'),
     ]),
    ('prayer', 'breaks', 'Waxyaabaha salaadda buriya', 'What breaks prayer',
     'تبطل الصلاة بأربع عشرة', '(فصل', SAFINA, [
        ('Weysada oo jabta', 'Losing wudu'),
        ('Najaaso ku dhacda, haddii aan isla markiiba la tuurin iyada oo aan la qaadin',
         'Impurity falling on you, unless it is thrown off at once without carrying it'),
        ('Cawrada oo bannaanta, haddii aan isla markiiba la asturin',
         'The awrah being uncovered, unless it is covered at once'),
        ('Laba xaraf ama hal xaraf oo macno leh oo si ula kac ah loogu hadlo',
         'Uttering on purpose two letters, or one that has a meaning'),
        ('Wax soonka jebiya oo si ula kac ah loo sameeyo',
         'Doing on purpose what breaks the fast'),
        ('Cunto badan, xataa haddii la illoobay',
         'Eating much, even in forgetfulness'),
        ('Saddex dhaqdhaqaaq oo isku xiga, xataa haddii la illoobay',
         'Three movements in a row, even in forgetfulness'),
        ('Boodo weyn ama garaacid xad dhaaf ah',
         'A great leap or a violent blow'),
        ('Rukni falid ah (sida rukuuc) oo si ula kac ah loogu daro',
         'Adding on purpose a pillar that is an act'),
        ('Imaamka oo laba rukni oo falid ah laga hormaro',
         'Being two such pillars ahead of the imam'),
        ('Imaamka oo laba rukni laga dib dhaco, cudurdaar la’aan',
         'Being two behind him without an excuse'),
        ('Niyada in salaadda la jaro', 'Intending to break it off'),
        ('Jaritaankeeda oo wax lagu xiro', 'Making its end depend on something'),
        ('In laga labalabeeyo jaritaankeeda',
         'Wavering about breaking it off'),
     ]),
    ('prayer', 'abad', 'Sunnooyinka haddii la illoobo la sujuudo',
     'Sunnahs for which one prostrates when they are left out',
     'أبعاض الصلاة سبعة', '(فصل', SAFINA, [
        ('Attaxiyaadka hore', 'The first tashahhud'),
        ('Fadhigiisa', 'Sitting for it'),
        ('Nabiga ﷺ oo lagu salliyo dhexdiisa',
         'The blessing on the Prophet ﷺ in it'),
        ('Reerka Nabiga oo lagu salliyo attaxiyaadka dambe',
         'The blessing on his family in the last tashahhud'),
        ('Qunuudka', 'The qunut'),
        ('Istaaggiisa', 'Standing for it'),
        ('Nabiga ﷺ, reerkiisa iyo asxaabtiisa oo lagu salliyo dhexdiisa',
         'The blessing on the Prophet ﷺ, his family and companions in it'),
     ]),
    ('prayer', 'sahw', 'Goorta la sameeyo sujuudda sahwiga',
     'When to make the prostration of forgetfulness',
     'أسباب سجود السهو أربعة', '(فصل', SAFINA, [
        ('Marka laga tago mid ka mid ah toddobada sunno ee kor ku xusan, ama qayb ka mid ah',
         'When one of the seven sunnahs above, or a part of it, is left out'),
        ('Marka la illoobo oo la sameeyo wax ula kac u buriya salaadda, illoobidna aan burin',
         'When something is done in forgetfulness that breaks the prayer only on purpose'),
        ('Marka rukni hadal ah (sida Faatixada) meel aan ahayn lagu akhriyo',
         'When a pillar that is spoken is said in another place'),
        ('Marka rukni falid ah la sameeyo iyada oo laga shakiyo inuu dheeraad yahay',
         'When a pillar that is an act is done and may be one too many'),
     ]),
    ('prayer', 'times', 'Waqtiyada aan la tukan sunnada aan sabab lahayn',
     'When a prayer without a cause is forbidden',
     'تحرم الصلاة التي', '(فصل', SAFINA, [
        ('Marka qorraxdu soo baxdo, ilaa ay waran qiyaastii kor u kacdo',
         'At sunrise, until the sun is a spear high'),
        ('Marka qorraxdu bartamaha joogto, ilaa ay ka weecato, Jimcaha mooyee',
         'When it stands at its highest, until it passes, except on Friday'),
        ('Marka qorraxdu huruud noqoto, ilaa ay dhacdo',
         'When it turns yellow, until it sets'),
        ('Salaadda Subax kadib, ilaa qorraxdu ka soo baxdo',
         'After the Fajr prayer, until sunrise'),
        ('Salaadda Casar kadib, ilaa qorraxdu ka dhacdo',
         'After the Asr prayer, until sunset'),
     ]),
]


# The cards of the page: part, Somali name, English name, the rules in them.
GROUPS = [
    ('purity', 'Istinjo', 'Cleaning after the toilet',
     ['istinja', 'istinja_stones', 'toilet']),
    ('purity', 'Weyso', 'Wudu',
     ['wudu_fard', 'wudu_sunan', 'wudu_conditions', 'wudu_breaks']),
    ('purity', 'Qubays', 'Ghusl',
     ['ghusl_causes', 'ghusl_fard', 'ghusl_sunan', 'forbidden', 'menses']),
    ('purity', 'Tayamum', 'Tayammum',
     ['tayammum', 'tayammum_fard', 'tayammum_breaks']),
    ('purity', 'Biyaha iyo najaasada', 'Water and impurity',
     ['water', 'najasa']),
    ('prayer', 'Salaadda ka hor', 'Before the prayer',
     ['conditions', 'awrah', 'times']),
    ('prayer', 'Salaadda gudaheeda', 'In the prayer', ['pillars', 'breaks']),
    ('prayer', 'Illowga salaadda', 'Forgetting in the prayer',
     ['abad', 'sahw']),
]

# Slips of the typed copies, put right as the printed books have them.
SPELLING = {
    'اخر': 'آخر', 'القران': 'القرآن', 'الادمي': 'الآدمي', 'الال': 'الآل',
    'واله': 'وآله', 'والمولاة': 'والموالاة', 'أوسبع': 'أو سبع',
    'ولاحد': 'ولا حد', 'الإعتدال': 'الاعتدال',
}


def spell(s):
    s = s.replace('(فصل ) ', '')
    return re.sub(r'\w+', lambda m: SPELLING.get(m[0], m[0]), s)


def plain(s):
    """The letters alone, and where each one was."""
    keep = [(i, c) for i, c in enumerate(s)
            if not re.match('[\u064b-\u0652\u0670\u0640]', c)]
    return ''.join(c for _, c in keep), [i for i, _ in keep]


def cut(text, start, end):
    letters, at = plain(text)
    i = letters.find(start)
    assert i >= 0 and letters.count(start) == 1, (start, letters.count(start))
    j = letters.find(end, i + len(start))
    assert j > i, (start, end)
    found = text[at[i]:at[j]].strip(' .،(')
    assert 10 < len(found) < 1400, (start, len(found))
    return found


def main():
    books = {k: re.sub(r'\s+', ' ', open(p, encoding='utf-8').read())
             for k, p in ((SAFINA, sys.argv[1]), (GHAYA, sys.argv[2]))}
    rules = {}
    for part, name, so, en, start, end, book, points in RULES:
        assert name not in rules
        rules[name] = {
            'id': name, 'so': so, 'en': en,
            'ar': spell(cut(books[book], start, end)), 'book': book,
            'points': [list(p) for p in points],
        }
    placed = [n for *_, names in GROUPS for n in names]
    assert sorted(placed) == sorted(rules)
    out = [{'part': part, 'so': so, 'en': en,
            'rules': [rules[n] for n in names]}
           for part, so, en, names in GROUPS]
    with open('assets/ahkam/ahkam.json', 'w', encoding='utf-8',
              newline='\n') as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write('\n')
    for r in rules.values():
        n = sum(not p[0].startswith('#') for p in r['points'])
        print(r['id'], n, '|', r['ar'])


main()
