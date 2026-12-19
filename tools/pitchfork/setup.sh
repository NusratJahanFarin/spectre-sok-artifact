#!/bin/bash
# Sets up Pitchfork (cdisselkoen/pitchfork + its patched angr fork) in a
# pypy3 virtualenv under tools/pitchfork/pitchfork/venv.
#
# This replaces upstream's own setup.sh, which does not stop on errors:
# its `pip install -r requirements.txt` fails on ipdb==0.12.2 with
# "use_2to3 is invalid" (the pinned 2019 packages need an old setuptools),
# and the rest of the requirements are then silently not installed.
# Safe to re-run.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if ! command -v pypy3 >/dev/null 2>&1; then
    echo "[!] pypy3 not found on PATH. Install it first (e.g. 'sudo apt install pypy3 pypy3-dev'" >&2
    echo "    or 'brew install pypy3'), then re-run this script." >&2
    exit 1
fi

if [ ! -d pitchfork ]; then
    echo "[*] Cloning cdisselkoen/pitchfork..."
    git clone https://github.com/cdisselkoen/pitchfork
else
    echo "[=] pitchfork already cloned, skipping clone."
fi
cd pitchfork

# patched angr fork, symlinked in as `angr` (shadows any pip-installed angr)
if [ ! -d angr-git ]; then
    echo "[*] Cloning cdisselkoen/angr (branch more-hooks)..."
    git clone https://github.com/cdisselkoen/angr.git -b more-hooks angr-git
else
    echo "[=] angr-git already cloned, skipping clone."
fi
[ -e angr ] || ln -s angr-git/angr angr

if [ ! -x venv/bin/pip ]; then
    echo "[*] Creating pypy3 venv..."
    rm -rf venv
    pypy3 -m venv venv
fi
# shellcheck disable=SC1091
source venv/bin/activate

# The pinned requirements (2019) only build with an old setuptools, and
# pip's isolated build env would pull a new one -> --no-build-isolation.
echo "[*] Installing requirements (this can take a few minutes)..."
pip install "setuptools<58" wheel
pip install --no-build-isolation -r requirements.txt
mkdir -p results

echo "[*] Checking the installation..."
if ! PYTHONPATH="$PWD" python -W ignore -c "import angr, claripy" >/dev/null 2>&1; then
    echo "[!] 'import angr, claripy' failed; the environment is not usable." >&2
    echo "    Run: PYTHONPATH=$PWD $PWD/venv/bin/python -c 'import angr, claripy'" >&2
    exit 1
fi

echo "[✓] Pitchfork environment ready."
echo "    Activate with: source $SCRIPT_DIR/pitchfork/venv/bin/activate"
echo "    Run (from the artifact root, venv activated):"
echo "      PYTHONPATH=$SCRIPT_DIR/pitchfork pypy3 scripts/run_pitchfork.py --auto"
