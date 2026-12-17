#!/bin/bash
# Clones hw-sw-contracts/leakage-model-testing (LMTEST) and sets up a venv
# with its Python dependencies. Does NOT install the system toolchain
# (gcc/clang/gmp/cargo/jasminc) -- see README.md for that; those aren't
# pip-installable and mostly need version-pinned system packages.
# Safe to re-run: skips steps whose target already exists.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ ! -d leakage-model-testing ]; then
    echo "[*] Cloning hw-sw-contracts/leakage-model-testing..."
    git clone https://github.com/hw-sw-contracts/leakage-model-testing
else
    echo "[=] leakage-model-testing already cloned, skipping."
fi

# ------------------------------------------------------------
# Upstream's src/config.py, zero_vectors.py, test_vectors.py only
# cover a handful of built-in algorithms/libraries (libsodium,
# cryptlib, nettle, rust, jade) and don't know about our own
# benchmark suite at all. patches/ holds working replacements that
# add every benchmark (salsa, sha512, ed25519, streamxor, secretbox,
# poly1305, tea) plus the litmus-test cases (case_1-case_14, masked,
# spectrev1/spectrev4) as their own FUNCTIONS entries, with matching
# zero/test input vectors -- without these, run.sh fails immediately
# with "unknown library 'salsa'; choose from ('libsodium', ...)".
# Safe to re-run: always overwrites with the current patched version.
# ------------------------------------------------------------
echo "[*] Installing benchmark-suite config (config.py, zero_vectors.py, test_vectors.py, input_generator.py)..."
cp patches/config.py leakage-model-testing/src/config.py
cp patches/zero_vectors.py leakage-model-testing/src/zero_vectors.py
cp patches/test_vectors.py leakage-model-testing/src/test_vectors.py
cp patches/input_generator.py leakage-model-testing/src/input_generator.py

if [ ! -d venv ]; then
    echo "[*] Creating venv..."
    python3 -m venv venv
else
    echo "[=] venv already exists, skipping creation."
fi

# shellcheck disable=SC1091
source venv/bin/activate

echo "[*] Installing Python requirements..."
pip install -r leakage-model-testing/requirements.txt

echo "[✓] Python environment ready."
echo
echo "Still needed before running anything (see README.md for details):"
echo "  - gcc 11.4.0, clang 14.0.0-1ubuntu1.1, gmp 6.2.1, zstd, cargo 1.73.0-nightly"
echo "  - jasminc (Jasmin Compiler 2023.06.0) -- see the Jasmin wiki"
echo "  - then: cd leakage-model-testing/targets && ./build.sh"
