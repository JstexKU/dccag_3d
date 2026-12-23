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
archive = Path(f'DCCAG-Gates-0.51.1-{target}-x86_64.zip')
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
    folder = root / f'DCCAG-0.51.1-{target}'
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
    assert 'Squad PASS' in output and 'Hunt PASS' in output and 'Gates PASS' in output and 'Lords PASS' in output and 'Chronicle PASS' in output and 'HUD PASS' in output and 'City PASS' in output and 'Signs PASS' in output and 'Vigil PASS' in output and 'ERROR:' not in output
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
        assert len(guide['lords']) == 11 and len(guide['regions']) == 11 and len(guide['races']) == 7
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
        # Follow the same route as the quick start, without developer commands.
        send('new42')
        send('city')
        def visit(phase):
            state = send('walk' + str(phase))
            for _ in range(150):
                if state['visit']:
                    break
                state = send('tick')
            assert state['visit'] and state['phase'] == phase
            return state
        def buy(state, tab, choice=0):
            rev = state['city']['revision']
            result = send(f'deal {tab} 1 0 1086 {choice} {rev}')
            assert result['city']['revision'] == rev + 1, result['result']
            return result
        active = buy(visit(3), 1)
        buy(active, 1, 2)
        send('back')
        buy(visit(8), 6)
        state = send('enter')
        if state['town']:
            state = send('enter')
        assert not state['town']
        if state['manual']:
            send('m')
        for _ in range(500):
            state = send('tick')
            if state['vigil']['stage'] == 'bell':
                break
        assert state['city']['cargo'] == {'Ore': 2, 'Relics': 2, 'Wins': 1}
        state = send('bell 3')
        assert state['town'] and state['city']['ready']
        assert not buy(visit(3), 1)['city']['bounty']['Land']
        send('back')
        state = buy(visit(5), 2)
        assert state['party'][1]['wardrobe'][0]['enchant'] == 'frost'
        send('back')
        buy(visit(0), 5, 1)
        print('Contract, extraction, enchanted weapon, leftover trophy sale PASS', flush=True)
        # Carry one ward from an undiscovered room into the first lord fight.
        send('new42')
        start = send('go')
        x, y = start['x'], start['y']
        before = send('atlas')['rows']
        assert before[y-3][x] == '%' and before[y-5][x] == ' '
        send('m')
        send('up')
        assert send('up')['near']['kind'] == 'wall'
        send('use')
        send('up')
        assert send('up')['near']['kind'] == 'votive'
        assert send('offer')['wards'] == 1
        assert send('atlas')['rows'][y-5][x] == 'i'
        send('m')
        for _ in range(260):
            state = send('tick')
            if state['vigil']['stage'] == 'bell':
                break
        assert state['vigil']['stage'] == 'bell' and state['wards'] == 1
        send('bell 2')
        for _ in range(90):
            state = send('tick')
            if not state['wards']:
                break
        assert state['wards'] == 0
        events = state['events']
        assert any(e['Kind'] == 'shield' and e['Target'] == -4 for e in events)
        assert any(e['Source'] == 1 and e['Target'] == -1 and e['Amount'] < 0 for e in events)
        print('Secret room, survey, flank ward and direct strike PASS', flush=True)
        send('new42')
        send('go')
        assert send('hunt swear')['hunt']['mark'] == 2
        for goal in ['prison','reward']:
            for _ in range(310):
                state = send('tick')
                if state['hunt'].get('stage') == goal:
                    break
            assert state['hunt'].get('stage') == goal
            if goal == 'prison':
                assert send('hunt bind')['enemies'][0]['hunter'] == 2
        old = next(row for row in send('bag list')['rows'] if row['owner'] == 0 and row['slot'] == 'Шлем')
        state = send('hunt wear 0')
        assert state['party'][0]['wardrobe'][1]['crown'] == 2
        crown = next(row for row in send('bag list')['rows'] if row['legend'])
        assert crown['lock'] and crown['owner'] == 0 and '4 MP' in crown['legend']
        send('bag equip 0 '+str(old['id']))
        state = send('bag equip 1 '+str(crown['id']))
        assert state['party'][1]['wardrobe'][1]['bound']
        assert not state['party'][0]['wardrobe'][1].get('crown')
        assert not send('hunt melt')['vigil']['hearts']
        assert len([r for r in send('bag list')['rows'] if r['legend']]) == 1
        for _ in range(320):
            state = send('tick')
            if state['vigil']['stage'] == 'bell':
                break
        assert state['vigil']['stage'] == 'bell'
        print('Black Hunt, transfer, duplicate prevention and return to the bell PASS', flush=True)
        for adaptive in (0, 1):
            send('new42')
            assert send('pilot instinct '+str(adaptive))['instinct'] == bool(adaptive)
            send('go')
            for _ in range(260):
                state=send('tick')
                if state['vigil']['stage']=='bell':
                    break
            assert send('bell black')['combat']
            for _ in range(160):
                state=send('tick')
                if not state['combat']:
                    break
            assert state['vigil']['stage']=='spoils'
            assert state['vigil']['etched']==bool(adaptive)
            notes=send('pilot show')['notes'] or []
            assert any(row['Kind']=='Отвод' for row in notes)==bool(adaptive)
        print('Classic and adaptive autopilot outcomes PASS', flush=True)
        proc.stdin.close()
        assert proc.wait(timeout=10) == 0
