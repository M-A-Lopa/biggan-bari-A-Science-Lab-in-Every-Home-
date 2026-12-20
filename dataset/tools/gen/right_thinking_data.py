"""Mission challenges, 20 Dec 2026. Data only; used by expand_student_sentences.py.

RIGHT_THINKING: the student's idea is right but the answer came out wrong, or the reason is only a few words.
"""
# Short reasons that fit many challenges: key -> (Bangla, Banglish, feedback). One split group per key.
# SHORT_AGAIN is the same idea as students also say it.
SHORT = {
 "gun": ("গুণ করতে হবে", "gun korte hobe", "গুণ করার ভাবনাটা ঠিক! 👍 এবার গুণফল আর এককটা আরেকবার মিলিয়ে দেখো।"),
 "vag": ("ভাগ করতে হবে", "vag korte hobe", "ভাগ করার ভাবনাটা ঠিক! 👍 কোনটাকে কোনটা দিয়ে ভাগ করছ, আর একক কী, আরেকবার দেখো।"),
 "gunjog": ("আগে গুণ করে তারপর যোগ করতে হবে", "age gun kore tarpor jog korte hobe", "ধাপ দুটো ঠিক ধরেছ! 👍 এবার গুণফলে দশমিকটা ঠিক জায়গায় বসেছে কি না দেখো।"),
 "gunvag": ("হাজার দিয়ে গুণ করে 3600 দিয়ে ভাগ করতে হবে", "hajar diye gun kore 3600 diye vag korte hobe", "নিয়মটা ঠিক! 👍 এবার হিসাবটা ধাপে ধাপে আরেকবার করো।"),
 "shotokora": ("ভাগ করে 100 দিয়ে গুণ করতে হবে", "vag kore 100 diye gun korte hobe", "শতকরা বের করার ভাবনাটা ঠিক! 👍 কোনটা ওপরে আর কোনটা নিচে বসবে, আরেকবার ভাবো।"),
}
SHORT_AGAIN = {
 "gun": ("গুণ করেছি", "gun korsi"), "vag": ("ভাগ করেছি", "vag korsi"),
 "gunjog": ("গুণ করে যোগ করেছি", "gun kore jog korsi"), "gunvag": ("1000 দিয়ে গুণ আর 3600 দিয়ে ভাগ করেছি", "1000 diye gun ar 3600 diye vag korsi"),
 "shotokora": ("ভাগ দিয়ে 100 গুণ করেছি", "vag diye 100 gun korsi"),
}

# challenge -> [(wrong answer, SHORT key) or (wrong answer, Bangla, Banglish, feedback)]
RIGHT_THINKING = {
"PHY_CH01_CH001": [("6000", "gun"), ("6000", "প্রতিটা স্প্যান 150 m, তাই 41 বার নিতে হবে", "protita span 150 m, tai 41 bar nite hobe", "ভাবনাটা একদম ঠিক! 👍 এবার 41 বার নেওয়ার হিসাবটা আরেকবার করো।")],
"PHY_CH01_CH002": [("61.5", "vag"), ("0.615", "মিটার থেকে বড় একক কিলোমিটারে গেলে সংখ্যা কমবে", "meter theke boro ekok kilometer e gele shongkha kombe", "ঠিক ভেবেছ, সংখ্যা কমবে! 👍 কত গুণ কমবে, সেটা আরেকবার দেখো।")],
"PHY_CH01_CH003": [("গ", "ভর মাপার SI একক কিলোগ্রাম, গ্রাম না", "vor mapar SI ekok kilogram, gram na", "ভরের এককটা ঠিক বলেছ! 👍 তোমার বেছে নেওয়া সারিতে কি সেটাই আছে?"), ("ঘ", "মিটার, কিলোগ্রাম আর সেকেন্ড", "meter, kilogram ar second", "তিনটাই ঠিক মনে আছে! 👍 এবার সারিগুলোর সাথে একটা একটা করে মেলাও।")],
"PHY_CH01_CH004": [("0.01", "vag"), ("0.01", "প্রধান স্কেলের এক ঘরকে ভার্নিয়ারের ঘরের সংখ্যা দিয়ে ভাগ", "prodhan scale er ek ghor ke vernier er ghorer shongkha diye vag", "নিয়মটা ঠিক! 👍 ভাগফলে দশমিকের জায়গাটা আরেকবার দেখো।")],
"PHY_CH01_CH005": [("24.07", "gunjog"), ("25.4", "মিলে যাওয়া দাগের মানটুকু প্রধান স্কেলের পাঠের সাথে যোগ হবে", "mile jawa dager mantuku prodhan scale er pather shathe jog hobe", "ঠিক পথে আছ! 👍 মিলে যাওয়া দাগটার মান কত mm, সেটা আরেকবার বের করো।")],
"PHY_CH01_CH006": [("ক", "কয়েকবার মেপে গড় নিতে হবে", "koyekbar mepe gor nite hobe", "ভাবনাটা ঠিক! 👍 তোমার বেছে নেওয়া উত্তরে কি সেই কথাই আছে?"), ("গ", "একবারের মাপে ভুল থাকতে পারে", "ekbarer mape vul thakte pare", "ঠিক বলেছ, একবারের মাপে ভরসা কম! 👍 তাহলে কোন কাজটায় ভরসা বাড়ে?")],
"PHY_CH01_CH007": [("0.1", "vag"), ("0.001", "পিচটা বৃত্তাকার স্কেলের সব ঘরে সমান ভাগ হয়ে যায়", "pitch ta brittakar scale er shob ghore shoman vag hoye jay", "ভাবনাটা ঠিক! 👍 ভাগফলে কয়টা শূন্য হবে, আরেকবার গুনে দেখো।")],
"PHY_CH01_CH008": [("7.2", "gunjog"), ("3.042", "বৃত্তাকার স্কেলের ঘরগুলোকে ন্যূনাঙ্ক দিয়ে mm বানিয়ে রৈখিক পাঠে যোগ", "brittakar scale er ghor gulo ke nunanko diye mm baniye roikhik pathe jog", "নিয়মটা ঠিক! 👍 বৃত্তাকার স্কেলের অংশটুকু কত mm হলো, আরেকবার হিসাব করো।")],
"PHY_CH01_CH009": [("0.0342", "vag"), ("0.342", "মিটার অনেক বড় একক, তাই সংখ্যাটা অনেক ছোট হবে", "meter onek boro ekok, tai shongkhata onek choto hobe", "ঠিক ভেবেছ! 👍 মিলি মানে কত ভাগের এক ভাগ, সেটা মনে করে দশমিকটা আবার বসাও।")],
"PHY_CH01_CH010": [("25", "shotokora"), ("0.25", "মোট মাপের তুলনায় ত্রুটিটা কত ভাগ, সেটা শতকরায়", "mot maper tulonay truti ta koto vag, sheta shotokoray", "আপেক্ষিক ত্রুটির মানে ঠিক ধরেছ! 👍 হিসাবটা আরেকবার করো।")],
"PHY_CH01_CH011": [("5", "বাহু সবচেয়ে বড় হলে ক্ষেত্রফল কত বাড়ে, সেটা বের করতে হবে", "bahu shobcheye boro hole khetrofol koto bare, sheta ber korte hobe", "ভাবনাটা ঠিক! 👍 বাড়তি ক্ষেত্রফলটা মাপা ক্ষেত্রফলের কত ভাগ, আরেকবার হিসাব করো।"), ("5.6", "সর্বোচ্চ ক্ষেত্রফল থেকে মাপা ক্ষেত্রফল বিয়োগ", "shorbocho khetrofol theke mapa khetrofol biyog", "প্রথম ধাপটা ঠিক! 👍 এরপর বিয়োগফলটাকে শতকরায় নিতে আর কী লাগবে?")],
"PHY_CH01_CH012": [("খ", "পুকুর অনেক লম্বা, ছোট যন্ত্রে মাপা যাবে না", "pukur onek lomba, choto jontre mapa jabe na", "ঠিক বলেছ! 👍 তোমার বেছে নেওয়া যন্ত্রটা কি যথেষ্ট লম্বা?"), ("ক", "লম্বা জিনিস মাপতে লম্বা যন্ত্র লাগে", "lomba jinish mapte lomba jontro lage", "ভাবনাটা ঠিক! 👍 চারটার মধ্যে সবচেয়ে লম্বা কোনটা, আবার দেখো।")],
"PHY_CH02_CH001": [("2010", "gun"), ("201000", "কিলোমিটার ভেঙে মিটার করলে সংখ্যা বড় হবে", "kilometer venge meter korle shongkha boro hobe", "ঠিক ভেবেছ! 👍 কত গুণ বড় হবে, শূন্যগুলো আরেকবার গুনে দেখো।")],
"PHY_CH02_CH002": [("ক", "কিলো মানে এক হাজার", "kilo mane ek hajar", "ঠিক! 👍 এক হাজারে কয়টা শূন্য, গুনে ঘাতটা আবার মেলাও।"), ("ঘ", "1 কিলোমিটারে যত মিটার, কিলোর মান তত", "1 kilometer e joto meter, kilo r man toto", "ভাবনাটা ঠিক! 👍 সংখ্যাটা 1 এর চেয়ে বড়, না ছোট?")],
"PHY_CH02_CH003": [("83.8", "vag"), ("0.5", "পুরো পথকে পুরো সময় দিয়ে ভাগ, একক বদলে নিয়ে", "puro poth ke puro shomoy diye vag, ekok bodle niye", "নিয়মটা ঠিক! 👍 km আর মিনিট দুটোই বদলেছ তো? আরেকবার দেখো।")],
"PHY_CH02_CH004": [("ক", "সব সময় সর্বোচ্চ বেগে চলে না", "shob shomoy shorbocho bege chole na", "ঠিক বলেছ! 👍 কখন কখন বেগ কম থাকে, তার সাথে কোন উত্তরটা মেলে?"), ("ঘ", "থেমে থাকার সময়টাও মোট সময়ে ধরা হয়", "theme thakar shomoy tao mot shomoye dhora hoy", "দারুণ ধরেছ! 👍 তোমার বেছে নেওয়া উত্তরে কি থামার কথা আছে?")],
"PHY_CH02_CH005": [("9.72", "vag"), ("0.097", "এক সেকেন্ডে যেটুকু বেগ বাড়ে সেটাকে m/s এ আনতে হবে", "ek second e jetuku beg bare sheta ke m/s e ante hobe", "ভাবনাটা ঠিক! 👍 km/h থেকে m/s বানানোর হিসাবটা আরেকবার করো।")],
"PHY_CH02_CH006": [("10", "vag"), ("0.6", "যতটা পথ হেঁটেছে সবটাই ধরে সময় দিয়ে ভাগ", "jotota poth heteche shobtai dhore shomoy diye vag", "ঠিক, পুরো পথটাই লাগে! 👍 মিটার আর সেকেন্ড বানিয়েছ কি না, আরেকবার দেখো।")],
"PHY_CH02_CH007": [("5", "vag"), ("0.05", "শুরু থেকে শেষ পর্যন্ত সোজা দূরত্বটাকে সময় দিয়ে ভাগ", "shuru theke shesh porjonto shoja durotto take shomoy diye vag", "ঠিক, এখানে সরণ লাগে! 👍 একক আর দশমিকটা আরেকবার মেলাও।")],
"PHY_CH02_CH008": [("ঘ", "দিনশেষে সে যেখান থেকে বেরিয়েছিল সেখানেই", "dinsheshe she jekhan theke beriyechilo shekhanei", "ঠিক ধরেছ! 👍 শুরু আর শেষ একই জায়গা হলে দুটোর মাঝের তীরটা কত লম্বা?"), ("গ", "সরণে শুধু শুরু আর শেষ দেখতে হয়", "shorone shudhu shuru ar shesh dekhte hoy", "একদম ঠিক নিয়ম! 👍 তোমার উত্তরে কি পুরো পথটা ঢুকে গেছে?")],
"PHY_CH02_CH009": [("28.8", "vag"), ("4.8", "ভাগ করে যে ঘণ্টা পাব সেটাকে মিনিট বানাতে হবে", "vag kore je ghonta pabo sheta ke minute banate hobe", "ধাপগুলো ঠিক! 👍 ঘণ্টা থেকে মিনিট করার হিসাবটা আরেকবার দেখো।")],
"PHY_CH02_CH010": [("12", "দুই বেগে সময় বের করে বিয়োগ করতে হবে", "dui bege shomoy ber kore biyog korte hobe", "ভাবনাটা ঠিক! 👍 দুটো সময়ই মিনিটে আছে কি না, আরেকবার দেখো।"), ("0.192", "আগের সময় থেকে এখনকার সময় বাদ", "ager shomoy theke ekhonkar shomoy bad", "ঠিক পথে আছ! 👍 তোমার উত্তরটা ঘণ্টায়, নাকি মিনিটে?")],
"PHY_CH02_CH011": [("4", "vag"), ("1.44", "শেষ বেগ থেকে শুরুর বেগ বাদ দিয়ে সময় দিয়ে ভাগ", "shesh beg theke shurur beg bad diye shomoy diye vag", "নিয়মটা ঠিক! 👍 বেগটা কোন এককে বসিয়েছ, আরেকবার দেখো।")],
"PHY_CH02_CH012": [("50", "সমত্বরণের দূরত্বের সূত্রে মান বসাতে হবে", "shomottoroner durotter shutre man boshate hobe", "ঠিক সূত্রটাই খুঁজছ! 👍 সময়টা সূত্রে কীভাবে আছে, আরেকবার দেখো।"), ("5000", "শুরুর বেগ শূন্য, তাই ত্বরণের অংশটুকুই থাকে", "shurur beg shunno, tai toroner ongshotukui thake", "দারুণ, প্রথম অংশটা বাদ যাবে! 👍 বাকি অংশের হিসাবটা আরেকবার করো।")],
"PHY_CH02_CH013": [("98", "v² = 2gh দিয়ে করতে হবে", "v² = 2gh diye korte hobe", "সূত্রটা ঠিক! 👍 হিসাব শেষে তুমি কি v পেয়েছ, নাকি v²?"), ("9", "সময় জানা নেই, তাই সময় ছাড়া সূত্রটা লাগবে", "shomoy jana nei, tai shomoy chara shutro ta lagbe", "ঠিক ধরেছ! 👍 সূত্রে মান বসিয়ে শেষ ধাপটা আরেকবার দেখো।")],
"PHY_CH02_CH014": [("100", "সবচেয়ে ওপরে বেগ শূন্য হয়, সেখান থেকেই উচ্চতা বের হবে", "shobcheye upore beg shunno hoy, shekhan thekei uchchota ber hobe", "ঠিক ভেবেছ! 👍 বেগের বর্গ আর ভাগটা আরেকবার হিসাব করো।"), ("7.14", "বেগের বর্গকে 2g দিয়ে ভাগ", "beger borgo ke 2g diye vag", "নিয়মটা ঠিক! 👍 বর্গ করেছ তো, নাকি দুই গুণ?")],
"PHY_CH02_CH015": [("ক", "পৃথিবীর টান তো বন্ধ হয় না", "prithibir tan to bondho hoy na", "একদম ঠিক! 👍 টান থাকলে ত্বরণ কি শূন্য হতে পারে?"), ("ঘ", "g সব সময় নিচের দিকে টানে", "g shob shomoy nicher dike tane", "ঠিক বলেছ! 👍 তোমার বেছে নেওয়া উত্তরে দিকটা কোন দিকে?")],
"PHY_CH03_CH001": [("1.5", "gunvag"), ("19.4", "কিলোমিটারকে মিটার আর ঘণ্টাকে সেকেন্ড বানাতে হবে", "kilometer ke meter ar ghonta ke second banate hobe", "ঠিক পথে আছ! 👍 কোনটা দিয়ে গুণ আর কোনটা দিয়ে ভাগ, আরেকবার মেলাও।")],
"PHY_CH03_CH002": [("0.67", "vag"), ("15", "প্রতি সেকেন্ডে বেগ কতটা বাড়ল সেটাই ত্বরণ", "proti second e beg kotota barlo shetai toron", "ত্বরণের মানে ঠিক বলেছ! 👍 বেগটা বাড়তে কত সেকেন্ড লেগেছে, হিসাবে নিয়েছ?")],
"PHY_CH03_CH003": [("ক", "ক্রিয়া আর প্রতিক্রিয়া বল সমান", "kriya ar protikriya bol shoman", "সূত্রটা ঠিক মনে আছে! 👍 তোমার বেছে নেওয়া উত্তরে কি বল দুটো সমান?"), ("খ", "ধাক্কার সময় দুজনেই দুজনকে একই জোরে ঠেলে", "dhakkar shomoy dujonei dujon ke eki jore thele", "ঠিক ভেবেছ! 👍 কোন উত্তরটা ঠিক এই কথাটাই বলছে?")],
"PHY_CH03_CH004": [("8000", "gun"), ("800000", "বেগটা m/s এ এনে ভরের সাথে গুণ", "beg ta m/s e ene vorer shathe gun", "ধাপগুলো ঠিক! 👍 m/s এ বেগ কত হলো, আরেকবার দেখো।")],
"PHY_CH03_CH005": [("8", "গতিশক্তি বেগের বর্গের ওপর নির্ভর করে", "gotishokti beger borger upor nirvor kore", "একদম ঠিক! 👍 বেগ কত গুণ হয়েছে, তার বর্গ কত?"), ("6400", "দুই বেগের অনুপাতকে বর্গ করতে হবে", "dui beger onupat ke borgo korte hobe", "নিয়মটা ঠিক! 👍 আগে অনুপাতটা বের করো, তারপর বর্গ।")],
"PHY_CH03_CH006": [("2", "vag"), ("0.02", "যত বেশি ভর, একই বলে ত্বরণ তত কম", "joto beshi vor, eki bole toron toto kom", "ভাবনাটা ঠিক! 👍 বল আর ভরের শূন্যগুলো আরেকবার কাটাকাটি করে দেখো।")],
"PHY_CH03_CH007": [("ক", "বল দুটো আলাদা আলাদা জিনিসের ওপর", "bol duto alada alada jinisher upor", "ঠিক ধরেছ! 👍 আলাদা জিনিসের ওপরের বল কি কাটাকাটি হয়?"), ("গ", "টাগবোট পানিকে পেছনে ঠেলে সামনে যায়", "tugboat pani ke pechone thele shamne jay", "দারুণ, আসল বলটা ধরেছ! 👍 কোন উত্তরে পানির কথা আছে?")],
"PHY_CH03_CH008": [("0.3", "ঘর্ষণ বাদ দিয়ে যা থাকে সেটাই ট্রলিকে এগিয়ে নেয়", "ghorshon bad diye ja thake shetai trolley ke egiye ney", "ঠিক ভেবেছ! 👍 ঘর্ষণ কত নিউটন, হিসাবটা আরেকবার করো।"), ("3.04", "আগে লব্ধি বল, তারপর সেটাকে ভর দিয়ে ভাগ", "age lobdhi bol, tarpor sheta ke vor diye vag", "ধাপগুলো ঠিক! 👍 শেষের ভাগে দশমিকটা আরেকবার দেখো।")],
"PHY_CH03_CH009": [("48", "gun"), ("0.48", "থেমে যাওয়ায় আগের ভরবেগের পুরোটাই হারিয়েছে", "theme jaway ager vorbeger purotai hariyeche", "একদম ঠিক! 👍 আগের ভরবেগ কত ছিল, গুণটা আরেকবার করো।")],
"PHY_CH03_CH010": [("24", "vag"), ("2400", "ভরবেগ কত দ্রুত বদলাল সেটাই বল", "vorbeg koto druto bodlalo shetai bol", "সূত্রের মানেটা ঠিক ধরেছ! 👍 দশমিক দিয়ে ভাগটা আরেকবার করো।")],
"PHY_CH03_CH011": [("ক", "সময় বাড়লে বল কমে", "shomoy barle bol kome", "ঠিক! 👍 তোমার বেছে নেওয়া উত্তরে কি বল কমেছে?"), ("ঘ", "একই ভরবেগ বেশি সময় ধরে থামালে জোর কম লাগে", "eki vorbeg beshi shomoy dhore thamale jor kom lage", "ভাবনাটা ঠিক! 👍 কমে কি একেবারে শূন্য হবে, নাকি কিছুটা থাকবে?")],
"PHY_CH03_CH012": [("19.6", "gun"), ("1960", "ওজন বের করে ঘর্ষণ সহগ দিয়ে গুণ", "ojon ber kore ghorshon shohog diye gun", "নিয়মটা ঠিক! 👍 ওজন কত নিউটন হলো, আরেকবার দেখো।")],
"PHY_CH03_CH013": [("ক", "কাদায় চাকা পিছলে যায়", "kaday chaka pichle jay", "ঠিক বলেছ! 👍 পিছলে গেলে ঘর্ষণ বেশি, না কম?"), ("গ", "পিচ্ছিল মাটিতে চাকা ঠেলার মতো ধরা পায় না", "picchil matite chaka thelar moto dhora pay na", "দারুণ ভাবনা! 👍 কোন উত্তরটা এই কথাই বলছে, আবার দেখো।")],
"PHY_CH03_CH014": [("ক", "ঘর্ষণ বাড়াতে হবে", "ghorshon barate hobe", "ঠিক! 👍 তোমার বেছে নেওয়া কাজটায় ঘর্ষণ বাড়ে, নাকি কমে?"), ("খ", "ধীরে চালালে বস্তা পড়বে না", "dhire chalale bosta porbe na", "ঠিক ভেবেছ! 👍 কোন উত্তরে ধীরে চালানোর কথা আছে?")],
"PHY_CH03_CH015": [("50", "মোট ভরবেগ আগেও শূন্য পরেও শূন্য", "mot vorbeg ageo shunno poreo shunno", "নিয়মটা একদম ঠিক! 👍 গ্যাসের ভরবেগ কত, আর রকেটের ভর কত? হিসাবটা আবার মেলাও।"), ("0.5", "গ্যাসের ভরবেগ যত, রকেটের ভরবেগও উল্টো দিকে তত", "gas er vorbeg joto, rocket er vorbeg o ulto dike toto", "ঠিক ধরেছ! 👍 এবার রকেটের বেগ বের করার ভাগটা আরেকবার করো।")],
"PHY_CH03_CH016": [("ক", "গ্যাস নিচে গেলে রকেট ওপরে যায়", "gas niche gele rocket upore jay", "ঠিক বলেছ! 👍 তোমার উত্তরে কি গ্যাসের ধাক্কার কথা আছে, নাকি বাতাসের?"), ("ঘ", "রকেটের বাতাস লাগে না, নিজের গ্যাসই যথেষ্ট", "rocket er batash lage na, nijer gas i jothesto", "দারুণ! 👍 কোন উত্তরে রকেটের নিজের গ্যাসের কথা আছে?")],
"PHY_CH04_CH001": [("10", "gun"), ("1000", "ভর যত বেশি, একই ত্বরণে তত বেশি বল লাগে", "vor joto beshi, eki torone toto beshi bol lage", "ভাবনাটা ঠিক! 👍 ভর আর ত্বরণ নিয়ে হিসাবটা আরেকবার করো।")],
"PHY_CH04_CH002": [("50", "gunvag"), ("0.5", "এক সেকেন্ডে কত মিটার যায় সেটা বের করতে হবে", "ek second e koto meter jay sheta ber korte hobe", "ঠিক, m/s মানে সেটাই! 👍 এক ঘণ্টায় কত সেকেন্ড, মিলিয়ে আবার করো।")],
"PHY_CH04_CH003": [("3000", "gun"), ("18000", "ঘণ্টাকে সেকেন্ড বানিয়ে ওয়াট দিয়ে গুণ", "ghonta ke second baniye watt diye gun", "নিয়মটা ঠিক! 👍 পাঁচ ঘণ্টায় কত সেকেন্ড, আরেকবার দেখো।")],
"PHY_CH04_CH004": [("1.5", "shotokora"), ("0.15", "যতটা আলো পড়ল তার কত ভাগ বিদ্যুৎ হলো", "jotota alo porlo tar koto vag bidyut holo", "কর্মদক্ষতার মানে ঠিক ধরেছ! 👍 উত্তরটা শতকরায় লিখেছ তো?")],
"PHY_CH04_CH005": [("78.9", "gun"), ("5.26", "পুরো মাসে কত kWh লাগল তার দাম বের করতে হবে", "puro mashe koto kWh laglo tar dam ber korte hobe", "ঠিক পথে আছ! 👍 30 রাতে মোট কত kWh হলো, আরেকবার হিসাব করো।")],
"PHY_CH04_CH006": [("29.4", "gun"), ("300", "উচ্চতা কমলে জমা শক্তি কমে, ওজন গুণ উচ্চতা", "uchchota komle joma shokti kome, ojon gun uchchota", "একদম ঠিক! 👍 পানির ওজন কত নিউটন, আরেকবার দেখো।")],
"PHY_CH04_CH007": [("588", "বিভব শক্তি গতিশক্তি হয়ে যায়", "bivob shokti gotishokti hoye jay", "ঠিক ভেবেছ! 👍 সেখান থেকে বেগ পেতে শেষ ধাপটা করেছ তো?"), ("25.4", "2gh এর বর্গমূল", "2gh er borgomul", "নিয়মটা ঠিক! 👍 গুণফল আর বর্গমূলটা আরেকবার হিসাব করো।")],
"PHY_CH04_CH008": [("ঘ", "পানি আগে উঁচুতে থাকে, তারপর নিচে নামে", "pani age uchute thake, tarpor niche name", "ঠিক শুরু করেছ! 👍 উঁচুতে কোন শক্তি থাকে, আর সেটা কোন উত্তরে প্রথমে আছে?"), ("ক", "সবার শেষে বিদ্যুৎ পাওয়া যায়", "shobar sheshe bidyut pawa jay", "ঠিক! 👍 তোমার বেছে নেওয়া উত্তরে কি বিদ্যুৎ শেষে আছে?")],
"PHY_CH04_CH009": [("1.26e9", "gun"), ("2.1e10", "প্রতি সেকেন্ডের শক্তিকে যত সেকেন্ড চলল তা দিয়ে গুণ", "proti second er shokti ke joto second chollo ta diye gun", "একদম ঠিক নিয়ম! 👍 মেগা মানে কত, আর এক ঘণ্টায় কত সেকেন্ড, মিলিয়ে দেখো।")],
"PHY_CH04_CH010": [("9e10", "E = mc² দিয়ে করতে হবে", "E = mc² diye korte hobe", "সূত্রটা ঠিক! 👍 c এর বর্গ নিলে 10 এর ঘাত কত হয়, আরেকবার দেখো।"), ("9e16", "ভরকে আলোর বেগের বর্গ দিয়ে গুণ", "vor ke alor beger borgo diye gun", "নিয়মটা ঠিক! 👍 ভরটা কেজিতে বসিয়েছ তো?")],
"PHY_CH04_CH011": [("ক", "ক্ষমতা মানে প্রতি সেকেন্ডে কত শক্তি", "khomota mane proti second e koto shokti", "ঠিক বলেছ! 👍 তোমার উত্তরে কি 'প্রতি সেকেন্ডে' কথাটা আছে?"), ("গ", "ওয়াট মানে জুল প্রতি সেকেন্ড", "watt mane joule proti second", "একদম ঠিক! 👍 কোন উত্তরটা এই মানের সাথে মেলে?")],
"PHY_CH04_CH012": [("9800", "gun"), ("980000", "পানির ওজনের বিরুদ্ধে যতটা উঁচুতে তুলল", "panir ojoner biruddhe jotota uchute tullo", "ভাবনাটা ঠিক! 👍 ওজন বের করে উচ্চতার সাথে হিসাবটা আরেকবার করো।")],
"PHY_CH04_CH013": [("70", "vag"), ("7000", "এক সেকেন্ডে কতটা কাজ হলো সেটাই ক্ষমতা", "ek second e kotota kaj holo shetai khomota", "ক্ষমতার মানে ঠিক ধরেছ! 👍 ভাগটা আরেকবার করো।")],
"PHY_CH04_CH014": [("7", "shotokora"), ("0.7", "যত ক্ষমতা নিল তার কতটা কাজে লাগল", "joto khomota nilo tar kotota kaje laglo", "ঠিক ভেবেছ! 👍 উত্তরটা শতকরায় লিখেছ তো?")],
"PHY_CH04_CH015": [("19.6", "আগে কাজ বের করে তারপর সময় দিয়ে ভাগ", "age kaj ber kore tarpor shomoy diye vag", "ধাপগুলো ঠিক! 👍 কাজের হিসাবটা আরেকবার মেলাও।"), ("1960", "ওপরে উঠতে যে কাজ, সেটা প্রতি সেকেন্ডে কত", "upore uthte je kaj, sheta proti second e koto", "একদম ঠিক ভাবনা! 👍 কত সেকেন্ড লেগেছে, হিসাবে নিয়েছ তো?")],
"PHY_CH04_CH016": [("খ", "তাড়াতাড়ি করলে ক্ষমতা বেশি", "taratari korle khomota beshi", "ঠিক! 👍 তোমার উত্তরে কি মিতুর ক্ষমতা বেশি?"), ("ক", "কাজ দুজনেরই সমান, সময়টা আলাদা", "kaj dujoneri shoman, shomoy ta alada", "ঠিক ধরেছ! 👍 কাজ সমান রেখে কম সময়ে করলে কোনটা বাড়ে?")],
}

# Short wrong reasons: challenge -> (wrong answer, error category, Bangla, Banglish, feedback, group of the same idea in why_reasoning_data.py)
WRONG_SUM = {
"PHY_CH01_CH001": [("191", "calculation_error", "আমি 150 আর 41 যোগ করেছি", "ami 150 ar 41 jog korechi", "একটা সংখ্যা মিটারে, আরেকটা শুধু গুনতি। 41টা স্প্যানের জায়গায় যোগে কয়টা স্প্যান ধরা হলো?", 3),
 ("191", "calculation_error", "যোগ করতে হবে", "jog korte hobe", "যোগ করলে কী কী যোগ হবে, ভাবো: 150 মিটারের সাথে কি গুনতির সংখ্যা যোগ হয়?", 3)],
}
