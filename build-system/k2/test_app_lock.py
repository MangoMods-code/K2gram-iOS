import os
import tempfile
import unittest

import app_lock


class AppLock(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.path = lambda name: os.path.join(self.folder.name, name)
        self.data = os.urandom(300000)
        with open(self.path('app'), 'wb') as file:
            file.write(self.data)
        app_lock.lock(self.path('app'), self.path('locked'), 'right')

    def test_round_trip(self):
        with open(self.path('locked'), 'rb') as file:
            self.assertNotIn(self.data[:64], file.read())
        app_lock.unlock(self.path('locked'), self.path('out'), 'right')
        with open(self.path('out'), 'rb') as file:
            self.assertEqual(file.read(), self.data)

    def test_wrong_password(self):
        with self.assertRaises(app_lock.BadLock):
            app_lock.unlock(self.path('locked'), self.path('out'), 'wrong')
        self.assertFalse(os.path.exists(self.path('out')))

    def test_changed_file(self):
        with open(self.path('locked'), 'r+b') as file:
            file.seek(1000)
            old = file.read(1)
            file.seek(1000)
            file.write(bytes([old[0] ^ 1]))
        with self.assertRaises(app_lock.BadLock):
            app_lock.unlock(self.path('locked'), self.path('out'), 'right')
        self.assertFalse(os.path.exists(self.path('out')))

    def test_empty_password(self):
        with self.assertRaises(app_lock.BadLock):
            app_lock.lock(self.path('app'), self.path('other'), '')


if __name__ == '__main__':
    unittest.main()
