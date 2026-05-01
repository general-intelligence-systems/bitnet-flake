# bitnet-flake

[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/general-intelligence-systems/bitnet-flake)

Nix flake for running Microsoft BitNet 1-bit LLM inference via [bitnet.cpp](https://github.com/microsoft/BitNet).

## Quick start

Run the default model (BitNet-2B-4T):

```sh
nix run github:general-intelligence-systems/bitnet-flake
```

Run a specific model:

```sh
nix run github:general-intelligence-systems/bitnet-flake#falcon3-3B-instruct
```

Pass extra args (non-interactive):

```sh
nix run github:general-intelligence-systems/bitnet-flake -- -p "Explain 1-bit LLMs" -n 128
```

## Available models

```
bitnet-large
bitnet-3B
llama3-8B-1_58
bitnet-2B-4T
falcon3-1B-instruct
falcon3-3B-instruct
falcon3-3B
falcon3-7B-instruct
falcon3-7B
falcon3-10B-instruct
falcon3-10B
falcon-e-1B-instruct
falcon-e-1B-base
falcon-e-3B-instruct
falcon-e-3B-base
```

## Dev shell

```sh
nix develop github:general-intelligence-systems/bitnet-flake
```
