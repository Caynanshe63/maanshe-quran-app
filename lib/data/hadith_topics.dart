/// The hadith by subject: seven parts, each on one page, its headings one
/// after the other. The parts, headings and order are this app's own, not
/// HadeethEnc's: there one hadith is under up to seven categories, some of
/// them about something else. Here each is in one place, under a heading
/// that says what it is about. The hadith themselves are unchanged.
typedef HadithTopic = ({String title, List<int> ids});
typedef HadithPart = ({String title, List<HadithTopic> topics});

/// Hadith the source has a second time, with the one that is shown.
const repeatedHadith = {66512: 65000, 66515: 4314, 66524: 65018};

const hadithParts = <HadithPart>[
  (
    title: 'Quraanka kariimka ah iyo Culuuntiisa',
    topics: [
      (
        title: 'Fadliga akhriska Quraanka',
        ids: [6258, 65054, 6275, 65053, 65055]
      ),
      (title: 'Barashada iyo xifdinta Quraanka', ids: [5913, 65058, 5907]),
      (
        title: 'Suuradaha iyo Aayaadka',
        ids: [65051, 65099, 6208, 6274, 65059, 65060]
      ),
      (title: 'Tafsiirka Aayaadka', ids: [3410, 65061, 65071, 65074, 65075]),
    ]
  ),
  (
    title: 'Xadiiska iyo Culuuntiisa',
    topics: [
      (title: 'Ku dhegganaanta Sunnada', ids: [65005, 65057, 4947, 4295, 4792]),
      (title: 'Qoridda iyo gudbinta xadiiska', ids: [65077, 3686]),
      (title: 'Ka digista beenta Nabiga laga sheego', ids: [65043, 65076]),
    ]
  ),
  (
    title: 'Caqiidada',
    topics: [
      (
        title: 'Islaamka iyo tiirarkiisa',
        ids: [
          4563,
          65000,
          65044,
          3700,
          3689,
          65003,
          4211,
          4176,
          3512,
          3520,
        ]
      ),
      (
        title: 'Towxiidka iyo fadligiisa',
        ids: [
          65007,
          65008,
          3417,
          3418,
          3419,
          3414,
          10098,
          6765,
          65006,
          65033,
          65069,
        ]
      ),
      (
        title: 'Magacyada iyo sifooyinka Ilaahay',
        ids: [10412, 65028, 3354, 6327]
      ),
      (title: 'Shirkiga yar', ids: [3381, 3352, 5928]),
      (
        title: 'Qabuuraha, taallooyinka iyo sawirrada',
        ids: [3330, 3336, 3350, 3375, 10647, 10887, 5934, 5931]
      ),
      (title: 'Qardhaasta', ids: [5273, 6761, 6762]),
      (
        title: 'Sixirka, faalka, xiddigaha iyo baasayska',
        ids: [5981, 5986, 5989, 8918, 65010, 3383, 3407, 3422]
      ),
      (
        title: 'Xad-gudubka diinta iyo ku dayashada umadihii hore',
        ids: [3395, 3420, 8945, 3355, 5353, 5927]
      ),
      (title: 'Kutubta iyo Rususha', ids: [65046, 3272, 5953, 3406, 3389]),
      (
        title: "Malaa'igta, shaydaanka iyo waswaaska",
        ids: [8951, 65013, 65011, 65012, 65105]
      ),
      (title: 'Iimaanka iyo nifaaqa', ids: [6468, 65018, 65020, 3138, 65019]),
      (
        title: 'Camalka Islaamka ka hor iyo ka dib',
        ids: [65002, 65016, 65009, 65015]
      ),
      (
        title: 'Qadarka iyo tawakulka',
        ids: [65038, 65039, 65037, 65040, 4811, 5493, 4721]
      ),
      (title: 'Saxaabada', ids: [3438, 65073, 3409]),
      (
        title: 'Calaamadaha Qiyaamaha',
        ids: [65021, 65027, 65022, 65023, 3110, 65025, 65026]
      ),
      (title: 'Qabriga', ids: [4206, 3010]),
      (title: 'Maalinta Qiyaamaha', ids: [65068, 4950, 5657]),
      (title: 'Xawdka Nabiga', ids: [65030, 65031, 65032]),
      (
        title: 'Janada iyo Naarta',
        ids: [65034, 65035, 65036, 3581, 3702, 5476, 8903]
      ),
    ]
  ),
  (
    title: 'Fiqiga iyo usuushiisa',
    topics: [
      (title: 'Musqusha iyo xaajo gudashada', ids: [3150, 3078, 3079]),
      (title: 'Fidrada iyo cadayga', ids: [3144, 3279, 3588]),
      (
        title: 'Sida loo waysaysto, khufka iyo tayammumka',
        ids: [3033, 3444, 3313, 65081, 65082, 8386, 3014, 3075, 3461]
      ),
      (
        title: 'Fadliga waysada iyo waxa buriya',
        ids: [6263, 65080, 3534, 65083, 3348]
      ),
      (
        title: 'Qubayska iyo xaydka',
        ids: [3310, 3316, 65084, 65085, 3029, 10015, 10014]
      ),
      (title: 'Aadaanka', ids: [3013, 65086, 65087, 6272, 65095]),
      (
        title: 'Fadliga salaadda',
        ids: [3365, 4968, 3591, 6254, 3574, 3732, 4198, 5435]
      ),
      (title: 'Waajibnimada salaadda', ids: [65093, 65094, 6261, 5272]),
      (
        title: 'Sida loo tukado iyo waxa salaadda nuqsaamiya',
        ids: [65096, 65098, 3095, 5378, 10925, 3220, 3096, 65100, 3088]
      ),
      (
        title: 'Adkaarta salaadda',
        ids: [
          3104,
          65101,
          10930,
          65104,
          5377,
          3103,
          10947,
          65102,
          6203,
          10948,
          6259,
          10950,
        ]
      ),
      (
        title: 'Salaadda jamaacada iyo safka',
        ids: [4566, 11287, 3366, 3031, 65097, 3086]
      ),
      (title: 'Qofka ilaawa, shakiya ama jirran', ids: [65088, 11231, 10951]),
      (title: 'Jumcada', ids: [3711, 10036, 3107]),
      (
        title: 'Masaajidda iyo salaadaha sunnaha',
        ids: [65089, 65090, 65092, 65091, 3062]
      ),
      (title: 'Soonka iyo Laylatul Qadr', ids: [4196, 4202]),
      (
        title: 'Xajka, Cumrada iyo tobanka Dulxija',
        ids: [2758, 2759, 2753, 6255]
      ),
      (
        title: 'Sadaqada, masruufka iyo caawinta',
        ids: [5512, 5805, 5346, 4568, 3135, 4186, 6460, 3267]
      ),
      (
        title: 'Guurka iyo dumarka',
        ids: [58066, 58060, 6021, 5794, 5792, 3071, 10603]
      ),
      (title: 'Cuntada iyo cabitaanka', ids: [58120, 58122, 3372, 5798]),
      (title: 'Labiska, timaha iyo cawrada', ids: [2985, 8904, 8914]),
      (title: 'Xalaasha, xaaraanta iyo ruqsada', ids: [4314, 65017, 58259]),
      (title: 'Dhaarta iyo nidarka', ids: [2945, 3359, 2960]),
      (title: 'Dhiigga iyo garsoorka', ids: [2962, 2997, 4304, 64637, 64689]),
      (title: 'Jihaadka', ids: [2969, 2949]),
    ]
  ),
  (
    title: "Fadaa'isha iyo Aadaabta",
    topics: [
      (
        title: 'Fadliga dikriga',
        ids: [
          3575,
          3719,
          3007,
          8402,
          3567,
          5475,
          5507,
          6211,
          5516,
          5517,
          6112,
        ]
      ),
      (title: 'Adkaarta maalinlaha ah', ids: [6082, 5503, 3037, 5932]),
      (title: 'Ducada', ids: [5509, 5382, 5502]),
      (title: 'Cilmiga', ids: [5518, 65047, 65045]),
      (title: 'Niyadda iyo qalbiga', ids: [4560, 4555, 5545]),
      (
        title: 'Camalka wanaagsan iyo abaalkiisa',
        ids: [6337, 65004, 4322, 3553]
      ),
      (
        title: 'Akhlaaqda wanaagsan',
        ids: [5371, 5799, 5803, 5478, 5348, 5351, 4709]
      ),
      (
        title: 'Naxariista iyo fudaydka',
        ids: [8289, 5439, 5796, 5866, 3716, 4319]
      ),
      (
        title: 'Waalidka, qaraabada iyo jaarka',
        ids: [3718, 5367, 5372, 3854, 4965]
      ),
      (
        title: 'Walaalnimada Muslimiinta',
        ids: [4969, 3706, 3017, 5514, 5365, 5332]
      ),
      (title: 'Saaxiibka', ids: [3122, 3127]),
      (title: 'Salaanta', ids: [4243, 5808, 3361]),
      (
        title: 'Carrabka oo la ilaaliyo',
        ids: [5437, 10101, 3475, 5326, 5368, 5474, 5364]
      ),
      (title: 'Sabarka iyo dhibaatada', ids: [3298, 3701, 4204]),
      (title: 'Dambiyada waaweyn', ids: [5359, 2941, 3044, 3331]),
      (title: 'Dulmiga iyo dhibka dadka', ids: [5787, 5811, 5331, 4711, 5375]),
      (title: 'Towbadda', ids: [4318, 4817, 65063, 3756]),
      (title: 'Adduunka iyo hawada nafta', ids: [3053, 5830, 65049]),
    ]
  ),
  (
    title: 'Dacwada iyo Xisbada',
    topics: [
      (title: 'Diinta oo dadka loogu yeero', ids: [3390, 3373, 5354, 11220]),
      (
        title: 'Macruufka, xumaanta iyo naseexada',
        ids: [65001, 3341, 3470, 4309]
      ),
      (
        title: "Madaxda iyo mas'uuliyadda",
        ids: [5819, 5335, 5330, 4935, 3061, 3156, 3481, 58218, 58223]
      ),
    ]
  ),
  (
    title: 'Siirada iyo Taariikhda',
    topics: [
      (title: 'Akhlaaqda Nabiga', ids: [6180, 8265, 6389]),
      (title: 'Noloshiisa iyo dhaqankiisa', ids: [65050, 3476, 3317, 5733]),
    ]
  ),
];
