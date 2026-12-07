# Synthetic source signal generation
# goal of this module: provide a set of benchmark source signals for testing ICA algorithms.
# 1. Speech-like sources
# Generate independent, speaker-like signals with changing pitch, vowel-like
# formants, voiced and unvoiced segments, and pauses or syllable-like envelopes.
# Vary these properties between speakers so their source signals are distinct.

# 2. Controlled ICA benchmark sources
# Generate independent non-Gaussian i.i.d. sources for testing FastICA.
# Generate temporally correlated sources with distinct autocorrelation
# structure (for example, AR processes) for testing SOBI.

# 3. Shared generation settings
# Keep sources at a common sample rate and duration; support reproducible
# generation through an explicit random number generator or seed.

"""
	generate_speech_like_sources(n_sources, n_samples; sample_rate, rng)

Placeholder for generating independent, speech-like source signals.

`n_sources` and `n_samples` must be positive integers. `sample_rate` is the
positive sampling frequency in hertz, and `rng` is the random number generator
used to make generation reproducible. The intended result is a matrix of size
`(n_sources, n_samples)`, with one source per row.
"""
function generate_speech_like_sources(n_sources, n_samples; sample_rate, rng)
end

"""
	generate_iid_sources(n_sources, n_samples; rng)

Placeholder for generating independent, non-Gaussian i.i.d. benchmark sources.

`n_sources` and `n_samples` must be positive integers. `rng` is the random
number generator used to make generation reproducible. The intended result is
a matrix of size `(n_sources, n_samples)`, with one source per row.
"""
function generate_iid_sources(n_sources, n_samples; rng)
end

"""
	generate_colored_sources(n_sources, n_samples; ar_coefficients, rng)

Placeholder for generating independent, temporally correlated AR(1) sources.

`n_sources` and `n_samples` must be positive integers. `ar_coefficients` must
provide one stationary AR(1) coefficient per source (each coefficient has
magnitude less than one). `rng` is the random number generator used to make
generation reproducible. The intended result is a matrix of size
`(n_sources, n_samples)`, with one source per row.
"""
function generate_colored_sources(n_sources, n_samples; ar_coefficients, rng)
end
