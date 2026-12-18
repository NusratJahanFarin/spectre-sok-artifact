#!/bin/bash
# Sets up LMTest (hw-sw-contracts/leakage-model-testing) for the artifact:
#   1. clones upstream
#   2. installs our config/vector patches into its src/
#   3. copies the benchmark binaries into its targets/
#   4. builds targets/cc_models.so (needed to import the tracers)
#   5. creates a Python venv and installs requirements.txt
#      (falls back to requirements-lock.txt if that fails)
#   6. smoke-tests the import chain
# Does NOT install system tools (gcc/clang/gdb) -- see README.md.
# Safe to re-run.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARTIFACT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$SCRIPT_DIR"

LM_DIR="$SCRIPT_DIR/leakage-model-testing"

# ------------------------------------------------------------
# 0. Tools we rely on
# ------------------------------------------------------------
for tool in git gdb; do
    command -v "$tool" >/dev/null || { echo "[!] '$tool' not found on PATH -- install it first." >&2; exit 1; }
done
if command -v clang >/dev/null; then
    CC_SHARED="clang"
elif command -v gcc >/dev/null; then
    CC_SHARED="gcc"
else
    echo "[!] neither clang nor gcc found on PATH -- install one first." >&2
    exit 1
fi

# ------------------------------------------------------------
# 1. Clone upstream
# ------------------------------------------------------------
if [ ! -d leakage-model-testing ]; then
    echo "[*] Cloning hw-sw-contracts/leakage-model-testing..."
    git clone https://github.com/hw-sw-contracts/leakage-model-testing
else
    echo "[=] leakage-model-testing already cloned, skipping."
fi

# ------------------------------------------------------------
# 2. Our config + input vectors.
# Upstream's src/config.py, zero_vectors.py, test_vectors.py only know
# its own libraries (libsodium, cryptlib, nettle, rust, jade); without
# these replacements run.sh fails with "unknown library 'salsa'".
# ------------------------------------------------------------
echo "[*] Installing benchmark-suite config (config.py, zero_vectors.py, test_vectors.py, input_generator.py)..."
cp patches/config.py leakage-model-testing/src/config.py
cp patches/zero_vectors.py leakage-model-testing/src/zero_vectors.py
cp patches/test_vectors.py leakage-model-testing/src/test_vectors.py
cp patches/input_generator.py leakage-model-testing/src/input_generator.py
cp patches/dumper.py leakage-model-testing/src/dumper.py

# secretbox and poly1305 print "USAGE: <binary> <message>" and exit when
# started without an argument, so gdb never reaches the breakpoint and the
# dump has no registers (KeyError: 'rax'). Start them with a message.
# Idempotent: the pattern no longer matches once patched.
python3 - leakage-model-testing/src/dumper.py <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old = "gdbin('r')\n"
new = ("gdbin('r' + {'secretbox': ' ' + 'A' * 32, "
       "'poly1305': ' ' + 'A' * 32}.get(library.name, ''))\n")
if old in s:
    open(p, 'w').write(s.replace(old, new))
PY

# Upstream's Fuzzer.start_constant() does `return None` when an
# algorithm has no constant test vectors (sha512, ed25519, streamxor
# have none), but runner.py unpacks the result as `duration, timed_out
# = ...`, so `./run.sh -c sha512 sha512` dies with "TypeError: cannot
# unpack non-iterable NoneType object". Return a tuple instead; the
# runner already skips the constant stage when duration is None.
# Idempotent: the pattern no longer matches once patched.
sed -i '/if not num_rounds:/{n;s/return None$/return None, False/}' leakage-model-testing/src/fuzzer.py

# ------------------------------------------------------------
# 3. Benchmark binaries. LMTest runs gdb on targets/<library>
# (src/dumper.py); upstream's targets/build.sh only builds its own
# libraries, so ours must be copied in under the names used by
# scripts/run_lmtest.sh.
# ------------------------------------------------------------
BIN_SRC="$ARTIFACT_ROOT/bench/binaries"
TARGETS_DIR="$LM_DIR/targets"
echo "[*] Copying benchmark binaries into $TARGETS_DIR ..."
# <library name used by run_lmtest.sh>:<file in bench/binaries/>
for entry in salsa:salsa sha512:sha512 ed25519:ed25519 streamxor:streamxor \
             secretbox:secretbox poly1305:poly1305 tea:tea \
             spectrev1:spectrev1 spectrev4:spectrev4 masked:spectrev1_masked; do
    lib="${entry%%:*}"
    src="$BIN_SRC/${entry#*:}"
    if [ -f "$src" ]; then
        cp "$src" "$TARGETS_DIR/$lib"
        chmod +x "$TARGETS_DIR/$lib"
        echo "    [+] $lib"
    else
        echo "    [!] missing $src -- LMTest target '$lib' will not work" >&2
    fi
done

# ------------------------------------------------------------
# 4. cache-compression models (loaded when the tracers are imported)
# ------------------------------------------------------------
if [ ! -f "$TARGETS_DIR/cc_models.so" ]; then
    echo "[*] Building targets/cc_models.so with $CC_SHARED..."
    if [ "$CC_SHARED" = "gcc" ]; then
        gcc -O3 -shared -fPIC "$TARGETS_DIR/cc_models.c" -o "$TARGETS_DIR/cc_models.so"
    else
        clang -O3 -shared "$TARGETS_DIR/cc_models.c" -o "$TARGETS_DIR/cc_models.so"
    fi
else
    echo "[=] cc_models.so already built, skipping."
fi

# ------------------------------------------------------------
# 5. Python venv. hy at the pinned commit needs Python <= 3.12.
# Override with: PYTHON=python3.11 ./setup.sh
# ------------------------------------------------------------
if [ -z "${PYTHON:-}" ]; then
    for cand in python3.10 python3.11 python3.12 python3.9 python3.8 python3; do
        if command -v "$cand" >/dev/null; then PYTHON="$cand"; break; fi
    done
fi
PYVER="$("$PYTHON" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
case "$PYVER" in
    3.8|3.9|3.10|3.11|3.12) ;;
    *) echo "[!] $PYTHON is Python $PYVER; LMTest's hy dependency needs 3.8-3.12." >&2
       echo "    Install e.g. python3.10 and run: PYTHON=python3.10 ./setup.sh" >&2
       exit 1 ;;
esac

if [ -d venv ] && ! venv/bin/python -c 'import sys; assert sys.version_info < (3, 13)' 2>/dev/null; then
    echo "[*] Existing venv is unusable, recreating..."
    rm -rf venv
fi
if [ ! -d venv ]; then
    echo "[*] Creating venv with $PYTHON ($PYVER)..."
    "$PYTHON" -m venv venv
else
    echo "[=] venv already exists, skipping creation."
fi

# shellcheck disable=SC1091
source venv/bin/activate

smoke_test() {
    ( cd "$LM_DIR" && PYTHONWARNINGS=ignore python -c "
import sys; sys.path.insert(0, 'src')
import hy
from model import get_tracer
" ) >/dev/null 2>&1
}

pip install --quiet --upgrade pip
echo "[*] Installing requirements.txt..."
pip install --quiet -r "$SCRIPT_DIR/requirements.txt" || echo "[!] requirements.txt install failed."
find venv -name __pycache__ -path '*hy*' -prune -exec rm -rf {} + 2>/dev/null || true

if ! smoke_test; then
    echo "[!] Import check failed with requirements.txt; retrying with the exact tested versions (requirements-lock.txt)..."
    pip install --quiet --force-reinstall --no-cache-dir -r "$SCRIPT_DIR/requirements-lock.txt"
    find venv -name __pycache__ -path '*hy*' -prune -exec rm -rf {} + 2>/dev/null || true
    if ! smoke_test; then
        echo "[!] LMTest still cannot import its tracers. Run this to see the error:" >&2
        echo "    cd $LM_DIR && source ../venv/bin/activate && PYTHONPATH=src python -c 'import hy; from model import get_tracer'" >&2
        exit 1
    fi
fi

echo "[✓] LMTest environment ready (Python $PYVER)."
echo
echo "Run it from the LMTest checkout:"
echo "  cd tools/lmtest/leakage-model-testing && source ../venv/bin/activate"
echo "  ../../../scripts/run_lmtest.sh"
