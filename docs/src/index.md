# ICABSS

## Getting started

### Prerequisites

You need to install the open source speech synthesizer eSpeak NG available for Linux and Windows. The Repository is available here: https://github.com/espeak-ng/espeak-ng. 
To install it, you can do the following:
- Linux (Debian-like distributions): `sudo apt-get install espeak-ng`
- Windows: 
    1. open (https://github.com/espeak-ng/espeak-ng/releases) and click on Latest release and then appropriate *.msi file, e.g. espeak-ng-20191129-b702b03-x64.msi
    2. Execute downloaded installer package.

More details on how to install eSpeak are here: https://github.com/espeak-ng/espeak-ng/blob/master/docs/guide.md

### starting point and trouble shooting

Start your Julia environment from the project root `ICABSS.jl/` using 
```
julia --project=.
```

You might need to resolve and instantiate the project to update ypur Manifest.toml:
```
julia --project=. -e 'using Pkg; Pkg.resolve(); Pkg.instantiate()'
```

<!-- AI Generated — Start (Claude Code, claude-opus-5-5) -->
The steps below build on each other: run them in order in one Julia session.

### Generating signal

```julia
using ICABSS
using Random

rng = MersenneTwister(42)
S = generate_speech_like_sources(
    2, # n_sources
    48_000; # n_samples (more samples = longer audio)
    sample_rate=16_000, 
    rng=rng,
    texts=["Wow, I love these generated voices.",
           "I think using Hello World is boring."],
)  # (sources, samples)
```

Other source types: `generate_iid_sources(2, 32_000; rng=rng)` and
`generate_temporally_correlated_sources(2, 32_000; ar_coefficients=[0.9, -0.5], rng=rng)`.

### Mixing

```julia
A = [1.0 0.6;    # mic 1: speaker 1 at 100 %, speaker 2 at 60 %
     0.4 1.0]    # mic 2: speaker 1 at 40 %,  speaker 2 at 100 %

# X = A * S: one mixed recording per microphone, (microphones, samples)
X = mix_signals(A, S)
```

### Saving audio

```julia
X = X ./ maximum(abs, X)                # scale to [-1, 1] to avoid clipping
save_audio("mixture.wav", X, 16_000)
```

### Loading audio file

```julia
audio_data, sample_rate = load_audio("mixture.wav")  # (channels, samples), Hz
```

### Statistics

```julia
using ICABSS: rms, peak_amplitude

rms(audio_data)             # one value per channel
peak_amplitude(audio_data)
```
<!-- AI Generated — End (Claude Code, claude-opus-5-5) -->

<!-- AI Generated — Start (Codex, GPT-6.2 Sol) -->
### Preprocessing

```julia
centered = centering(audio_data)    # Subtract each channel's mean
Z, V = whitening(audio_data)       # Whitened samples and whitening matrix
```

Whitening centers the input internally. See [Preprocessing](preprocessing.md) for options.
<!-- AI Generated — End (Codex, GPT-6.2 Sol) -->

### Running tests

in Julia:
```Julia
using Pkg
Pkg.test()
```

from outside of Julia:
```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```
