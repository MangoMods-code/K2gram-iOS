"""Makes fresh placeholder signing files. Upstream's expired, and the build refuses expired ones.

They only let the build finish: Mango Signer replaces the signature with a real one.

    python3 profiles.py <destination>
"""
import datetime
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile

BUNDLE_ID = 'app.k2gram.ios'
TEAM_ID = 'K2GRAM0000'
FAKE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'fake-codesigning')
P12 = os.path.join(FAKE, 'certs', 'SelfSigned.p12')
OLD_BUNDLE_ID, OLD_TEAM_ID = 'ph.telegra.Telegraph', 'C67CF9S4VU'


def _openssl(arguments, data=None):
    return subprocess.run(['openssl'] + arguments, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def _from_p12(path, what):
    # OpenSSL 3 needs -legacy for this file, LibreSSL does not know the option.
    for extra in (['-legacy'], []):
        result = _openssl(['pkcs12', '-in', path, '-passin', 'pass:', what, '-nodes'] + extra)
        if result.returncode == 0 and b'-----BEGIN' in result.stdout:
            return result.stdout
    raise RuntimeError('Could not read ' + path)


def certificate(p12):
    return _openssl(['x509', '-outform', 'DER'], _from_p12(p12, '-nokeys')).stdout


def _renamed(value, bundle_id, team_id):
    if isinstance(value, str):
        return value.replace(OLD_BUNDLE_ID, bundle_id).replace(OLD_TEAM_ID, team_id)
    if isinstance(value, list):
        return [_renamed(item, bundle_id, team_id) for item in value]
    if isinstance(value, dict):
        return {key: _renamed(item, bundle_id, team_id) for key, item in value.items()}
    return value


def renew(source, destination, p12, bundle_id, team_id, days=365):
    with open(source, 'rb') as file:
        raw = file.read()
    start = raw.index(b'<?xml')
    data = plistlib.loads(raw[start:raw.index(b'</plist>', start) + len(b'</plist>')])
    data.pop('DER-Encoded-Profile', None)
    data = _renamed(data, bundle_id, team_id)
    data['Entitlements'].pop('com.apple.developer.in-app-payments', None)
    now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None, microsecond=0)
    data['CreationDate'] = now - datetime.timedelta(days=1)
    data['ExpirationDate'] = now + datetime.timedelta(days=days)
    data['TimeToLive'] = days
    data['DeveloperCertificates'] = [certificate(p12)]
    with tempfile.TemporaryDirectory() as folder:
        signer = os.path.join(folder, 'signer.pem')
        with open(signer, 'wb') as file:
            file.write(_from_p12(p12, '-nokeys') + _from_p12(p12, '-nocerts'))
        signed = _openssl(
            ['smime', '-sign', '-binary', '-nodetach', '-outform', 'der', '-md', 'sha256', '-signer', signer],
            plistlib.dumps(data))
    if signed.returncode != 0:
        raise RuntimeError(signed.stderr.decode('utf-8', 'replace'))
    with open(destination, 'wb') as file:
        file.write(signed.stdout)


def prepare(folder):
    for name in ('profiles', 'certs'):
        os.makedirs(os.path.join(folder, name), exist_ok=True)
    renew(
        os.path.join(FAKE, 'profiles', 'Telegram.mobileprovision'),
        os.path.join(folder, 'profiles', 'Telegram.mobileprovision'), P12, BUNDLE_ID, TEAM_ID)
    for name in os.listdir(os.path.join(FAKE, 'certs')):
        shutil.copyfile(os.path.join(FAKE, 'certs', name), os.path.join(folder, 'certs', name))
    with open(os.path.join(folder, 'configuration.json'), 'w') as file:
        json.dump({
            'sg_config': '',
            'bundle_id': BUNDLE_ID,
            'api_id': '1',
            'api_hash': '0' * 32,
            'team_id': TEAM_ID,
            'is_internal_build': 'false',
            'is_appstore_build': 'false',
            'appstore_id': '0',
            'app_specific_url_scheme': 'k2gram',
            'premium_iap_product_id': '',
            'enable_siri': False,
            'enable_icloud': False,
        }, file, indent=2)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    prepare(sys.argv[1])
