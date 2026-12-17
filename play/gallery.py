"""Submit screenshots and localized text only. Preserve ongoing reviews."""
from play import candidate as c
from play import release as app
from pathlib import Path
from urllib.request import urlopen
from urllib.parse import urlparse
import hashlib
def run():
    if not c.inspect():raise ValueError('Release pending')
    with app.transaction(write=True) as edit:
        current=c.active(edit)
        print('Current channels',current)
        if list(map(int,current.get('production',[])))!=[10]:raise ValueError('Check production version first')
        for lang in ['tr-TR','en-US']:
            fields,_,old=c.materials(lang,10)
            root=app.ROOT/lang/'images'
            pictures=[(root/(name+'.png')).read_bytes() for name in ['counter','prayer','home','names','programs','ramadan','calendar']]
            desired=[hashlib.sha256(data).hexdigest() for data in pictures]
            path=edit+'/listings/'+lang
            def hashes():
                return [i['sha256'].lower() for i in app.api('GET',path+'/phoneScreenshots').get('images',[])]
            before=hashes()
            print('CHECK',lang,'previous phone image count',len(before))
            if before not in ([x[0] for x in old],desired):
                backup=Path('backup')/lang
                backup.mkdir(parents=True,exist_ok=True)
                for index,img in enumerate(app.api('GET',path+'/phoneScreenshots').get('images',[])):
                    url=img['url']
                    parsed=urlparse(url)
                    if parsed.scheme!='https' or not parsed.hostname.endswith('.googleusercontent.com'):
                        raise ValueError('Unexpected image host')
                    with urlopen(url+'=s0',timeout=60) as r:
                        png=r.read()
                    if not png.startswith((b'\x89PNG',b'\xff\xd8',b'RIFF')):raise ValueError('Image backup failed')
                    (backup/(str(index)+'.image')).write_bytes(png)
            app.api('PATCH',path,fields)
            actual=app.api('GET',path)
            if any(actual.get(k,'').strip()!=v for k,v in fields.items()):raise ValueError('Listing mismatch')
            if before!=desired:
                app.api('DELETE',path+'/phoneScreenshots')
                for data in pictures:app.api('POST','/upload'+path+'/phoneScreenshots?uploadType=media',data)
            if hashes()!=desired:raise ValueError('Image order mismatch')
            print('CHECK',lang,len(desired),'images, title and descriptions verified')
    print('CHECK listing submitted')
if __name__=='__main__':run()
