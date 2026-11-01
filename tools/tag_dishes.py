#!/usr/bin/env python3
"""Adds diet/allergen tags to app/src/main/assets/dishes.json and builds regional_dishes.json
from docs/data/regional_dishes_research.csv (only rows with a cited nutrition source).
Tags are rule-based from the English name plus a hand-checked list; they are ESTIMATES and
the app says so. Re-run after editing either input:  python3 tools/tag_dishes.py"""
import csv, json, re, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, 'app/src/main/assets')
KW = {
 'meat': r'chicken|lamb|mutton|beef|pork|meat|kebab|kabab|kofta|köfte|kofte|sausage|bacon|ham\b|jam[oó]n|turkey sandwich|duck|goat|steak|burger|shawarma|gyro|d[öo]ner|wings|ribs|chorizo|pepperoni|hot dog|wurst|leberk|schnitzel|goulash|gulasch|rouladen|sauerbraten|meatloaf|chili con carne|pie\b|pasty|tikka|tandoori|korma|keema|vindaloo|biryani|rendang|satay|bakso|ayam|oxtail|buntut|tacos al pastor|carne|picanha|churrasco|pozole|menudo|tamal|mole|stroganoff|feijoada|cassoulet|confit|coq au vin|bourguignon|katsu|tonkatsu|gyudon|oyakodon|karaage|yakitori|teriyaki|cobb|blt|lorraine|croque|kabsa|machboos|mandi|harees|thareed|iskender|adana|lahmacun|mant[ıi]|karn[ıi]yar[ıi]k|maultaschen|kohlroulade|flammkuchen|toad in the hole|bangers|full english|prato feito|escondidinho|coxinha|esfiha|chettinad|galette compl|fabada|cocido|caldo verde|empanada|croquetas|alb[oó]ndigas|bocadillo|haleem|nihari|kosha|rogan|wazwan|bento|ramen|okonomiyaki|gyoza|japanese curry|nasi padang|bubur|soto|gulai|lontong|ploughman|samboosa \(meat\)|dumpling',
 'seafood': r'fish|cod|salmon|tuna|prawn|shrimp|clam|mussel|midye|moules|octopus|pulpo|calamar|squid|gambas|paella|ceviche|sushi|sashimi|nigiri|kedgeree|ni[cç]oise|hake|merluza|moqueca|catfish|lele|ikan|kerupuk|takoyaki|anchov|crab|lobster|seafood|ensaladilla|poke|miso|udon|onigiri|nasi goreng|bento',
 'egg': r'blini|egg|omelet|tortilla \(|spanish omelette|quiche|menemen|tamagoyaki|huevos|pancake|waffle|cake|brownie|doughnut|donut|flan|pudim|cr[eè]me br|custard|mousse|[ée]clair|macaron|madeleine|crêpe|crepe|yorkshire|trifle|scone|quindim|kedgeree|gado|oyakodon|okonomiyaki|tempura|katsu|schnitzel|spätzle|spaetzle|mayo|carbonara|dorayaki|martabak|nasi goreng|mie goreng|indomie|full english|meatloaf|croquetas|ensaladilla|kahvalt|galette compl',
 'dairy': r'blini|cheese|milk|cream|butter|yog|labneh|laban|lassi|raita|paneer|ghee|kheer|payasam|curd|buttermilk|mor\)|quark|muesli|cacık|cacik|ayran|s[üu]tla[cç]|k[üu]nefe|latte|caf[ée] au lait|con leche|karak|chai|tea with milk|kopi susu|brie|manchego|mac and|lasagne|gratin|mashed|porridge|pizza|quesadilla|enchilada|nachos|croque|tikka masala|butter chicken|korma|malai|gulab|ladoo|rava kesari|kesari|jalebi|cheesecake|trifle|scone|custard|flan|pudim|brigadeiro|crème|creme|mousse|éclair|eclair|stroganoff|strogonoff|hollandaise|spargel|alfredo|iskender|kahvalt|tapioca crepe|pão de queijo|elote|menemen|pancake|waffle|bagel|full english|clam chowder|basbousa|qatayef|luqaimat|matcha|smoothie|açaí|acai|ice cream|tres leches|horchata|flammkuchen|biryani|palak|kofta',
 'gluten': r'(?<!buck)blini|wonton|bread|naan|roti|chapati|paratha|parotta|puri|pita|pitta|khubz|bun|roll|sandwich|burger|hot dog|pizza|pasta|lasagne|mac and|noodle|ramen|udon|soba|mie|indomie|pie|pasty|pastry|pastel|croissant|pain au|baguette|tartine|toast|bagel|pancake|waffle|crêpe|crepe|cake|brownie|doughnut|donut|scone|crumpet|crumble|strudel|tart|éclair|eclair|madeleine|biscuit|cookie|pretzel|brezel|brötchen|rye|spätzle|spaetzle|knödel|maultaschen|schnitzel|katsu|tonkatsu|tempura|karaage|gyoza|okonomiyaki|takoyaki|dumpling|samosa|samboosa|pakora|bhaji|fritter|battered|fish and chips|fried chicken|wings|yorkshire|toad in the hole|sausage roll|bulgur|couscous|cuscuz|(?<!buck)wheat|harees|thareed|luqaimat|basbousa|qatayef|baklava|künefe|kunefe|simit|börek|borek|pide|lahmacun|mantı|manti|gözleme|gozleme|döner|doner|dürüm|gyro|shawarma|falafel sandwich|fattoush|tabbouleh|upma|rava|kesari|jalebi|gulab|martabak|churros|empanada|croquetas|esfiha|coxinha|torta|bocadillo|pan con|pan dulce|flammkuchen|quiche|croque|galette|cheesecake|trifle|sticky toffee|miso|teriyaki|soy|beer|eintopf|goulash|stroganoff|strogonoff|meatloaf|shepherd|cottage pie|cornbread|oatmeal|porridge|muesli|full english|ploughman|bento|curry rice|japanese curry|katsu curry|cap cay|bakso|dorayaki|mochi',
 'nuts': r'kung pao|nut|almond|pistach|cashew|walnut|hazelnut|baklava|satay|gado|praline|marzipan|turr[oó]n|k[üu]nefe|korma|butter chicken|malai|kheer|payasam|ladoo|pesto|brownie|muesli|basbousa|qatayef|chettinad|kesari|biryani|rendang|pecel|brigadeiro',
 'soy': r'kung pao|wonton|fried rice|soy|tofu|tempe|edamame|natto|miso|teriyaki|tahu|ramen|udon|soba|gyoza|sushi|onigiri|katsu|karaage|yakitori|gyudon|oyakodon|okonomiyaki|takoyaki|mie goreng|nasi goreng|indomie|cap cay|bakso|bento|japanese curry|curry rice',
 'sesame': r'sesame|tahini|hummus|mutabbal|baba gh|halva|simit|falafel|shawarma|pita|khubz|bagel|burger|gyro|sushi|onigiri|ramen',
}
VEG_EXTRA_NONVEG = {'harees','thareed','samboosa','kahvalti','miso','udon','onigiri','nasigoreng','miegoreng','capcay','gadogado','perkedel','kerupuk','lontong','bento','fullenglish','ploughman','okonomiyaki','galette','ensaladilla','caldo','pastel','torta','gordita','sope','flauta','chileres','tamal','empanada','croquetas','escondidinho','prato','virado','baiao','esfiha','coxinha','lasagne','prato','kedgeree','cobb','pizza','gulai','soto','bubur','onion','burrito','chilaquiles','indomie','soba','tofu'}
def tag(en, key, base):
    n = en.lower(); t = set(base)
    for k, rx in KW.items():
        if re.search(rx, n): t.add(k)
    if key in VEG_EXTRA_NONVEG or re.search(r'french onion|chilaquiles|gravy|stew|gumbo', n): t.add('meat')
    if t & {'pork','beef'}: t.add('meat')
    if not t & {'meat','seafood'}:
        t.add('veg')
        if not t & {'dairy','egg'} and not re.search(r'honey|ghee|gelatin', n): t.add('vegan')
    return t

d = json.load(open(os.path.join(A, 'dishes.json')))
for x in d:
    keep = [t for t in x.get('t', []) if t in ('pork','beef','alcohol','treat')]
    x['t'] = sorted(tag(x['n']['en'], x['k'], keep))
json.dump(d, open(os.path.join(A, 'dishes.json'), 'w'), ensure_ascii=False, separators=(',', ':'))

CC = {'India':'IN','US':'US','UK':'GB','Mexico':'MX','Pakistan':'PK','Turkey':'TR','France':'FR','Spain':'ES','Germany':'DE','Japan':'JP',
      'Saudi Arabia':'SA','Indonesia':'ID','China':'CN','Russia':'RU','Egypt':'EG','Malaysia':'MY','UAE':'AE','Kuwait':'KW','Bahrain':'BH','Brazil':'BR','Qatar':'QA'}
CUIS = {'US':'us','GB':'uk','MX':'mx','TR':'tr','FR':'fr','ES':'es','DE':'de','JP':'jp','SA':'gulf','AE':'gulf','KW':'gulf','BH':'gulf','QA':'gulf','ID':'id','BR':'br'}
SOUTH = {'Tamil Nadu','Kerala','Andhra/Telangana','Karnataka'}
out = []
rows = [r for r in csv.DictReader(open(os.path.join(ROOT, 'docs/data/regional_dishes_research.csv'))) if r['kcal_per_100g'].strip() and r['source'].strip()]
for r in rows:
    cc = CC[r['country']]
    m = re.search(r'(\d+(?:\.\d+)?)\s*g', r['typical_serving'])
    g = round(float(m.group(1))) if m else 100
    k100 = float(r['kcal_per_100g']); f = g / 100
    base = set()
    for col in ('pork','beef'):
        if r[col].strip().lower() == 'yes': base.add(col)
    if r['alcohol'].strip().lower() in ('yes','maybe'): base.add('alcohol')
    fl = r['diet_flags'].lower()
    if 'meat' in fl: base.add('meat')
    if 'seafood' in fl: base.add('seafood')
    if 'egg' in fl: base.add('egg')
    if 'jain-ok' in fl: base.add('jain')
    fs = r['fasting_suitability'].lower()
    if 'vrat' in fs: base.add('vrat')
    if 'iftar' in fs: base.add('iftar')
    if 'suhoor' in fs: base.add('suhoor')
    t = tag(r['english_name'], '', base)
    if 'veg' in fl and not t & {'meat','seafood'}: t.add('veg')
    if 'vegan' not in fl: t.discard('vegan')
    if cc == 'IN': cu = 'in_s' if r['region'] in SOUTH else 'in_n'
    else: cu = CUIS.get(cc, 'other')
    key = 'r_' + cc.lower() + '_' + re.sub(r'[^a-z0-9]+', '', r['english_name'].lower())[:24]
    out.append({'c': cu, 'k': key, 'n': {'en': r['english_name']}, 'g': g, 'kcal': round(k100 * f),
                'p': round(float(r['protein_g_100g'] or 0) * f, 1), 'cb': round(float(r['carb_g_100g'] or 0) * f, 1), 'f': round(float(r['fat_g_100g'] or 0) * f, 1),
                'src': r['source'], 'note': ('portion: ' + ('source portion' if m else 'per 100 g (no typical serving found)')) + ('; closest database match' if 'closest' in r['match'] else ''),
                't': sorted(t), 'cc': cc, 'rg': r['region']})
json.dump(out, open(os.path.join(A, 'regional_dishes.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
print(len(d), 'base dishes tagged;', len(out), 'regional dishes written')
