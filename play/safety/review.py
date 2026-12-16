"""Read release lifecycle states. This cannot attest to listing/policy reviews."""
import json
import os
from urllib.request import Request, urlopen
from urllib.error import HTTPError

ROOT = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.kirtagapps.muslimone'
TRACKS = ('production', 'alpha', 'beta', 'internal')


def states(track):
    req = Request(f'{ROOT}/tracks/{track}/releases',
                  headers={'Authorization': 'Bearer ' + os.environ['PLAY_TOKEN']})
    with urlopen(req, timeout=30) as response:
        raw = response.read().strip()
        if not raw and track == 'beta':
            print('Empty beta response', response.status)
            return []
        return [r.get('releaseLifecycleState', 'UNKNOWN')
                for r in json.loads(raw).get('releases', [])]


def inspect():
    ok = True
    for track in TRACKS:
        try:
            results = states(track)
        except HTTPError as exc:
            print(track, 'Unavailable', exc.code)
            ok = False
            continue
        print(track, results)
        if (track == 'production' and not results) or len(results) >= 20:
            ok = False
        if any(value != 'RELEASE_LIFECYCLE_STATE_PUBLISHED' for value in results):
            ok = False
    return ok


if __name__ == '__main__':
    if not inspect():
        print('Not clear for submission')
        if os.environ.get('REQUESTED_MODE') == 'submit':
            raise SystemExit(1)
