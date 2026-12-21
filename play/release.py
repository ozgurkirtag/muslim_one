"""Android Publisher operations for Muslim One. Never cancel an existing review."""
import hashlib
import json
import os
import re
import sys
from contextlib import contextmanager
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent
TR = ROOT / 'tr-TR'
HOST = 'https://androidpublisher.googleapis.com'
EDITS = '/androidpublisher/v3/applications/com.kirtagapps.muslimone/edits'
SAFE_COMMIT = ':commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW'
BUNDLE = Path('build/app/outputs/bundle/release/app-release.aab')


def api(method, path, body=None):
    binary = isinstance(body, bytes)
    headers = {'Authorization': 'Bearer ' + os.environ['PLAY_TOKEN'],
               'Content-Type': 'application/octet-stream' if binary else 'application/json'}
    if binary and body.startswith(b'\x89PNG\r\n\x1a\n'):
        headers['Content-Type'] = 'image/png'
    if body is not None and not binary:
        body = json.dumps(body).encode()
    request = Request(HOST + path, data=body, headers=headers, method=method)
    try:
        with urlopen(request, timeout=300) as response:
            return json.loads(response.read() or b'{}')
    except HTTPError as exc:
        message = json.loads(exc.read() or b'{}').get('error', {}).get('message', '')
        raise RuntimeError(f'Play {exc.code}: {message[:400]}') from None


@contextmanager
def transaction(write=False):
    edit = EDITS + '/' + api('POST', EDITS, {})['id']
    committed = False
    try:
        yield edit
        if write:
            api('POST', edit + ':validate')
            api('POST', edit + SAFE_COMMIT)
            committed = True
    finally:
        if not committed:
            try:
                api('DELETE', edit)
            except Exception as exc:
                print('Temporary edit cleanup failed:', type(exc).__name__, file=sys.stderr)


def floor():
    source = (ROOT.parent / 'pubspec.yaml').read_text()
    match = re.search(r'^version: (\d+\.\d+\.\d+)\+(\d+)$', source, re.M)
    return match[1], int(match[2])


def read(path, limit):
    value = (TR / path).read_text().strip()
    if not 0 < len(value) <= limit:
        raise ValueError(path)
    return value


def listing():
    return {key: read(path + '.txt', limit) for key, path, limit in [
        ('title', 'title', 30), ('shortDescription', 'short_description', 80),
        ('fullDescription', 'full_description', 4000)]}


def notes(code):
    filename = f'changelogs/{code}.txt'
    return read(filename if (TR / filename).exists() else 'changelogs/default.txt', 500)


def inventory(edit):
    tracks = api('GET', edit + '/tracks').get('tracks', [])
    codes = {int(c) for track in tracks for r in track.get('releases', [])
             for c in r.get('versionCodes', [])}
    for kind in ('bundles', 'apks'):
        codes.update(int(b['versionCode']) for b in api('GET', edit + '/' + kind).get(kind, []))
    return max(codes, default=0), tracks


def next_version(highest, tracks):
    name, minimum = floor()
    code = max(minimum, highest + 1)
    major, minor, patch = map(int, name.split('.'))
    version = (major, minor, patch + code - minimum)
    for track in tracks:
        for release in track.get('releases', []):
            label = release.get('name', '')
            # An explicitly versioned rebuild of an internal candidate can
            # keep the display version. The code must still be fresh.
            if label == name and code == minimum and track.get('track') == 'internal':
                continue
            if re.fullmatch(r'\d+\.\d+\.\d+', label):
                x, y, z = map(int, label.split('.'))
                version = max(version, (x, y, z + 1))
    if code > 2100000000:
        raise ValueError('Android version code limit')
    return '.'.join(map(str, version)), code


def plan():
    with transaction() as edit:
        highest, tracks = inventory(edit)
    name, code = next_version(highest, tracks)
    print(f'Highest Play code {highest}, build {name}+{code}')
    with open(os.environ['GITHUB_OUTPUT'], 'a') as output:
        print(f'name={name}\ncode={code}', file=output)


def publish_internal(name, code):
    with transaction(write=True) as edit:
        highest, tracks = inventory(edit)
        if (name, code) != next_version(highest, tracks):
            raise RuntimeError('Play inventory changed. Rebuild before publishing.')
        for track in tracks:
            if track['track'] == 'internal' and any(
                    r['status'] != 'completed' for r in track.get('releases', [])):
                raise RuntimeError('Existing internal draft or rollout')
        data = BUNDLE.read_bytes()
        result = api('POST', '/upload' + edit + '/bundles?uploadType=media', data)
        if int(result['versionCode']) != code or result['sha256'].lower() != hashlib.sha256(data).hexdigest():
            raise ValueError('Play bundle mismatch')
        priority = int(os.getenv('UPDATE_PRIORITY','4'))
        if priority not in (2,4,5): raise ValueError('priority')
        release = {'inAppUpdatePriority': priority, 'name': name, 'versionCodes': [str(code)], 'status': 'completed',
                   'releaseNotes': [{'language': 'tr-TR', 'text': notes(code)}]}
        api('PUT', edit + '/tracks/internal', {'track': 'internal', 'releases': [release]})



def controlled(mode, code, approval):
    if mode not in ('validate-tr', 'listing-tr', 'production'):
        raise ValueError(mode)
    if mode != 'validate-tr':
        if approval != f'{mode} {code}' or code < floor()[1]:
            raise ValueError('Explicit approval and valid code required')
    with transaction(write=mode != 'validate-tr') as edit:
        if mode == 'validate-tr':
            api('PATCH', edit + '/listings/tr-TR', listing())
            api('POST', edit + ':validate')
            return
        internal = api('GET', edit + '/tracks/internal').get('releases', [])
        selected, = [r for r in internal if r.get('versionCodes') == [str(code)]
                     and r['status'] == 'completed']
        if mode == 'listing-tr':
            api('PATCH', edit + '/listings/tr-TR', listing())
            return
        production = api('GET', edit + '/tracks/production').get('releases', [])
        if any(r['status'] != 'completed' or any(int(c) >= code for c in r['versionCodes'])
               for r in production):
            raise RuntimeError('Production is not ready for promotion')
        release = {key: selected[key] for key in ('name', 'versionCodes', 'status', 'releaseNotes')}
        if 'inAppUpdatePriority' in selected:
            release['inAppUpdatePriority'] = selected['inAppUpdatePriority']
        api('PUT', edit + '/tracks/production', {'track': 'production', 'releases': [release]})


if __name__ == '__main__':
    mode = os.environ.get('PLAY_MODE', 'check')
    if mode == 'check':
        listing()
        notes(floor()[1])
    elif mode == 'plan':
        plan()
    elif mode == 'internal':
        publish_internal(os.environ['BUILD_NAME'], int(os.environ['BUILD_CODE']))
        print("Internal commit confirmed", os.environ["BUILD_CODE"])
    else:
        controlled(mode, int(os.environ.get('BUILD_CODE') or '0'), os.environ.get('APPROVAL', ''))
