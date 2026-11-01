#!/usr/bin/env python3
"""Generates the SnapFast site. Edit EMAIL and FORM_ENDPOINT, then run: python3 build.py"""
import pathlib
EMAIL = ""          # e.g. hello@snapfast.example once the domain email exists
FORM_ENDPOINT = ""  # e.g. a Formspree/Tally/Google Forms endpoint for the waitlist
UPDATED = "1 November 2026"
UPDATED_AR = "1 نوفمبر 2026"
ROOT = pathlib.Path(__file__).parent

def mail(ar=False):
    if EMAIL: return f'<a href="mailto:{EMAIL}">{EMAIL}</a>'
    return "سيُضاف البريد الإلكتروني قريبًا" if ar else "our email address will be added here very soon"

NAV = {
 "en": [("index.html","Home"),("about.html","About"),("privacy.html","Privacy"),("terms.html","Terms"),("contact.html","Contact")],
 "ar": [("index.html","الرئيسية"),("about.html","من نحن"),("privacy.html","الخصوصية"),("terms.html","الشروط"),("contact.html","تواصل")],
}

from i18n import L as XL
LANGS = [("en","English"),("ar","العربية")] + [(k,v["name"]) for k,v in XL.items()]
def ldir(code): return "" if code=="en" else code.lower()+"/"
NAV.update({k:list(zip(["index.html","about.html","privacy.html","terms.html","contact.html"],v["nav"])) for k,v in XL.items()})
MTNOTE = {"ar":"هذه الترجمة آلية وتحتاج إلى مراجعة من متحدث أصلي."}
MTNOTE.update({k:v["mt"] for k,v in XL.items()})
LANGWORD = {"en":"Language","ar":"اللغة"}; LANGWORD.update({k:v["lang"] for k,v in XL.items()})
FOOT = {"en":"© 2026 SnapFast · Not a medical device","ar":"© 2026 سناب فاست · ليس جهازًا طبيًا"}
FOOT.update({k:"© 2026 "+v["foot"] for k,v in XL.items()})

def page(lang, name, title, body):
    rtl = lang == "ar"
    pre = "" if lang=="en" else "../"
    links = "".join(f'<a href="{h}"{" aria-current=page" if h==name else ""}>{t}</a>' for h,t in NAV[lang])
    sw = "".join(f'<a href="{pre}{ldir(c)}{name}" lang="{c}" hreflang="{c}"{" aria-current=true" if c==lang else ""}>{n}</a>' for c,n in LANGS)
    switcher = f'<details class="lang"><summary>{LANGWORD[lang]}</summary><div>{sw}</div></details>'
    alts = "".join(f'<link rel="alternate" hreflang="{c}" href="{pre}{ldir(c)}{name}">' for c,_ in LANGS) + f'<link rel="alternate" hreflang="x-default" href="{pre}{name}">'
    mt = f'<p class="mtnote">{MTNOTE[lang]} <a href="{pre}{name}" lang="en">English</a></p>' if lang!="en" else ""
    html = f'''<!doctype html>
<html lang="{lang}" dir="{"rtl" if rtl else "ltr"}">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title><meta name="description" content="SnapFast: Android app for intermittent fasting and photo meal logging, with a Ramadan mode.">
<link rel="stylesheet" href="{pre}style.css">{alts}</head>
<body><header><div class="wrap"><nav><a class="brand" href="index.html">SnapFast</a>{links}{switcher}</nav></div></header>
<main class="wrap">{mt}{body}</main>
<footer><div class="wrap"><span>{FOOT[lang]}</span></div></footer>
<script>document.querySelectorAll('form[data-endpoint]').forEach(f=>f.addEventListener('submit',e=>{{if(!f.dataset.endpoint){{e.preventDefault();f.querySelector('.msg').hidden=false;}}}}));</script>
</body></html>'''
    out = ROOT / ldir(lang) / name
    out.parent.mkdir(exist_ok=True)
    out.write_text(html, encoding="utf-8")

def shots(ar, caps=None, lang=None):
    p = "../img/" if (ar or caps) else "img/"
    items = [("v0.6-ramadan-hero-ar" if ar else "v0.6-ramadan-hero-en","وضع رمضان: الإفطار والسحور" if ar else "Ramadan mode: iftar and suhoor"),
             ("v0.6-today-ring","صيامك اليوم" if ar else "Your fast today"),
             ("v0.6-shared-platter-coach","الطبق المشترك" if ar else "Splitting a shared platter"),
             ("v0.6-fast-check-verdict","هل هذا يفطر؟" if ar else "Does this break my fast?"),
             ("v0.6-macro-rings","تقديرات يمكنك تعديلها" if ar else "Estimates you can edit"),
             ("v0.6-fast-history","سجل الصيام" if ar else "Fast history"),
             ("v0.6-settings-cycle","اقتراحات الدورة (اختياري)" if ar else "Cycle-aware tips (opt-in)"),
             ("v0.6-paywall","سعر واضح قبل الاشتراك" if ar else "A clear price before you subscribe")]
    if caps: items=[(f,caps[i]) for i,(f,_) in enumerate(items)]
    return '<div class="shots">' + "".join(f'<figure><img src="{p}{f}.webp" alt="{c}" loading="lazy" width="540" height="1080"><figcaption>{c}</figcaption></figure>' for f,c in items) + "</div>"

def form(ar):
    return f'''<form data-endpoint="{FORM_ENDPOINT}" {"action=\""+FORM_ENDPOINT+"\" method=\"post\"" if FORM_ENDPOINT else ""}>
<label class="sr" for="em" hidden>Email</label><input id="em" type="email" name="email" required placeholder="{"بريدك الإلكتروني" if ar else "Your email"}">
<button class="btn" type="submit">{"أخبرني عند الإطلاق" if ar else "Tell me when it launches"}</button>
<p class="msg" hidden>{"قائمة الانتظار غير متصلة بعد. يمكنك مراسلتنا من صفحة التواصل." if ar else "The waitlist isn't connected yet. Please use the Contact page for now. Sorry about that."}</p></form>
<p style="font-size:14px;color:var(--muted)">{"سنستخدم بريدك فقط لإخبارك بموعد الإطلاق، ويمكنك طلب حذفه في أي وقت." if ar else "We'll only use your email to tell you when SnapFast is on Google Play. Ask us any time and we'll delete it."}</p>'''

# ---------------- English ----------------
page("en","index.html","SnapFast – calm fasting and photo meal logging",f'''
<section class="hero"><div>
<h1>Fasting, without the fuss.</h1>
<p class="lead">SnapFast is a small Android app for intermittent fasting. You take a photo of your meal, it gives you a rough estimate you can fix, and it keeps track of your fasting window. It also knows Ramadan: suhoor and iftar times are worked out on your phone.</p>
<p>It's being built by one person in Abu Dhabi and isn't on Google Play yet. If you'd like to know when it is, leave your email below.</p>
{form(False)}
</div><img class="phone" src="img/v0.6-today-ring.webp" alt="SnapFast home screen showing a fasting ring" width="540" height="1080"></section>

<h2>What it does today</h2>
<div class="grid">
<div class="card"><h3>Log a meal with a photo</h3><p>Snap your plate and get an estimate of calories, protein, carbs and fat. Estimates are approximate, so you can change the dish, the portion or any number before saving. Barcode scan and food search are there too.</p></div>
<div class="card"><h3>Food from where you live</h3><p>A list of 396 typical dishes from 13 cuisines, including Gulf, Indian, Turkish and Indonesian food, with values from public nutrition data (USDA and UK CoFID).</p></div>
<div class="card"><h3>Your fasting plan</h3><p>16:8, 18:6, OMAD, 5:2 or your own. Start or end a fast whenever you like, and fix the start time if you forgot. Ending early is okay.</p></div>
<div class="card"><h3>Ramadan mode</h3><p>Suhoor and iftar times for 23 cities (Umm al-Qura for the Gulf), a countdown, gentle iftar ideas like dates and laban, and a quick "does this break my fast?" check.</p></div>
<div class="card"><h3>Kind by design</h3><p>Gentle mode hides calories, weight and streak numbers. Cycle-aware tips are opt-in, and fasting targets switch off if you tell us you're pregnant or breastfeeding.</p></div>
<div class="card"><h3>Private by default</h3><p>No account. Your meals and photos stay on your phone. Health Connect and cloud photo analysis are off unless you turn them on.</p></div>
</div>

<h2>Screens</h2>
{shots(False)}

<h2>Free and Premium</h2>
<p>The free version includes 3 photo scans a day, all fasting plans, Ramadan mode and gentle mode. Premium adds unlimited scans, weekly insights and extra themes, monthly or yearly, with a 7-day free trial. Prices will be shown in Google Play before you pay.</p>
<p class="note">SnapFast is not a medical device and does not diagnose, treat, cure or prevent any medical condition. Please talk to a doctor before fasting, especially if you are pregnant, breastfeeding, have diabetes or have had an eating disorder.</p>
''')

page("en","about.html","About – SnapFast",'''<div class="prose">
<h1>About</h1>
<p>Hi, I'm Mohanashyam (Shyam). I'm building SnapFast on my own, from Abu Dhabi.</p>
<p>I started it because most fasting and calorie apps I tried wanted an account, a long quiz and a subscription before I could log a single meal, and very few understood Ramadan or the food people actually eat here. I wanted something calmer: quick to use, honest about what it doesn't know, and kind on the days that don't go to plan.</p>
<p>It's still early. The photo estimates are rough, the translations are machine-made and need native speakers to review them, and there are surely bugs I haven't found. If you try it and something feels wrong, I'd really like to hear about it.</p>
<p>SnapFast isn't a registered company yet. It's just me for now.</p>
<p><a href="contact.html">Get in touch</a></p></div>''')

page("en","privacy.html","Privacy policy – SnapFast",f'''<div class="prose">
<h1>Privacy policy</h1>
<p>Last updated: {UPDATED}. This applies to the SnapFast Android app and this website. Contact: {mail()}.</p>
<h2>The short version</h2>
<p>SnapFast has no account system. Your meal log, photos and settings are stored only on your phone. A few optional features send data off the phone, and only when you use them. Each one is listed below.</p>
<h2>What stays on your phone</h2>
<p>Meal photos, meal names, calorie and nutrient estimates, times, your fasting plan and history, water and weight logs, your profile for targets (such as age, height, weight and activity level), cycle settings if you turn them on, and app settings. These are kept in the app's private storage. Android backups are turned off for SnapFast, so this data is not copied to cloud backups.</p>
<h2>Photo analysis</h2>
<p>By default, photos are analysed on your phone using Google ML Kit with a model bundled in the app. Google's ML Kit may send diagnostic or usage information to Google, as described in Google's ML Kit documentation.</p>
<p>Optional cloud analysis: if you add your own Google Gemini API key in Settings, the photo you're logging is sent to Google's Gemini API to identify the dish. This uses your key and is covered by Google's terms and privacy policy. SnapFast doesn't ship its own key and doesn't receive the photo itself. If cloud analysis fails, the app falls back to analysis on your phone.</p>
<h2>Barcode and food search</h2>
<p>When you scan a barcode, the barcode number is sent to Open Food Facts to look up the product. No personal information is sent with it.</p>
<h2>Health Connect (optional)</h2>
<p>If you connect Health Connect, SnapFast can read your steps and weight and write nutrition and weight entries. It only does this after you grant permission. This data is used only to show and log your own information in the app. It is not sold, not used for advertising and not shared with anyone. You can remove access at any time in Health Connect settings.</p>
<h2>Purchases</h2>
<p>Subscriptions are handled by Google Play. SnapFast never sees your card details. To check whether Premium is active, the app may send the purchase token from Google Play to our verification server, which asks Google whether the subscription is active. We use this only to unlock Premium.</p>
<h2>Notifications</h2>
<p>Reminders and the fasting timer notification are scheduled on your phone.</p>
<h2>Ads and tracking</h2>
<p>SnapFast does not contain any advertising or analytics SDK. If that ever changes, this policy will be updated first.</p>
<h2>Waitlist and email</h2>
<p>If you join the waitlist or email us, we keep your email only to reply or to tell you about the launch. Ask and we'll delete it.</p>
<h2>Deleting your data</h2>
<p>In the app, go to Settings, then Privacy, then "Delete all my data". Uninstalling the app also removes everything stored on your phone.</p>
<h2>Children</h2>
<p>SnapFast is not meant for children under 13, and fasting is not recommended for anyone under 18 without a doctor's advice.</p>
<h2>Changes</h2>
<p>If our practices change, we'll update this page and the date at the top.</p></div>''')

page("en","terms.html","Terms – SnapFast",f'''<div class="prose">
<h1>Terms of use</h1>
<p>Last updated: {UPDATED}.</p>
<h2>Health disclaimer</h2>
<p>SnapFast is a general wellness app. It is not a medical device and does not diagnose, treat, cure or prevent any medical condition. Calorie and nutrient values are estimates and can be wrong. Ramadan times are calculated on your phone and may differ from your local mosque or authority, so please follow them. The "does this break my fast?" check is general information, not a religious ruling. Ask a scholar, and ask a doctor about medication.</p>
<p>Please consult a healthcare professional for medical advice, and before fasting if you are pregnant, breastfeeding, under 18, have diabetes or another medical condition, take medication, or have a history of eating disorders. Stop fasting and seek help if you feel unwell.</p>
<h2>Subscriptions</h2>
<p>Premium is available as a monthly or yearly subscription through Google Play. The price is shown in Google Play before you confirm.</p>
<p>New subscribers may get a 7-day free trial. If you don't cancel before the trial ends, Google Play charges the subscription price.</p>
<p>Subscriptions renew automatically at the end of each period until you cancel. You can cancel any time in Google Play, then Payments and subscriptions. You keep Premium until the end of the period you paid for.</p>
<p>Refunds are handled under Google Play's refund policy.</p>
<h2>Using the app</h2>
<p>Please use SnapFast for your own personal, lawful use. We work to keep it running and accurate but can't promise it will be error-free. To the extent the law allows, SnapFast is provided "as is".</p>
<h2>Contact</h2>
<p>{mail()}</p></div>''')

page("en","contact.html","Contact – SnapFast",f'''<div class="prose">
<h1>Contact</h1>
<p>I read every message myself, so it might take a day or two to reply.</p>
<p>Email: {mail()}</p>
<p>Bug reports, translation fixes (especially Arabic) and honest feedback are all very welcome.</p></div>''')

# ---------------- Arabic ----------------
page("ar","index.html","سناب فاست – صيام هادئ وتسجيل الوجبات بالصور",f'''
<section class="hero"><div>
<h1>صيام بلا تعقيد.</h1>
<p class="lead">سناب فاست تطبيق أندرويد صغير للصيام المتقطع. تلتقط صورة لوجبتك فيعطيك تقديرًا تقريبيًا يمكنك تعديله، ويتابع نافذة صيامك. ويعرف رمضان أيضًا، فمواعيد السحور والإفطار تُحسب على هاتفك.</p>
<p>يعمل عليه شخص واحد من أبوظبي، ولم يُنشر على Google Play بعد. إن أردت أن نخبرك عند الإطلاق، اترك بريدك.</p>
{form(True)}
</div><img class="phone" src="../img/v0.6-ramadan-hero-ar.webp" alt="شاشة وضع رمضان في سناب فاست" width="540" height="1080"></section>
<h2>ما يقدمه اليوم</h2>
<div class="grid">
<div class="card"><h3>سجّل وجبتك بصورة</h3><p>صوّر طبقك واحصل على تقدير للسعرات والبروتين والكربوهيدرات والدهون. التقديرات تقريبية، فيمكنك تغيير الطبق أو الكمية أو أي رقم قبل الحفظ. ويوجد أيضًا مسح الباركود والبحث عن الأطعمة.</p></div>
<div class="card"><h3>أكل من منطقتك</h3><p>قائمة من 396 طبقًا شائعًا من 13 مطبخًا، منها الخليجي والهندي والتركي، بقيم من بيانات غذائية عامة.</p></div>
<div class="card"><h3>خطة صيامك</h3><p>16:8 أو 18:6 أو وجبة واحدة أو 5:2 أو خطتك الخاصة. ابدأ أو أنهِ الصيام متى شئت، ولا بأس بإنهائه مبكرًا.</p></div>
<div class="card"><h3>وضع رمضان</h3><p>مواعيد السحور والإفطار لـ 23 مدينة (أم القرى للخليج)، وعدّ تنازلي، واقتراحات إفطار لطيفة مثل التمر واللبن، وفحص سريع: "هل هذا يفطر؟".</p></div>
<div class="card"><h3>لطيف في تصميمه</h3><p>الوضع اللطيف يخفي السعرات والوزن وأرقام السلسلة. اقتراحات الدورة اختيارية، وتتوقف أهداف الصيام في حال الحمل أو الرضاعة.</p></div>
<div class="card"><h3>خصوصيتك أولًا</h3><p>لا حاجة لحساب. تبقى وجباتك وصورك على هاتفك. ميزة Health Connect والتحليل السحابي متوقفان ما لم تفعّلهما.</p></div>
</div>
<h2>لقطات</h2>
{shots(True)}
<h2>مجاني ومميز</h2>
<p>النسخة المجانية: 3 عمليات مسح يوميًا، وجميع خطط الصيام، ووضع رمضان، والوضع اللطيف. بريميوم يضيف مسحًا غير محدود وتحليلات أسبوعية وسمات إضافية، باشتراك شهري أو سنوي مع تجربة مجانية لمدة 7 أيام. يظهر السعر في Google Play قبل الدفع.</p>
<p class="note">سناب فاست ليس جهازًا طبيًا ولا يشخّص أي حالة طبية أو يعالجها أو يشفيها أو يمنعها. يُرجى استشارة الطبيب قبل الصيام، خاصة في حال الحمل أو الرضاعة أو السكري أو وجود تاريخ مع اضطرابات الأكل.</p>''')

page("ar","about.html","من نحن – سناب فاست",'''<div class="prose"><h1>من نحن</h1>
<p>مرحبًا، أنا موهانشيام (شيام)، وأبني سناب فاست بمفردي من أبوظبي.</p>
<p>بدأت المشروع لأن معظم تطبيقات الصيام والسعرات التي جربتها كانت تطلب حسابًا واستبيانًا طويلًا واشتراكًا قبل تسجيل وجبة واحدة، وقليل منها يفهم رمضان أو الأكل الذي نتناوله هنا. أردت شيئًا أهدأ: سريعًا، وصادقًا فيما لا يعرفه، ولطيفًا في الأيام التي لا تسير كما خططنا.</p>
<p>ما زال المشروع في بدايته. تقديرات الصور تقريبية، والترجمات آلية وتحتاج مراجعة، وبالتأكيد هناك أخطاء لم أكتشفها بعد. إن جربته ولاحظت شيئًا غير صحيح، يسعدني جدًا أن أسمع منك.</p>
<p>سناب فاست ليس شركة مسجلة بعد، أنا وحدي حاليًا.</p><p><a href="contact.html">تواصل معي</a></p></div>''')

page("ar","privacy.html","سياسة الخصوصية – سناب فاست",f'''<div class="prose"><h1>سياسة الخصوصية</h1>
<p>آخر تحديث: {UPDATED_AR}. التواصل: {mail(True)}. النسخة الإنجليزية هي المرجع في حال الاختلاف.</p>
<h2>باختصار</h2><p>لا يوجد في سناب فاست نظام حسابات. تُحفظ وجباتك وصورك وإعداداتك على هاتفك فقط. بعض الميزات الاختيارية ترسل بيانات خارج الهاتف عند استخدامها فقط، وهي مذكورة أدناه.</p>
<h2>ما يبقى على هاتفك</h2><p>صور الوجبات وأسماؤها وتقديرات السعرات والعناصر الغذائية وأوقاتها، وخطة الصيام وسجله، وسجل الماء والوزن، وبيانات ملفك لحساب الأهداف، وإعدادات الدورة إن فعّلتها، وإعدادات التطبيق. النسخ الاحتياطي في أندرويد متوقف لهذا التطبيق.</p>
<h2>تحليل الصور</h2><p>تُحلَّل الصور افتراضيًا على هاتفك باستخدام Google ML Kit. وقد يرسل ML Kit بيانات تشخيصية أو بيانات استخدام إلى Google وفق وثائقها.</p><p>تحليل سحابي اختياري: إذا أضفت مفتاح Gemini API الخاص بك، تُرسل صورة الوجبة إلى Google Gemini لتحديد الطبق، وفق شروط Google وسياسة خصوصيتها. لا نتلقى الصورة نحن.</p>
<h2>الباركود</h2><p>عند مسح الباركود يُرسل رقمه فقط إلى Open Food Facts للبحث عن المنتج.</p>
<h2>Health Connect (اختياري)</h2><p>بعد موافقتك فقط، يقرأ التطبيق الخطوات والوزن ويكتب بيانات التغذية والوزن. لا تُباع هذه البيانات ولا تُستخدم للإعلانات ولا تُشارك مع أحد، ويمكنك إلغاء الإذن في أي وقت.</p>
<h2>المشتريات</h2><p>تتم الاشتراكات عبر Google Play، ولا نرى بيانات بطاقتك. قد يرسل التطبيق رمز الشراء إلى خادم التحقق لدينا للتأكد من أن الاشتراك فعّال فقط.</p>
<h2>الإعلانات والتتبع</h2><p>لا يحتوي التطبيق على أي أدوات إعلانات أو تحليلات.</p>
<h2>حذف بياناتك</h2><p>من الإعدادات، ثم الخصوصية، ثم "حذف جميع بياناتي". وإلغاء تثبيت التطبيق يحذف كل شيء من هاتفك.</p>
<h2>الأطفال</h2><p>التطبيق غير موجّه لمن هم دون 13 عامًا، ولا يُنصح بالصيام لمن هم دون 18 عامًا دون استشارة الطبيب.</p></div>''')

page("ar","terms.html","الشروط – سناب فاست",f'''<div class="prose"><h1>شروط الاستخدام</h1><p>آخر تحديث: {UPDATED_AR}. النسخة الإنجليزية هي المرجع في حال الاختلاف.</p>
<h2>إخلاء المسؤولية الصحية</h2><p>سناب فاست تطبيق للعافية العامة، وليس جهازًا طبيًا، ولا يشخّص أي حالة طبية أو يعالجها أو يشفيها أو يمنعها. قيم السعرات تقديرية وقد تكون غير دقيقة. مواعيد رمضان محسوبة على هاتفك وقد تختلف عن مواعيد مسجدك أو الجهة الرسمية في بلدك، فاتّبعها. وفحص "هل هذا يفطر؟" معلومات عامة وليس فتوى، فاسأل أهل العلم، واسأل الطبيب عن الأدوية.</p>
<p>يُرجى استشارة مختص رعاية صحية قبل الصيام في حال الحمل أو الرضاعة أو العمر دون 18 أو السكري أو تناول أدوية أو وجود تاريخ مع اضطرابات الأكل. أوقف الصيام واطلب المساعدة إذا شعرت بتوعك.</p>
<h2>الاشتراكات</h2><p>بريميوم متاح باشتراك شهري أو سنوي عبر Google Play، ويظهر السعر قبل التأكيد. قد يحصل المشتركون الجدد على تجربة مجانية لمدة 7 أيام، وإن لم تُلغِ قبل انتهائها يُحتسب سعر الاشتراك. يتجدد الاشتراك تلقائيًا حتى تلغيه من Google Play، ثم المدفوعات والاشتراكات، وتبقى الميزات متاحة حتى نهاية الفترة المدفوعة. تخضع المبالغ المستردة لسياسة Google Play.</p>
<h2>التواصل</h2><p>{mail(True)}</p></div>''')

page("ar","contact.html","تواصل – سناب فاست",f'''<div class="prose"><h1>تواصل</h1><p>أقرأ كل رسالة بنفسي، لذلك قد يستغرق الرد يومًا أو يومين.</p><p>البريد الإلكتروني: {mail(True)}</p><p>بلاغات الأخطاء وتصحيحات الترجمة العربية والملاحظات الصادقة كلها مرحّب بها.</p></div>''')

def generic(code, t):
    m = mail() if EMAIL else t["soon"]
    fm = f'''<form data-endpoint="{FORM_ENDPOINT}" {"action=\""+FORM_ENDPOINT+"\" method=\"post\"" if FORM_ENDPOINT else ""}><input type="email" name="email" required placeholder="{t['ph']}" aria-label="{t['ph']}"><button class="btn" type="submit">{t['cta']}</button><p class="msg" hidden>{t['msg']}</p></form><p style="font-size:14px;color:var(--muted)">{t['formnote']}</p>'''
    cards = "".join(f'<div class="card"><h3>{a}</h3><p>{b}</p></div>' for a,b in t["cards"])
    page(code,"index.html",t["title"],f'''<section class="hero"><div><h1>{t['h1']}</h1><p class="lead">{t['lead']}</p><p>{t['p2']}</p>{fm}</div><img class="phone" src="../img/v0.6-today-ring.webp" alt="{t['caps'][1]}" width="540" height="1080"></section>
<h2>{t['feat']}</h2><div class="grid">{cards}</div><h2>{t['screens']}</h2>{shots(False, t['caps'])}<h2>{t['plans']}</h2><p>{t['planstext']}</p><p class="note">{t['med']}</p>''')
    page(code,"about.html",t["nav"][1]+" – SnapFast",'<div class="prose"><h1>'+t["nav"][1]+'</h1>'+"".join(f"<p>{p}</p>" for p in t["about"])+f'<p><a href="contact.html">{t["nav"][4]}</a></p></div>')
    page(code,"contact.html",t["nav"][4]+" – SnapFast",f'<div class="prose"><h1>{t["nav"][4]}</h1><p>{t["contact"][0]}</p><p>{t["contact"][1]} {m}</p><p>{t["contact"][2]}</p></div>')
    for fn,key,i in (("privacy.html","priv",2),("terms.html","terms",3)):
        page(code,fn,t["nav"][i]+" – SnapFast",f'<div class="prose"><h1>{t["nav"][i]}</h1><p class="note">{t["summary"]} <a href="../{fn}" lang="en">English</a></p><ul>'+"".join(f"<li>{x}</li>" for x in t[key])+f'</ul><p>{m}</p></div>')
for code,t in XL.items(): generic(code,t)
print("built", len(LANGS), "languages")
