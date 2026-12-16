import json
import unittest
from pathlib import Path
from tool.configure import main

class IdentityTests(unittest.TestCase):
    def setUp(self):
        self.cfg=json.loads(Path('app.example.json').read_text())

    def test_existing_apps_never_reconfigured(self):
        for suffix in ['muslimone','tensecrush','maassayaci2']:
            self.cfg.update(package='com.kirtagapps.'+suffix)
            with self.assertRaisesRegex(ValueError, 'new package'):
                main(self.cfg)

    def test_wrong_repository(self):
        self.cfg.update(package='org.example.sandbox',repository='ozgurkirtag/muslim_one')
        with self.assertRaisesRegex(ValueError,'new app repository'):
            main(self.cfg)

    def test_no_production_test_ids(self):
        self.cfg.update(package='org.example.sandbox',repository='example/new',name='Sandbox',
                        cert_sha256='a'*64,admob='ca-app-pub-3940256099942544~3347511713')
        with self.assertRaisesRegex(ValueError,'AdMob app'):
            main(self.cfg)
