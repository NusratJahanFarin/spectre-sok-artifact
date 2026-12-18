SoK: Evaluation of Automated Detection Tools for Speculative Constant-Time Vulnerabilities — Artifact

This repository benchmarks five Spectre detection tools — SpecFuzz, KleeSpectre, BinSec/Haunted, Pitchfork, and LMTest — against a shared suite of binaries covering Spectre v1 (PHT) and Spectre v4 (STL) gadgets, a compiler/optimization-level sweep, and constant-time crypto primitives (libsodium's secretbox, poly1305, salsa, ed25519, sha512, streamxor) and tea.

Each tool is run independently through its own script, and every run's raw output is collected under results/, one subfolder per tool, so the numbers in the paper can be reproduced or re-checked directly against the files in this repo.

Repository layout
.
├── bench/                benchmark sources and compiled binaries
│   ├── src/              canonical .c sources (common/, plus per-tool
│   │                     variants for SpecFuzz and KleeSpectre)
│   └── binaries/         compiled targets: spectrev1/v4 (+ masked,
│                         compiler x -O0 sweep), crypto primitives, tea;
│                         kleespectre/ holds the LLVM bitcode for KLEE
├── tools/                one subdirectory per detector: README with
│   │                     setup/run steps, and a Dockerfile or setup.sh
│   │                     where applicable. Tool binaries/images are
│   │                     NOT vendored here — see tools/README.md
│   ├── specfuzz/
│   ├── kleespectre/
│   ├── binsec/
│   ├── pitchfork/
│   └── lmtest/
├── scripts/              one run_<tool> script per tool, plus
│   │                     scripts/binsec/ (per-module Binsec/Haunted drivers)
│   ├── build_specfuzz_binaries.sh   one-time SpecFuzz build (needs libsodium)
│   ├── run_specfuzz.sh
│   ├── run_kleespectre.sh
│   ├── run_pitchfork.py
│   ├── run_lmtest.sh
│   └── binsec/
├── results/              raw output per tool
│   ├── specfuzz/
│   ├── kleespectre/
│   ├── binsec/
│   ├── pitchfork/
│   └── lmtest/
└── sync_sources.sh       symlinks bench/src/common/*.c into binsec's
                          per-module scripts/binsec/*/programs/ dirs
Tools benchmarked
Tool	Technique	Runs in	Docs
SpecFuzz	Fuzzing (honggfuzz)	Docker (built locally)	tools/specfuzz
KleeSpectre	Symbolic execution	Docker (built locally)	tools/kleespectre
Binsec/Haunted	Relational symbolic execution	Prebuilt Docker image	tools/binsec
Pitchfork	Symbolic execution	Host, pypy3 virtualenv	tools/pitchfork
LMTest	Leakage-model testing (LMSPEC)	Host, Python virtualenv	tools/lmtest
Requirements
Docker (SpecFuzz, KleeSpectre, Binsec/Haunted)
pypy3 on PATH (Pitchfork)
Python 3.8–3.12 with the venv module, plus gdb and gcc or clang (LMTest). Python 3.13 is not supported.
Disk and time: the Docker images are large (BinSec's is about 3 GB; the SpecFuzz image builds LLVM from source and takes a long time), and several analyses run up to the 1-hour timeout used in the paper.
Quickstart

All commands are run from the artifact root. They call scripts with bash explicitly, so they do not depend on file permissions.

1. Set up each tool (see the per-tool README for details):

bash
# Wire the shared benchmark sources into Binsec's per-module dirs
# (safe to re-run).
bash ./sync_sources.sh

cd tools/specfuzz    && docker build -t specfuzz .        && cd ../..
cd tools/kleespectre && docker build -t kleespectre .     && cd ../..
cd tools/binsec      && bash ./download.sh && docker load -i binsec-haunted.tar && cd ../..
cd tools/pitchfork   && bash ./setup.sh                   && cd ../..
cd tools/lmtest      && bash ./setup.sh                   && cd ../..

2. Run each tool. SpecFuzz and KleeSpectre are single commands from the host (their setup is baked into the Docker image). BinSec's run_binsec.sh only works from inside the container's shell, since that is the only place the BinSec binary exists; running it on the host fails with command not found, which just means you are in the wrong shell.

bash
# --- KleeSpectre (Docker) ---
docker run --rm -it -v "$(pwd)":/artifact -w /artifact kleespectre \
    bash ./scripts/run_kleespectre.sh
# output: results/kleespectre/<benchmark>/messages.txt ("Total Spectre found: N")

# --- SpecFuzz (Docker) ---
# Fuzzes the pre-built instrumented binaries in bench/binaries/specfuzz/.
docker run --rm -it -v "$(pwd)":/artifact -w /artifact specfuzz \
    bash ./scripts/run_specfuzz.sh
# RUN_TIME (seconds per benchmark, default 3600) can be shortened, e.g.:
#   docker run ... -e RUN_TIME=60 specfuzz bash ./scripts/run_specfuzz.sh
# If bench/binaries/specfuzz/ is empty, build the binaries once first --
# see tools/specfuzz/README.md (needs the libsodium 1.0.18 source).

# --- BinSec/Haunted (Docker) ---
# `docker load` prints the image name; or use `docker images | grep haunted`.
IMAGE=$(docker images --format '{{.Repository}}:{{.Tag}}' | grep -i haunted | head -n1)
docker run --rm -it -v "$(pwd)":/artifact -w /artifact/scripts/binsec \
    "$IMAGE" bash
#   ^ now inside the container, in scripts/binsec/:
./run_binsec.sh
exit
# back on the host:
bash ./scripts/binsec/collect_results.sh

# --- Pitchfork (host, pypy3 venv -- NOT Docker) ---
source tools/pitchfork/pitchfork/venv/bin/activate
PYTHONPATH=tools/pitchfork/pitchfork pypy3 scripts/run_pitchfork.py --auto
deactivate

# --- LMTest (host, Python venv -- NOT Docker; run from the LMTest checkout) ---
cd tools/lmtest/leakage-model-testing
source ../venv/bin/activate
bash ../../../scripts/run_lmtest.sh
deactivate
cd ../../..

See each tools/<name>/README.md for full detail.

Results

Raw output for the runs reported in the paper is committed under results/<tool>/. Re-running a tool writes new output into the same folder. Some tools are not deterministic: KleeSpectre uses a randomized search strategy and SpecFuzz is a fuzzer, so counts can vary between runs.
