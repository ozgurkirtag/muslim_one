import hashlib
from unittest import TestCase
from unittest.mock import patch
from play import home_release as h


class Screenshots(TestCase):
    def test_replace_only_known_images(self):
        for lang in h.OLD_HOME:
            root = h.app.ROOT / lang / 'images'
            wanted = [hashlib.sha256((root / (key + '.png')).read_bytes()).hexdigest()
                      for key in h.ORDER]
            current = [wanted[1], wanted[2], h.OLD_HOME[lang], *wanted[4:]]
            calls = []

            def api(method, path, data=None):
                calls.append(method)
                self.assertIn('/listings/' + lang + '/phoneScreenshots', path)
                if method == 'GET':
                    return {'images': [{'sha256': item} for item in current]}
                if method == 'DELETE':
                    current.clear()
                elif method == 'POST':
                    current.append(hashlib.sha256(data).hexdigest())
                else:
                    self.fail(method)
            with patch.object(h.app, 'api', api):
                h.gallery('/edit', lang)
                self.assertEqual(current, wanted)
                self.assertEqual(len(set(current)), 8)
                h.gallery('/edit', lang)
                self.assertEqual(calls.count('DELETE'), 1)
                current.pop()
                with self.assertRaises(ValueError):
                    h.gallery('/edit', lang)
                self.assertEqual(calls.count('DELETE'), 1)

    def test_wrong_version_and_missing_approval_never_write(self):
        for mode, code in [('production-home', '12'), ('production', '13'), ('production-home','13')]:
            with patch.dict(h.os.environ, GITHUB_SHA='abc'),patch.object(h.app,'api') as api:
                with self.assertRaises(ValueError):
                    h.run(mode, code, 'f'*64, '')
                api.assert_not_called()
