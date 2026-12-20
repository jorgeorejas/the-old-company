"""Every locale key must exist in every language, and every key the Lua code
uses must exist in English. Run: python3 test/locale_check.py"""
import re, glob, os, sys
MOD = 'mod/the-old-company'
def load(folder):
    keys = set()
    for f in glob.glob(f'{folder}/*.cfg'):
        sec = ''
        for line in open(f, encoding='utf-8'):
            line = line.rstrip('\n')
            if not line or line.startswith(('#', ';')): continue
            m = re.match(r'\[(.+)\]$', line)
            if m: sec = m.group(1); continue
            k = line.split('=', 1)[0]
            keys.add(f'{sec}.{k}' if sec else k)
    return keys
bad = 0
roots = ([f'{MOD}/locale'] + glob.glob(f'{MOD}/scenarios/*/locale')
         + glob.glob('tools/factorio/test-mod/*/scenarios/*/locale')
         + glob.glob('tools/factorio/test-mod/*/locale'))
for root in roots:
    langs = {os.path.basename(d): load(d) for d in glob.glob(f'{root}/*') if os.path.isdir(d)}
    en = langs.get('en', set())
    for lang, keys in langs.items():
        for k in sorted(en - keys): print(f'{root}/{lang}: missing {k}'); bad += 1
        for k in sorted(keys - en): print(f'{root}/{lang}: extra {k}'); bad += 1
en = load(f'{MOD}/locale/en')
used = set()
for f in glob.glob(f'{MOD}/**/*.lua', recursive=True):
    used |= set(re.findall(r'\{"(toc-[\w-]+\.[\w-]+)"', open(f, encoding='utf-8').read()))
    used |= {'toc-radio.' + k for k in re.findall(r'^  (\w+) = \{', open(f).read(), re.M)} if f.endswith('radio-messages.lua') else set()
# Company keys (key-list.lua): the texts are named by each key's id
for f in glob.glob(f'{MOD}/key-list.lua'):
    for kid, van in re.findall(r'id = "([\w-]+)", vanilla = \{([^}]*)\}', open(f).read()):
        used |= {f'toc-key.desc-{kid}', f'toc-key.trigger-{kid}'}
        if van.count('"') > 2: used.add(f'toc-key.name-{kid}')
# Company records (record-list.lua): each plate names its chain and its site, and the ruin it
# waits for (uncover.awake) is a site too
for f in glob.glob(f'{MOD}/record-list.lua'):
    text = open(f).read()
    used |= {f'toc-record-chain.{c}' for c in re.findall(r'chain = "([\w-]+)"', text)}
    used |= {f'toc-record-site.{a}' for a in re.findall(r'\bat = "([\w-]+)"', text)}
    used |= {f'toc-record-site.{a}' for a in re.findall(r'awake = "([\w-]+)"', text)}
used = {u for u in used if not u.endswith('-')}
for k in sorted(used):
    if k not in en and not k.startswith('toc-state.') and not k.startswith('toc-radio.'):
        print('code uses missing key', k); bad += 1
for k in sorted(u for u in used if u.startswith('toc-radio.')):
    if k not in en: print('radio message without text', k); bad += 1
# Every folder in the mod's scenarios is an entry players see under Mod scenarios: since 0.15.0
# there is one, The Old Company. A stray folder (a test scenario, or the map copy git leaves in
# act-1-debug when a checkout crosses 0.15.0) would show up as a second entry.
for d in sorted(glob.glob(f'{MOD}/scenarios/*')):
    if os.path.basename(d) != 'the-old-company':
        print('stray scenario folder in the mod (players would see it under Mod scenarios):', d); bad += 1
for lang in ('en', 'es-ES'):
    keys = load(f'{MOD}/scenarios/the-old-company/locale/{lang}')
    for k in ('scenario-name', 'description'):
        if k not in keys: print(f'scenario locale {lang}: missing {k}'); bad += 1
langs = sorted(os.path.basename(d) for d in glob.glob(f'{MOD}/locale/*'))
print('languages:', ', '.join(langs), '| keys:', len(en), '| problems:', bad)
sys.exit(1 if bad else 0)
