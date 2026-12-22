"""Run against the downloaded ZIP under each target OS, using temporary profiles."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
from zipfile import ZipFile

windows = os.name == 'nt'
target = 'windows' if windows else 'linux'
archive = Path(f'DCCAG-Gates-0.45.0-{target}-x86_64.zip')
sums = dict(line.split()[::-1] for line in Path('SHA256SUMS.txt').read_text().splitlines())
digest = hashlib.sha256()
with archive.open('rb') as f:
    for block in iter(lambda: f.read(1024 * 1024), b''):
        digest.update(block)
assert digest.hexdigest() == sums[archive.name]
print('Checked', archive, digest.hexdigest(), flush=True)

with tempfile.TemporaryDirectory() as temp:
    root = Path(temp) / 'Врата Бездны'
    with ZipFile(archive) as packed:
        packed.extractall(root)
    folder = root / f'DCCAG-0.45.0-{target}'
    assert (folder / 'game' / 'dccag-core.exe').exists() == windows
    assert (folder / 'game' / 'dccag-core').exists() != windows
    # The release deliberately excludes developer tests. Only add the test driver.
    shutil.copyfile('game/vigil_test.gd', folder / 'game/vigil_test.gd')
    log = Path(temp) / 'vigil.log'
    cmd = ['cmd.exe', '/d', '/c', 'run.bat'] if windows else ['bash', 'run.sh']
    cmd += ['--headless', '--script', 'res://vigil_test.gd', '--log-file', log.as_posix()]
    subprocess.run(cmd, check=True, cwd=folder, timeout=360)
    # The Windows launcher starts the game in a separate process.
    for _ in range(360 if windows else 1):
        output = log.read_text(encoding='utf-8', errors='replace') if log.exists() else ''
        if 'Vigil PASS' in output or 'ERROR:' in output:
            break
        time.sleep(1)
    print(output[-1500:], flush=True)
    assert 'Signs PASS' in output and 'Vigil PASS' in output and 'ERROR:' not in output
    if windows:
        time.sleep(4)
    campaign = Path('campaign_test.py').read_text(encoding='utf-8')
    if windows:
        campaign = campaign.replace("'game/dccag-core'", "'game/dccag-core.exe'")
    subprocess.run([sys.executable, '-X', 'utf8', '-c', campaign], check=True, cwd=folder, timeout=240)
    # Play a real seeded encounter using the core bundled in this ZIP.
    core = folder / 'game' / ('dccag-core.exe' if windows else 'dccag-core')
    with subprocess.Popen([str(core)], cwd=folder, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True, encoding='utf-8') as proc:
        def send(key):
            print(key, file=proc.stdin, flush=True)
            return json.loads(proc.stdout.readline())
        guide = send('codex')
        assert len(guide['regions']) == 11 and len(guide['races']) == 7
        send('new42')
        send('go')
        sites = []
        preview = False
        for i in range(240):
            s = send('tick')
            if s['site']:
                sites.append(s['site']['kind'])
            if s['vigil']['stage'] == 'bell':
                s = send('bell 2')
            if any(e['Kind'] == 'blast' and e['Amount'] < 0 for e in s.get('events', [])):
                assert preview and sites == ['cache', 'altar', 'trap']
                print('Encounter and combo PASS', sites, flush=True)
                break
            preview = any(a['combo'] == 'blast' for a in s['enemies'] or [])
        else:
            raise AssertionError('No combo in the executioner fight')
        proc.stdin.close()
        assert proc.wait(timeout=10) == 0
