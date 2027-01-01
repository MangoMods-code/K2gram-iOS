import os
import plistlib
import tempfile
import unittest
import zipfile

import api_id

ID, HASH = '123456', '0123456789abcdef0123456789abcdef'


class ApiId(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.app = os.path.join(folder.name, 'app.ipa')
        self.out = os.path.join(folder.name, 'out.ipa')
        self.env = os.path.join(folder.name, 'api.env')
        with open(self.env, 'w') as file:
            file.write('# mine\nAPI_ID=%s\nAPI_HASH = "%s"\n' % (ID, HASH))
        with zipfile.ZipFile(self.app, 'w', zipfile.ZIP_DEFLATED) as app:
            program = zipfile.ZipInfo('Payload/K2gram.app/K2gram')
            program.external_attr = 0o100755 << 16
            app.writestr(program, b'program' * 100)
            app.writestr('Payload/K2gram.app/Info.plist', plistlib.dumps({'CFBundleName': 'K2gram'}, fmt=plistlib.FMT_BINARY))
            app.writestr('Payload/K2gram.app/Some.bundle/Info.plist', plistlib.dumps({'CFBundleName': 'Some'}))

    def test_reads_the_file(self):
        self.assertEqual(api_id.read(self.env), (ID, HASH))

    def test_refuses_wrong_values(self):
        for text in ('API_ID=\nAPI_HASH=%s' % HASH, 'API_ID=12\nAPI_HASH=short', 'nothing'):
            with open(self.env, 'w') as file:
                file.write(text)
            with self.assertRaises(api_id.BadApiId) as error:
                api_id.read(self.env)
            self.assertNotIn(HASH, str(error.exception))

    def test_puts_them_in_the_app_only(self):
        api_id.add(self.app, self.out, ID, HASH)
        with zipfile.ZipFile(self.app) as before, zipfile.ZipFile(self.out) as after:
            self.assertEqual(before.namelist(), after.namelist())
            info = plistlib.loads(after.read('Payload/K2gram.app/Info.plist'))
            self.assertEqual(info, {'CFBundleName': 'K2gram', 'K2ApiId': ID, 'K2ApiHash': HASH})
            for name in ('Payload/K2gram.app/K2gram', 'Payload/K2gram.app/Some.bundle/Info.plist'):
                self.assertEqual(before.read(name), after.read(name))
            self.assertEqual(after.getinfo('Payload/K2gram.app/K2gram').external_attr >> 16, 0o100755)

    def test_refuses_a_file_without_an_app(self):
        with zipfile.ZipFile(self.app, 'w') as app:
            app.writestr('Other/Info.plist', b'')
        with self.assertRaises(api_id.BadApiId):
            api_id.add(self.app, self.out, ID, HASH)
        self.assertFalse(os.path.exists(self.out))


if __name__ == '__main__':
    unittest.main()
