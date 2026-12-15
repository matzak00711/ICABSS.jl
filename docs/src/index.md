```@meta
CurrentModule = ICABSS
```

# ICABSS

Documentation for [ICABSS](https://github.com/matzak00711/ICABSS.jl).

```@index
```

```@autodocs
Modules = [ICABSS]
```

## Audio Loading and Saving

```julia
using ICABSS

audio_data, sample_rate = load_audio("input.wav")

save_audio("output.wav", audio_data, sample_rate)
```

### Data Format

- `load_audio()`: Converts `(samples, channels)` to `(channels, samples)` and returns `(audio_data, sample_rate)`.
- `save_audio()`: Converts `(channels, samples)` back to `(samples, channels)` and saves the data as a WAV file.
- The sample rate is expressed in Hz.

### Running Tests

Run only the audio tests:

```bash
julia --project=. test/audio_test.jl
```

Run all package tests:

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

