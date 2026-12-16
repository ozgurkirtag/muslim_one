"""Validate or atomically submit matching Play listings and an internal candidate."""
import hashlib
import os
import re
import struct
from play import release as app
from urllib.error import HTTPError
from play.safety.review import states, TRACKS


def inspect(console_checked=False):
    # A 403 on lifecycle reads can be covered only by a separate, explicit
    # Console check of the three exact rollouts and empty publishing queue.
    # A returned non-published state always blocks, even after a UI check.
    for track in TRACKS:
        try:
            values = states(track, delays=(0, 2))
        except HTTPError as exc:
            if exc.code != 403 or not console_checked:
                raise
            print(track, 'lifecycle read denied, using confirmed Console status')
            continue
        print(track, values)
        expected = [] if track == 'beta' else ['RELEASE_LIFECYCLE_STATE_PUBLISHED']
        if values != expected:
            return False
    return True


def materials(lang, code):
    root = app.ROOT / lang
    fields = {}
    for key, file, limit in [('title', 'title', 30), ('shortDescription', 'short_description', 80),
                             ('fullDescription', 'full_description', 4000)]:
        value = (root / (file + '.txt')).read_text().strip()
        if not 0 < len(value) <= limit:
            raise ValueError(file)
        fields[key] = value
    notes = (root / f'changelogs/{code}.txt').read_text().strip()
    if not 0 < len(notes) <= 500:
        raise ValueError('Release notes')
    images = []
    for filename in ('ramadan.png', 'calendar.png'):
        data = (root / 'images' / filename).read_bytes()
        if (not data.startswith(b'\x89PNG\r\n\x1a\n') or
                struct.unpack('>IIBB', data[16:26]) != (1080, 1920, 8, 2)):
            raise ValueError('Expected RGB phone preview')
        images.append((hashlib.sha256(data).hexdigest(), data))
    return fields, notes, images


def store(edit, code):
    listings = {x['language']: x for x in app.api('GET', edit + '/listings').get('listings', [])}
    print('Play languages', sorted(listings))
    notes = []
    for lang in ('tr-TR', 'en-US'):
        fields, changes, images = materials(lang, code)
        path = edit + '/listings/' + lang
        notes.append({'language': lang, 'text': changes})
        print(lang, 'previous title', listings.get(lang, {}).get('title'), 'requested', fields['title'])
        if lang in listings:
            app.api('PATCH', path, fields)
        else:
            app.api('PUT', path, dict(fields, language=lang))
        result = app.api('GET', path)
        if any(result.get(k, '').strip() != v for k, v in fields.items()):
            raise ValueError('Listing readback mismatch ' + lang)
        path += '/phoneScreenshots'
        def current():
            return [i['sha256'].lower() for i in app.api('GET', path).get('images', [])]
        before = current()
        missing = [(sha, b) for sha, b in images if sha not in before]
        print(lang, len(before), 'existing, adding', len(missing))
        if len(before) + len(missing) > 8:
            raise ValueError('No space: existing screenshots preserved')
        for sha, data in missing:
            result = app.api('POST', '/upload' + path + '?uploadType=media', data)
            if result['image']['sha256'].lower() != sha:
                raise ValueError('Preview digest mismatch')
        after = current()
        if after != before + [h for h, _ in missing]:
            raise ValueError('Preview readback mismatch')
        print(lang, 'text and previews verified', len(after))
    return notes


def active(edit):
    tracks = app.api('GET', edit + '/tracks').get('tracks', [])
    result = {}
    for t in tracks:
        for r in t.get('releases', []):
            if r.get('status') != 'completed' or t['track'] in result:
                raise ValueError('Existing draft, rollout or multiple releases')
            result[t['track']] = list(map(int, r['versionCodes']))
    print('Track inventory', result)
    return result


def run(mode, digest, approval):
    name, code = app.floor()
    if mode not in ('validate-candidate', 'submit-candidate') or not re.fullmatch('[0-9a-f]{64}', digest):
        raise ValueError('Expected build digest and candidate operation')
    submit = mode == 'submit-candidate'
    expected_approval = f'alpha production store {code} {os.environ.get("GITHUB_SHA", "")}'
    confirmed = approval == expected_approval + ' console-clear-8-4-10'
    if submit and not (approval == expected_approval or confirmed):
        raise ValueError('Approval must identify tracks, listing, code and revision')
    if submit and not inspect(confirmed):
        raise ValueError('Check release lifecycle before continuing')
    with app.transaction(write=submit) as edit:
        expected = {'production': [8], 'alpha': [4], 'internal': [code]}
        if code != 10 or active(edit) != expected:
            raise ValueError('Unexpected track state. Review which builds are being replaced.')
        bundle, = [b for b in app.api('GET', edit + '/bundles')['bundles']
                   if int(b['versionCode']) == code]
        if bundle['sha256'].lower() != digest:
            raise ValueError('Play bundle differs from verified build')
        print('Play bundle verified', code, digest)
        notes = store(edit, code)
        release = dict(name=name, versionCodes=[str(code)], status='completed', releaseNotes=notes)
        for channel in ('alpha', 'production'):
            app.api('PUT', edit + '/tracks/' + channel, dict(track=channel, releases=[release]))
        if active(edit) != {k: [code] for k in expected}:
            raise ValueError('A legacy package would remain active')
        if not submit:
            app.api('POST', edit + ':validate')
    print('Committed together' if submit else 'Play validation passed. Temporary edit discarded.')


if __name__ == '__main__':
    run(os.environ['PLAY_MODE'], os.environ['DIGEST'], os.environ.get('APPROVAL', ''))
