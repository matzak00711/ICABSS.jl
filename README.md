# ICABSS

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://matzak00711.github.io/ICABSS.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://matzak00711.github.io/ICABSS.jl/dev/)
[![Build Status](https://github.com/matzak00711/ICABSS.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/matzak00711/ICABSS.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/matzak00711/ICABSS.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/matzak00711/ICABSS.jl)

## About the project

This project aims to implement an open-source Julia package that recovers individual sound
sources from mixtures (x = As), the so-called cocktail party problem (for example recovering individual voices from a mixed audio). The goal is to provide 2 algorithms for solving the problem: FastICA and SOBI using a common interface. We also implement signal generation and general data preparation as well as the actual source separation and benchmarking.

## Repo structure

```
ICABSS.jl/
├── src/
│   ├── ICABSS.jl          # Main module: includes the source files and exports the public API
│   ├── audio.jl           # Reading and writing WAV files (load_audio, save_audio)
│   ├── signals.jl         # Synthetic source generation: speech-like (eSpeak NG), i.i.d.
│   │                      #   and temporally correlated (AR) sources
│   ├── mixing.jl          # Linear instantaneous mixing of sources (mix_signals)
│   ├── statistics.jl      # Signal statistics: mean, var, std, peak amplitude,
│   │                      #   peak-to-peak, RMS
│   └── preprocessing.jl   # Preprocessing steps for ICA (in progress)
├── test/                  # Contains test files
├── docs/                  # Documentation of the project (one each for julia file)
├── .github/               # Contains CI for checks when creating PRs
├── Project.toml           # Package metadata and dependencies
├── AGENTS.md              # Rules for marking AI-generated code
├── LICENSE
└── README.md
```

## Getting started
See the [documentation](docs/src/index.md).
