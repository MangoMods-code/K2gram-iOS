"""Puts your own Telegram API ID into an unlocked K2gram app, on your own PC.

    python3 api_id.py <api.env> <app.ipa> <new app.ipa>

The public builds are made without it, so it never reaches GitHub.
"""
import os
import plistlib
import re
import sys
import zipfile


class BadApiId(Exception):
    pass


def read(path):
    values = {}
    with open(path, encoding='utf-8-sig') as file:
        for line in file:
            name, equals, value = line.partition('=')
            if equals and not name.strip().startswith('#'):
                values[name.strip()] = value.strip().strip('"\'')
    api_id, api_hash = values.get('API_ID', ''), values.get('API_HASH', '')
    # The values stay out of the message: it may end up in a log.
    if not re.fullmatch(r'[1-9][0-9]{0,9}', api_id):
        raise BadApiId('API_ID in the file is not a number.')
    if not re.fullmatch(r'[0-9a-fA-F]{32}', api_hash):
        raise BadApiId('API_HASH in the file is not 32 letters and digits.')
    return api_id, api_hash


def add(source, destination, api_id, api_hash):
    part = destination + '.part'
    try:
        with zipfile.ZipFile(source) as app, zipfile.ZipFile(part, 'w', zipfile.ZIP_DEFLATED, compresslevel=1) as out:
            plists = [name for name in app.namelist() if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist', name)]
            if len(plists) != 1:
                raise BadApiId('This file is not an app.')
            for item in app.infolist():
                data = app.read(item)
                if item.filename == plists[0]:
                    info = plistlib.loads(data)
                    info.update(K2ApiId=api_id, K2ApiHash=api_hash)
                    data = plistlib.dumps(info, fmt=plistlib.FMT_BINARY)
                out.writestr(item, data)
        os.replace(part, destination)
    finally:
        if os.path.exists(part):
            os.remove(part)


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    try:
        add(sys.argv[2], sys.argv[3], *read(sys.argv[1]))
    except BadApiId as error:
        sys.exit(str(error))
