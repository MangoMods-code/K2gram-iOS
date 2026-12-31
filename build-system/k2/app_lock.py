"""Locks the built app, so a file from a public build is useless without the password.

    K2_APP_KEY=... python3 app_lock.py lock|unlock <source> <destination>
"""
import hashlib
import hmac
import os
import subprocess
import sys

MAGIC = b'K2LOCK01'
ROUNDS = 600000
CHUNK = 1 << 20


class BadLock(Exception):
    pass


def _keys(password, salt):
    if not password:
        raise BadLock('The password is empty.')
    keys = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), salt, ROUNDS, 64)
    return keys[:32].hex(), keys[32:]


def _cipher(arguments, key, **streams):
    # The key goes through the environment: arguments are visible to other programs.
    subprocess.run(
        ['openssl', 'enc', '-aes-256-cbc', '-pbkdf2', '-iter', '1', '-md', 'sha256', '-pass', 'env:K2_CIPHER_KEY'] + arguments,
        env=dict(os.environ, K2_CIPHER_KEY=key), check=True, stderr=subprocess.DEVNULL, **streams)


def _sum(file, key, salt):
    check = hmac.new(key, salt, hashlib.sha256)
    for part in iter(lambda: file.read(CHUNK), b''):
        check.update(part)
    return check.digest()


def _remove(path):
    if os.path.exists(path):
        os.remove(path)


def lock(source, destination, password):
    salt = os.urandom(16)
    key, check_key = _keys(password, salt)
    body = destination + '.part'
    try:
        _cipher(['-e', '-salt', '-in', source, '-out', body], key)
        with open(body, 'rb') as file:
            total = _sum(file, check_key, salt)
            file.seek(0)
            with open(destination, 'wb') as out:
                out.write(MAGIC + salt + total)
                for part in iter(lambda: file.read(CHUNK), b''):
                    out.write(part)
    finally:
        _remove(body)


def unlock(source, destination, password):
    with open(source, 'rb') as file:
        if file.read(len(MAGIC)) != MAGIC:
            raise BadLock('This is not a locked K2gram app.')
        salt, total = file.read(16), file.read(32)
        start = file.tell()
        key, check_key = _keys(password, salt)
        if not hmac.compare_digest(_sum(file, check_key, salt), total):
            raise BadLock('Wrong password, or the file is damaged.')
        file.seek(start)
        body, part_path = source + '.body', destination + '.part'
        try:
            with open(body, 'wb') as out:
                for part in iter(lambda: file.read(CHUNK), b''):
                    out.write(part)
            _cipher(['-d', '-in', body, '-out', part_path], key)
            os.replace(part_path, destination)
        finally:
            _remove(body)
            _remove(part_path)


if __name__ == '__main__':
    if len(sys.argv) != 4 or sys.argv[1] not in ('lock', 'unlock'):
        sys.exit(__doc__)
    try:
        {'lock': lock, 'unlock': unlock}[sys.argv[1]](sys.argv[2], sys.argv[3], os.environ.get('K2_APP_KEY', ''))
    except BadLock as error:
        sys.exit(str(error))
