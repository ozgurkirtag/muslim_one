import hashlib
import os
import unittest
from unittest.mock import patch
from play import candidate as c


@patch.dict(os.environ, GITHUB_SHA='rev')
@patch.object(c, 'inspect', return_value=True)
class CandidateTests(unittest.TestCase):
    def setUp(self):
        self.inventory = {'internal': [10], 'production': [8], 'alpha': [4]}
        self.listings = {'tr-TR': {'language': 'tr-TR'}}
        self.images = {'tr-TR': ['old'], 'en-US': []}
        self.calls = []
        def api(method, path, body=None):
            self.calls.append((method, path))
            if path == c.app.EDITS:
                return {'id': 'temp'}
            if path.endswith('/tracks'):
                return {'tracks': [{'track': k, 'releases': [
                    {'status': 'completed', 'versionCodes': v}]} for k, v in self.inventory.items()]}
            if path.endswith('/bundles'):
                return {'bundles': [{'versionCode': 10, 'sha256': 'a' * 64}]}
            if path.endswith('/listings'):
                return {'listings': list(self.listings.values())}
            if '/listings/' in path:
                lang = path.split('/listings/')[1][:5]
                if 'phoneScreenshots' in path:
                    if method == 'POST':
                        digest = hashlib.sha256(body).hexdigest()
                        self.images[lang].append(digest)
                        return {'image': {'sha256': digest}}
                    return {'images': [{'sha256': v} for v in self.images[lang]]}
                if method != 'GET':
                    self.listings[lang] = body
                return self.listings[lang]
            if '/tracks/' in path:
                self.inventory[body['track']] = body['releases'][0]['versionCodes']
            return {}
        mock = patch.object(c.app, 'api', side_effect=api)
        mock.start()
        self.addCleanup(mock.stop)
        floor = patch.object(c.app, 'floor', return_value=('1.3.0', 10))
        floor.start()
        self.addCleanup(floor.stop)

    def test_validation_discards_edit(self, _):
        c.run('validate-candidate', 'a' * 64, '')
        self.assertEqual(self.calls[-1][0], 'DELETE')
        self.assertTrue(self.calls[-2][1].endswith(':validate'))
        self.assertEqual(self.images['tr-TR'][0], 'old')
        self.assertEqual(len(self.images['en-US']), 2)
        self.assertFalse(any(':commit' in p for _, p in self.calls))

    def test_bound_approval(self, _):
        with self.assertRaises(ValueError):
            c.run('submit-candidate', 'a' * 64, 'alpha production store 10 bad')
        self.assertFalse(self.calls)
        c.run('submit-candidate', 'a' * 64, 'alpha production store 10 rev')
        self.assertTrue(self.calls[-1][1].endswith(c.app.SAFE_COMMIT))
        self.assertEqual(self.inventory['alpha'], ['10'])
        self.assertEqual(self.inventory['production'], ['10'])

    def test_block_legacy_track(self, _):
        self.inventory['beta'] = [4]
        with self.assertRaises(ValueError):
            c.run('submit-candidate', 'a' * 64, 'alpha production store 10 rev')
        self.assertEqual(self.calls[-1][0], 'DELETE')

    def test_bad_digest(self, _):
        with self.assertRaises(ValueError):
            c.run('submit-candidate', 'b' * 64, 'alpha production store 10 rev')
        self.assertEqual(self.calls[-1][0], 'DELETE')


class ChannelChecks(unittest.TestCase):
    @patch.object(c, 'states')
    def test_live_review_blocks_even_with_console_confirmation(self, states):
        states.return_value = ['RELEASE_LIFECYCLE_STATE_IN_REVIEW']
        self.assertFalse(c.inspect(True))

    @patch.object(c, 'states')
    def test_manual_confirmation_is_specific_to_lifecycle_403(self, states):
        states.side_effect = c.HTTPError('test', 403, 'denied', {}, None)
        with self.assertRaises(c.HTTPError):
            c.inspect()
        self.assertTrue(c.inspect(True))
        states.side_effect = c.HTTPError('test', 500, 'error', {}, None)
        with self.assertRaises(c.HTTPError):
            c.inspect(True)
