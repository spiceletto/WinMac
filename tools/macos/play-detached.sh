#!/bin/bash
# Starts a logged 16 GB GTA VI run detached, so the game stays open if the app that started it closes.
# Usage: tools/macos/play-detached.sh [tag]
set -u
tag="${1:-play}"
repo="$(cd "$(dirname "$0")/../.." && pwd)"
python3 - "$repo" "$tag" <<'PY'
import os, re, subprocess, sys
repo, tag = sys.argv[1], sys.argv[2]
env = os.environ.copy()
defaults = {
    'WINMAC_SET': '16gb',
    'WINMAC_GAME_EXE': '/Users/hans/Desktop/~:Games:GTAVI-Xbox/GTA6.Xbox.v1.0.2.1-CYBERLEEK/game_scarlett_master.exe',
    'WINMAC_METALFX_FG': '0',
    'WINMAC_FIDELITYFX_METALFX': 'temporal',
    'WINMAC_METAL_RETINA': '0',
    'WINMAC_METAL_TEX_MIP_DROP': '1',
    'WINMAC_METAL_BUDGET_GB': '10.5',
    'WINMAC_KEPT_MIPS_MB': '320',
    # Trial for the streaming stalls in the run 15 log: upload preparation gets three helper threads.
    'WINMAC_UPLOAD_ASSIST': '1',
    'WINMAC_AMBIENT_SETTLE': '300,4',
    'WINMAC_OUTPUT': '1280x720',
    # Back to the densities of the high-20s runs (10th-14th and play.log): the 0.5 default doubled the crowd work
    # in the prison yard (skinning, cloth, hair and draws per frame).
    'WINMAC_CROWD_DENSITY': '0.25',
    'WINMAC_TRAFFIC_DENSITY': '0.25',
}
for k, v in defaults.items():
    env.setdefault(k, v)
if env.get('WINMAC_FIDELITYFX_METALFX') == '0' and env.get('WINMAC_OUTPUT') != '1920x1080':
    sys.exit("Refusing WINMAC_FIDELITYFX_METALFX=0: the title's own FSR 4 needs 1920x1080 output; at %s the picture is black." % env.get('WINMAC_OUTPUT'))
# Keep the title's car detail: anisotropic filtering 16 and 2 HD vehicles (the title resets them with a preset).
# Filtering 8 blurred road and building textures while driving with no fps gain measured, so 16 is back.
# The title's data folder moved from the Wine prefix to the shared saves folder (winmac.sh sets WINMAC_DATA_DIR
# from tools/macos/saves-folder.sh). Resolve the folder winmac.sh will use; keep the prefix path as a fallback.
def host_path(value):
    if value[:2].lower() == 'z:':
        value = value[2:]
    return value.replace('\\', '/')

def data_dir():
    if env.get('WINMAC_DATA_DIR'):
        return host_path(env['WINMAC_DATA_DIR'])
    config = host_path(env.get('WINMAC_CONFIG') or os.path.join(repo, 'winmac.toml'))
    try:
        with open(config, 'r', errors='replace') as f:
            for line in f:
                m = re.match(r'^\s*data_dir\s*=\s*["\']?([^"\'#\s]+)', line)
                if m:
                    value = host_path(m.group(1))
                    return value if os.path.isabs(value) else os.path.join(os.path.dirname(config), value)
    except OSError:
        pass
    if env.get('WINMAC_SAVES_FOLDER', '1') != '0':
        r = subprocess.run(['sh', os.path.join(repo, 'tools/macos/saves-folder.sh'), 'path'],
                           capture_output=True, text=True, env=env)
        if r.returncode == 0 and r.stdout.strip():
            return r.stdout.strip()
    prefix = host_path(env.get('WINEPREFIX') or os.path.join(repo, 'target/wineprefix-play'))
    return os.path.join(prefix, 'drive_c/users/crossover/AppData/Local/winmac/data')

settings = os.path.join(data_dir(), '7952987A', 'storage', 'settings', 'settings.xml')
if os.path.exists(settings):
    raw = open(settings, 'rb').read()
    patched = raw
    for key, value in [(b'anisotropicFiltering', b'16'), (b'vehicleHDCount', b'2')]:
        patched = re.sub(rb'(<' + key + rb' value=")[^"]*(" />)', lambda m, v=value: m.group(1) + v + m.group(2), patched, count=1)
    if patched != raw:
        open(settings, 'wb').write(patched)
        print(f'patched {settings}: anisotropicFiltering 16, vehicleHDCount 2')
with open('/dev/null', 'wb') as devnull:
    p = subprocess.Popen(['tools/macos/play-logged.sh', tag], cwd=repo, env=env, stdin=devnull, stdout=devnull, stderr=devnull, start_new_session=True)
print(f'started {tag} pid {p.pid}; log {repo}/bench-logs/{tag}.log')
PY
