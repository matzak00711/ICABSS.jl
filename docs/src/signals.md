# Signal generation
<!-- AI Generated — Start (Co-Pilot, gpt-5-luna) -->
`src/signals.jl` provides utilities for generating synthetic source signals. Each
generator accepts the number of sources and samples and returns a matrix with
shape `(sources, samples)`.

All three functions take these arguments:

- `n_sources`: positive number of source signals to generate.
- `n_samples`: positive number of samples in each source. The returned matrix
	has one source per row and shape `(n_sources, n_samples)`.
- `rng`: random-number generator used for reproducible generation.

### `generate_iid_sources(n_sources, n_samples; rng)`

Generates independent, identically distributed sources. Each row is normalized
to zero mean and unit variance. 

### `generate_temporally_correlated_sources(n_sources, n_samples; ar_coefficients, rng)`

Generates independent AR(1) sources. In addition to the common arguments:

- `ar_coefficients`: one real coefficient per source, supplied in a vector or
	other indexable collection. Each coefficient must have magnitude less than
	one. A coefficient of zero gives an i.i.d. source; coefficients closer to
	`-1` or `1` produce stronger temporal correlation.

### `generate_speech_like_sources(n_sources, n_samples; sample_rate, rng, texts=nothing)`

Generates speech sources using eSpeak NG. In addition to the common arguments:

- `sample_rate`: positive output sampling frequency in hertz.
- `texts`: optional vector or tuple of exactly `n_sources` strings, with one
	text (such as a sentence) for each source. If omitted, a default sentence is
	used for every source.

Pitch and speaking rate are varied using `rng`, and voices cycle through four
English voice variants. See [Generating signal](index.md#generating-signal) for
examples.
<!-- AI Generated — End -->