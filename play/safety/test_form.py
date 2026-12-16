import csv
import io
import json
import unittest
from unittest.mock import patch
from play.safety import form


class SafetyTests(unittest.TestCase):
    def test_form(self):
        form.validate()
        rows = list(csv.reader(io.StringIO(form.generate().decode())))
        self.assertEqual(len(rows), 783)
        self.assertTrue(all(len(r) == 5 for r in rows))
        self.assertEqual({r[1] for r in rows if r[0].startswith('PSL_DATA_TYPES_') and r[2]},
                         {'PSL_' + k for k in form.USAGE})
        self.assertNotIn('PRECISE_LOCATION', form.USAGE)

    @patch.object(form, 'urlopen')
    def test_wrong_hash_cannot_write(self, send):
        with self.assertRaises(ValueError):
            form.submit('dataSafety old')
        send.assert_not_called()

    @patch.dict('os.environ', PLAY_TOKEN='test')
    @patch.object(form, 'urlopen')
    def test_body(self, send):
        send.return_value.__enter__.return_value.status = "mock (offline)"
        form.submit('dataSafety ' + form.validate())
        request = send.call_args.args[0]
        self.assertEqual(request.get_method(), 'POST')
        self.assertEqual(request.full_url, form.ENDPOINT)
        self.assertEqual(json.loads(request.data), {'safetyLabels': form.generate().decode()})
