import datetime
import os
import plistlib
import subprocess
import tempfile
import unittest

import profiles


class Profiles(unittest.TestCase):
    def test_renewed_profile(self):
        with tempfile.TemporaryDirectory() as folder:
            profiles.prepare(folder)
            path = os.path.join(folder, 'profiles', 'Telegram.mobileprovision')
            raw = subprocess.run(
                ['openssl', 'smime', '-inform', 'der', '-verify', '-noverify', '-in', path],
                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True).stdout
            data = plistlib.loads(raw)
            now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
            self.assertGreater(data['ExpirationDate'], now + datetime.timedelta(days=300))
            self.assertEqual(data['TeamIdentifier'], ['K2GRAM0000'])
            rights = data['Entitlements']
            self.assertEqual(rights['application-identifier'], 'K2GRAM0000.app.k2gram.ios')
            self.assertEqual(rights['com.apple.security.application-groups'], ['group.app.k2gram.ios'])
            self.assertEqual(rights['aps-environment'], 'production')
            self.assertNotIn(b'ph.telegra', raw)
            self.assertEqual(data['DeveloperCertificates'], [profiles.certificate(profiles.P12)])
            self.assertTrue(os.path.exists(os.path.join(folder, 'certs', 'SelfSigned.p12')))

    def test_configuration_has_no_real_api_id(self):
        with tempfile.TemporaryDirectory() as folder:
            profiles.prepare(folder)
            import json
            with open(os.path.join(folder, 'configuration.json')) as file:
                data = json.load(file)
            self.assertEqual((data['api_id'], data['api_hash']), ('1', '0' * 32))
            self.assertEqual(data['bundle_id'], 'app.k2gram.ios')


if __name__ == '__main__':
    unittest.main()
