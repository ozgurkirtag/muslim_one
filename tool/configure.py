"""Configure a fresh copy of this tree. This command never requests a token or keystore."""
import json
import re
import subprocess
import sys
import html
from pathlib import Path

def require(condition, reason):
    if not condition:
        raise ValueError(reason)

def main(cfg):
    package=cfg['package']
    repo=cfg['repository']
    title=cfg['name']
    require(re.fullmatch(r'[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*){2,}',package)
            and not package.startswith('com.example.') and package not in (
            'com.kirtagapps.muslimone','com.kirtagapps.maassayaci2','com.kirtagapps.tensecrush'), 'new package required')
    require(re.fullmatch(r'[a-zA-Z0-9-]+/[a-zA-Z0-9_.-]+',repo) and repo.lower().split('/')[1] not in
            ('muslim_one','maas_sayaci','ten_sec_rush'), 'new app repository required')
    require(re.fullmatch(r'[\w .-]{2,30}',title),'name')
    fingerprint=cfg['cert_sha256'].lower().replace(':','')
    require(re.fullmatch('[a-f0-9]{64}',fingerprint),'certificate SHA-256')
    app=cfg['admob']
    require(re.fullmatch(r'ca-app-pub-[0-9]{16}~[0-9]{10}',app) and '3940256099942544' not in app,'AdMob app')
    prefix=app.split('~')[0]
    used={'4134649682','6664355549','1952328186','9126553690','6250727190','8979902395','3776015512','2039047961','6547815794','3454748591','8392370188'}
    for value in (app,cfg['banner'],cfg['interstitial']):
        require(value[-10:] not in used,'reused AdMob id')
        used.add(value[-10:])
    for key in ['banner','interstitial']:
        require(re.fullmatch(prefix+r'/[0-9]{10}',cfg[key]),key)
    require(re.fullmatch(r'[\w.+-]+@[\w.-]+\.[a-zA-Z]+',cfg['contact']), 'contact')
    require(not Path('.github/workflows').exists(),'use a clean copy')
    texts={}
    for locale in ['en-US','tr-TR']:
        values=cfg[locale]
        full=values['summary']+'\n\n'+'\n\n'.join(values['features'])
        for label,body,limit in [('title',values['title'],30),('short_description',values['summary'],80),
                                 ('full_description',full,4000),('changelogs/default',values['notes'],500)]:
            require(0<len(body.strip())<=limit,label)
            texts[Path('play',locale,label+'.txt')]=body+'\n'
    replacements={'com.example.starter':package,'RELEASE_APP_ID':app,'RELEASE_BANNER_ID':cfg['banner'],
                  'RELEASE_FULL_ID':cfg['interstitial'],'Kirtag Starter':title,
                  'KEY_FINGERPRINT':fingerprint,'APP_REPOSITORY':repo,
                  'PRIVACY_NOTICE':'Google AdMob · '+cfg['contact']+' · https://policies.google.com/technologies/partner-sites'}
    for name in ['android/app/build.gradle.kts','android/app/src/main/AndroidManifest.xml',
                 'android/app/src/main/kotlin/com/example/starter/MainActivity.kt','lib/main.dart',
                 'lib/widgets/ad_policy.dart','play/safety/form.py','play/release.py','play/safety/review.py',
                 'workflows/android-build.yml','workflows/play.yml','privacy-policy.html']:
        p=Path(name)
        s=p.read_text()
        for token,value in replacements.items():
            if token=='com.example.starter' and p.suffix=='.kts':
                s=s.replace(token,value,2)
            else:
                s=s.replace(token,html.escape(value) if p.suffix=='.html' else value)
        p.write_text(s)
    for p,body in texts.items():
        p.parent.mkdir(exist_ok=True,parents=True)
        p.write_text(body)
    activity=Path('android/app/src/main/kotlin/com/example/starter/MainActivity.kt')
    dest=Path('android/app/src/main/kotlin',*package.split('.'),activity.name)
    dest.parent.mkdir(exist_ok=True,parents=True)
    activity.rename(dest)
    Path('.github').mkdir(exist_ok=True)
    Path('workflows').rename('.github/workflows')
    subprocess.run([sys.executable,'-B','play/release.py'],check=True)

if __name__=='__main__':
    main(json.loads(Path(sys.argv[1]).read_text()))
