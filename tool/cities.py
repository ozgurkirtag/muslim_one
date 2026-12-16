"""Build a static offline index from GeoNames export/dump downloads."""
import gzip
import sys
import zipfile
from pathlib import Path

source = Path(sys.argv[1])
def names(file, index):
    lines = (source / file).read_text().splitlines()
    return {f[0]: f[index] for line in lines if line and not line.startswith('#')
            for f in [line.split('\t')]}

countries = names('countryInfo.txt', 4)
countries['TR'] = 'Türkiye'
regions = names('admin1CodesASCII.txt', 1)
def key(value):
    return value.replace('İ','i').lower().translate(str.maketrans('ıçğöşü','icgosu'))

with zipfile.ZipFile(source / 'cities500.zip') as z:
    rows = z.read('cities500.txt').decode().splitlines()
rows.sort(key=lambda line: -int(line.split('\t')[14] or 0))
zones=set()
with open('assets/cities/world.gz','wb') as out, gzip.GzipFile(fileobj=out, mode='wb',mtime=0) as data:
    for row in rows:
        f=row.split('\t')
        code=f[8]
        zone=f[17]
        assert zone and code
        zones.add(zone)
        label='İstanbul' if f[0]=='745044' else f[1]
        aliases=dict.fromkeys(key(s) for s in [label,f[2],*f[3].split(',')] if len(s)>=2 and '|' not in s)
        fields=[label,countries.get(code,code),code,f[4],f[5],regions.get(code+'.'+f[10],''),zone,'|'+'|'.join(aliases)+'|']
        data.write(('\t'.join(fields)+'\n').encode())
print(len(rows),len(zones))
