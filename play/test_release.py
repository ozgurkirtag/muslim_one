import hashlib
import unittest
from unittest.mock import patch
from play import release as app


class PlayTests(unittest.TestCase):
    def setUp(self):
        self.calls = []
        self.sha = hashlib.sha256(b'signed').hexdigest()
        self.code = app.floor()[1]
        self.current = self.code - 1
        self.tracks = []
        self.internal = [{'versionCodes': [str(self.code)], 'name': app.floor()[0],
                          'releaseNotes': [], 'status': 'completed'}]

        def api(method, path, body=None):
            self.calls.append((method, path, body))
            if path == app.EDITS:
                return {'id': 'test'}
            if path.endswith('/tracks'):
                return {'tracks': self.tracks}
            if path.endswith('/tracks/internal'):
                return {'releases': self.internal}
            if path.startswith('/upload'):
                return {'versionCode': self.code, 'sha256': self.sha}
            if path.endswith('/bundles'):
                return {'bundles': [{'versionCode': self.current}]}
            return {}

        mock = patch.object(app, 'api', api)
        mock.start()
        self.addCleanup(mock.stop)

    def test_listing_validation_discards(self):
        app.controlled('validate-tr', 0, '')
        self.assertEqual([c[0] for c in self.calls], ['POST', 'PATCH', 'POST', 'DELETE'])
        self.assertTrue(self.calls[1][1].endswith('/listings/tr-TR'))
        self.assertTrue(self.calls[2][1].endswith(':validate'))

    def test_approval_is_exact(self):
        for mode in ('production', 'listing-tr'):
            for approval in ('', 'yes', f'{mode} {self.code-1}'):
                with self.assertRaises(ValueError):
                    app.controlled(mode, self.code, approval)
        self.assertFalse(self.calls)

    def test_production_requires_tested_build(self):
        self.internal = []
        with self.assertRaises(ValueError):
            app.controlled('production', self.code, f'production {self.code}')
        self.assertEqual(self.calls[-1][0], 'DELETE')

    def test_promote_reuses_release(self):
        app.controlled('production', self.code, f'production {self.code}')
        self.assertEqual(self.calls[-3][2]['track'], 'production')
        self.assertEqual(self.calls[-3][2]['releases'], self.internal)
        self.assertTrue(self.calls[-1][1].endswith('ERROR_IF_IN_REVIEW'))

    def test_listing_only(self):
        app.controlled('listing-tr', self.code, f'listing-tr {self.code}')
        self.assertEqual(self.calls[-3][0], 'PATCH')
        self.assertFalse(any(c[0] == 'PUT' for c in self.calls))

    @patch('pathlib.Path.read_bytes', return_value=b'signed')
    def test_internal_only(self, _):
        app.publish_internal(*app.floor())
        put, = [c for c in self.calls if c[0] == 'PUT']
        self.assertTrue(put[1].endswith('/tracks/internal'))
        self.assertEqual(put[2]['releases'][0]['releaseNotes'][0]['language'], 'tr-TR')
        self.assertTrue(self.calls[-1][1].endswith(':commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW'))

    @patch('pathlib.Path.read_bytes', return_value=b'wrong')
    def test_reject_wrong_digest(self, _):
        with self.assertRaises(ValueError):
            app.publish_internal(*app.floor())
        self.assertEqual(self.calls[-1][0], 'DELETE')

    def test_new_bundle_collision(self):
        self.current = self.code
        with self.assertRaises(RuntimeError):
            app.publish_internal(*app.floor())
        self.assertFalse(any('/upload' in c[1] for c in self.calls))

    def test_new_track_collision(self):
        self.tracks = [{'track': 'beta', 'releases': self.internal}]
        with self.assertRaises(RuntimeError):
            app.publish_internal(*app.floor())
        self.assertEqual(self.calls[-1][0], 'DELETE')

    @patch.object(app, 'floor', return_value=('1.2.0', 7))
    def test_automatic_versions(self, _):
        candidate = [{'track': 'internal', 'releases': [{'name': '1.2.0'}]}]
        self.assertEqual(app.next_version(6, candidate), ('1.2.0', 7))
        self.assertEqual(app.next_version(7, candidate), ('1.2.1', 8))
        self.assertEqual(app.next_version(6, []), ('1.2.0', 7))
        self.assertEqual(app.next_version(7, []), ('1.2.1', 8))
        self.assertEqual(app.next_version(8, [{'releases': [{'name': '1.3.1'}]}]), ('1.3.2', 9))

    def test_active_review_never_retries_unprotected(self):
        original = app.api
        def block(method, path, body=None):
            result = original(method, path, body)
            if ':commit' in path:
                raise RuntimeError('review in progress')
            return result
        with patch.object(app, 'api', block), self.assertRaises(RuntimeError):
            app.controlled('listing-tr', self.code, f'listing-tr {self.code}')
        self.assertEqual(sum(':commit' in c[1] for c in self.calls), 1)
        self.assertEqual(self.calls[-1][0], 'DELETE')
