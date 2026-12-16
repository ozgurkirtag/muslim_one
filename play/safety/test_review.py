import unittest
from unittest.mock import patch
from play.safety import review


class Reviews(unittest.TestCase):
    @patch("builtins.print", lambda *args: None)
    @patch.object(review, 'states')
    def test_unknown_or_in_review_blocks_upload(self, states):
        for status in ['IN_REVIEW', 'QUEUED', 'UNSPECIFIED', 'NOT_SENT_FOR_REVIEW']:
            states.return_value = ['RELEASE_LIFECYCLE_STATE_' + status]
            self.assertFalse(review.inspect())
        states.return_value = []
        self.assertFalse(review.inspect())
        states.return_value = ['RELEASE_LIFECYCLE_STATE_PUBLISHED']
        self.assertTrue(review.inspect())

    @patch.dict('os.environ', PLAY_TOKEN='test')
    @patch.object(review, 'urlopen')
    def test_empty_beta(self, request):
        req = request.return_value.__enter__.return_value
        req.status = 200
        req.read.return_value = b''
        self.assertEqual(review.states('beta'), [])
        with self.assertRaises(ValueError):
            review.states('production')
