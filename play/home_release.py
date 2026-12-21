"""Promote only the signed internal build and replace phone galleries atomically."""
import hashlib
import os
import re
import struct
from play import release as app
from play.candidate import active, inspect

OLD_HOME = {
    'tr-TR': '0c784caea1b4de68c2de40b9ac27f3688fcc5711b3675bbdfcf9cf66408290b1',
    'en-US': '9c3d5c0664de9225fbd81a0091eec946280fa8b543d4a2512bfe9cfb13588439',
}
ORDER = ['home', 'counter', 'prayer', 'tools', 'names', 'programs', 'ramadan', 'calendar']


def gallery(edit, lang):
    path = edit + '/listings/' + lang + '/phoneScreenshots'
    files = {key: (app.ROOT / lang / 'images' / (key + '.png')).read_bytes() for key in ORDER}
    for data in files.values():
        if data[:8] != b'\x89PNG\r\n\x1a\n' or struct.unpack('>IIBB', data[16:26]) != (1080, 1920, 8, 2):
            raise ValueError('Invalid RGB preview')
    desired = [hashlib.sha256(data).hexdigest() for data in files.values()]
    previous = [desired[1], desired[2], OLD_HOME[lang], *desired[4:]]

    def hashes():
        return [img['sha256'].lower() for img in app.api('GET', path).get('images', [])]

    old = hashes()
    if old != desired:
        if old != previous:
            raise ValueError(f'{lang} existing screenshot set changed; check before replacing')
        app.api('DELETE', path)
        for data in files.values():
            app.api('POST', '/upload' + path + '?uploadType=media', data)
    if hashes() != desired:
        raise ValueError('Phone image digest or order mismatch')
    print('Verified phone screenshots', lang, len(desired))


def run(mode, code, digest, approval):
    if mode not in ('validate-home', 'production-home') or code != '13' or app.floor() != ('1.5.0', 13):
        raise ValueError('Unexpected operation or version')
    write = mode == 'production-home'
    if write and approval != 'production-home 13 ' + os.environ['GITHUB_SHA']:
        raise ValueError('Approval required for this revision')
    if not re.fullmatch('[0-9a-f]{64}', digest) or not inspect():
        raise ValueError('Check review and digest')
    with app.transaction(write=write) as edit:
        before = active(edit)
        if before.get('internal') != [13] or before.get('production') != [12]:
            raise ValueError('Unexpected Play state')
        bundle, = [b for b in app.api('GET', edit + '/bundles')['bundles'] if int(b['versionCode']) == 13]
        if bundle['sha256'].lower() != digest:
            raise ValueError('Internal bundle differs from the tested artifact')
        notes = []
        for lang in OLD_HOME:
            gallery(edit, lang)
            note = (app.ROOT / lang / 'changelogs/13.txt').read_text().strip()
            if not 0 < len(note) <= 500:
                raise ValueError('Release notes')
            notes.append({'language': lang, 'text': note})
        release = dict(name='1.5.0', versionCodes=['13'], status='completed', releaseNotes=notes)
        app.api('PUT', edit + '/tracks/production', dict(track='production', releases=[release]))
        if active(edit) != dict(before, production=[13]):
            raise ValueError('Track mismatch')
        if not write:
            app.api('POST', edit + ':validate')
    print('Committed production and galleries' if write else 'Validated temporary edit only')


if __name__ == '__main__':
    run(*(os.environ[k] for k in ['PLAY_MODE', 'BUILD_CODE', 'DIGEST', 'APPROVAL']))
