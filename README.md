# WifSolverCuda v4.0 (Slait modification 2025.11.28)

[Русская версия / Russian version](./README_ru.md)

WifSolverCuda is a CUDA‑accelerated brute‑force solver for partially known Bitcoin WIF private keys.

The program searches for a WIF key that matches a given Bitcoin address when only part of the WIF is known (start, end, or two parts). It can work in single‑GPU or multi‑GPU mode and supports checkpointing (resume) and unified memory.

> **Warning**: This tool is intended for **research and recovery of your own wallets only**. Do not use it for illegal activity.

---

## Basic usage

```bash
WifSolverCuda.exe [options]
```

Minimal example (your example):

```bash
WifSolverCuda.exe -wif KwDiBf89QgGbjEhKnhXJuH7LrciW3XXXXXXXihFQN9pAcRf8p2tg -a 193xmGiRrPkXs1o27ZHmSUTJFejdsttXvD -n 16 -lang ru -s 5000
```

Meaning:

- `-wif` – start of WIF key (here: prefix with unknown middle part `XXXXXXX`).
- `-a` – target Bitcoin address.
- `-n 16` – position of the first unknown character from the left (9–51).
- `-lang ru` – Russian UI.
- `-s 5000` – number of steps per kernel launch.

Run without arguments or with `-h` to show help:

```bash
WifSolverCuda.exe -h
```

---

## Command‑line parameters

Below is a consolidated description based on the internal help (`showHelp`) and argument parser (`readArgs`).

### Key / address parameters

- **`-wif`**  
  Start of WIF key `5....` (51 chars) or `L...` / `K...` (52 chars).  
  Used when you know the beginning of the WIF and want to brute‑force the rest.

- **`-wif2`**  
  End of WIF key `5....` (51 chars) or `L...` / `K...` (52 chars).  
  Used when you know the ending of the WIF and want to brute‑force the beginning.

- **`-a`**  
  Target Bitcoin address `1...` (P2PKH) or `3...` (P2SH).  
  If the address starts with `3`, P2SH mode is enabled and compressed keys are forced.

- **`-part1`**  
  First part of the key starting with `K`, `L` or `5` (for random mode).  
  Use together with `-part2` when the key is split into two parts.

- **`-part2`**  
  Second part of the key with checksum (for random mode).

- **`-checksum555`**  
  Hex checksum value for fast filtering on GPU.

- **`-decode555`**  
  Decode one WIF key and exit.  
  Usage:
  ```bash
  WifSolverCuda.exe -decode555 <WIF>
  ```

### Search range and performance

- **`-n`**  
  Position of the first unknown character in WIF from left to right, from `9` to `51`.  
  Example: if first 15 characters are known and the 16th is unknown, use `-n 16`.

- **`-n2`**  
  Additional position to spin characters, also from `9` to `51`. Increases the search space (every second `+1`).

- **`-turbo`**  
  Quick mode: skip sequences with 3 identical characters in a row.  
  Example: `-turbo 3` (default is OFF).

- **`-stride555`**  
  Hex stride for walking the key space (advanced usage).  
  Internally stored in `STRIDE`.

- **`-gpubase`**  
  Hex base for global range start in multi‑GPU mode.  
  Example:
  ```bash
  WifSolverCuda.exe ... -gpubase 0000000000000000000000000000000000000000000000000000000000000001
  ```

- **`-s`**  
  `THREAD_STEPS`: number of steps per kernel launch.  
  Example: `-s 5000`.

- **`-t`**  
  `BLOCK_THREADS`: number of threads per CUDA block.  
  Example: `-t 256`.

- **`-b`**  
  `BLOCK_NUMBER`: number of CUDA blocks.  
  Example: `-b 1024`.

### Output and checkpoints

- **`-fresult`**  
  Name of file for found keys.  
  Default: `FOUND.txt`.

- **`-fresultp`**  
  Name of file for partial results.  
  Default: `FOUND_partial.txt`.

- **`-fname`**  
  Name of checkpoint file for resume.  
  Default: `GPUid + Continue.txt`.

- **`-ftime`**  
  Interval (in seconds) for saving checkpoint.  
  Default: `60` seconds.

### GPU and memory

- **`-d`**  
  GPU device ID.  
  Default: `0`.

- **`-list`**  
  Show available CUDA devices and exit.

- **`-multi`**  
  Enable multi‑GPU mode.

- **`-gpu-list`**  
  Comma‑separated list of GPU IDs.  
  Example: `-gpu-list 0,1,2`.

- **`-disable-um555`**  
  Disable Unified Memory mode.  
  Prints a message that unified memory mode is disabled and uses classic memory handling.

### Compression and address type

- **`-c`**  
  Force compressed public keys.

- **`-u`**  
  Force uncompressed public keys (except when P2SH is used: for address `3...` compressed stays ON).

### Language and help

- **`-lang`**  
  UI language: `EN` or `RU`.  
  Default: `EN`.  
  Accepts values like `ru`, `RU`, `russian`, etc.

- **`-h`**  
  Show built‑in help and exit.

---

## Typical usage examples

### 1. Brute‑force unknown middle part of WIF (single GPU)

You know the start of the WIF and target address:

```bash
WifSolverCuda.exe \
  -wif KwDiBf89QgGbjEhKnhXJuH7LrciW3XXXXXXXihFQN9pAcRf8p2tg \
  -a 193xmGiRrPkXs1o27ZHmSUTJFejdsttXvD \
  -n 16 \
  -s 5000 \
  -lang ru
```

### 2. Use both `-n` and `-n2` to enlarge search space

```bash
WifSolverCuda.exe \
  -wif 5JXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX \
  -a 1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa \
  -n 20 \
  -n2 30 \
  -s 8000 \
  -turbo 3
```

### 3. Multi‑GPU search on GPUs 0 and 1

```bash
WifSolverCuda.exe \
  -wif KwDiBf89QgGbjEhKnhXJuH7LrciW3XXXXXXXihFQN9pAcRf8p2tg \
  -a 193xmGiRrPkXs1o27ZHmSUTJFejdsttXvD \
  -n 16 \
  -multi \
  -gpu-list 0,1 \
  -s 8000
```

### 4. Resume from checkpoint

```bash
WifSolverCuda.exe \
  -wif KwDiBf89QgGbjEhKnhXJuH7LrciW3XXXXXXXihFQN9pAcRf8p2tg \
  -a 193xmGiRrPkXs1o27ZHmSUTJFejdsttXvD \
  -n 16 \
  -fname MyCheckpoint.txt \
  -ftime 120
```

### 5. Decode a single WIF and exit

```bash
WifSolverCuda.exe -decode555 5HueCGU8rMjxEXxiPuD5BDuVKj1xxxxxx
```

---

## Build notes

This repository contains CUDA C++ sources (`main.cu`, kernels, and supporting libraries). To build `WifSolverCuda.exe` you need:

- NVIDIA CUDA toolkit compatible with your GPU and OS.
- A C++ compiler supported by the chosen CUDA toolkit.

The exact build system (Visual Studio project / makefile) depends on how this fork is structured in your environment.
