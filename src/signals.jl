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

## lets repeated calls return exactly the same cached samples to avoid repeated calls
const ESPEAK_PCM_CACHE = Dict{Tuple{String, String, Int, Int}, Vector{Float64}}()

function normalize_source!(source)
    source_mean = sum(source) / length(source)
    source .-= source_mean

    variance = sum(abs2, source) / length(source)
    variance > 0 || throw(ArgumentError("source must have nonzero variance"))
    source ./= sqrt(variance)

    return source
end

"""
	generate_speech_like_sources(n_sources, n_samples; sample_rate, rng, texts=nothing)

Generate independent, speech-like source signals.

`n_sources` and `n_samples` must be positive integers. `sample_rate` is the
positive sampling frequency in hertz, and `rng` is the random number generator
used to make generation reproducible. `texts` is an optional vector or tuple
containing exactly `n_sources` strings, with one text per source. The intended
result is a matrix of size `(n_sources, n_samples)`, with one source per row.
"""
function generate_speech_like_sources(n_sources, n_samples; sample_rate, rng, texts=nothing)
    n_sources > 0 || throw(ArgumentError("n_sources must be positive"))
    n_samples > 0 || throw(ArgumentError("n_samples must be positive"))
    sample_rate > 0 || throw(ArgumentError("sample_rate must be positive"))

    source_texts = if texts === nothing
						fill("Hello. This is a benchmark speech source with pauses, vowels, and syllables.", n_sources)
					else
						length(texts) == n_sources || throw(ArgumentError("texts must contain exactly n_sources entries"))
						all(text -> text isa AbstractString, texts) || throw(ArgumentError("every text must be a string"))
						collect(texts)
					end

    sources = Matrix{Float64}(undef, n_sources, n_samples)
    espeak = Sys.which("espeak-ng")

    if espeak !== nothing
        for source_index in 1:n_sources
            pitch = rand(rng, 42:76)
            speed = rand(rng, 125:165)
            voice_index = mod(source_index - 1, 4)
            voices = ("en-us+f3", "en-us+m3", "en-gb+m3", "en-gb+f3")

            text = String(source_texts[source_index])
            voice = voices[voice_index + 1]
            cache_key = (text, voice, pitch, speed)

            try
                if haskey(ESPEAK_PCM_CACHE, cache_key)
                    samples = ESPEAK_PCM_CACHE[cache_key]
                else
                    command = `$espeak -v $voice -p $pitch -s $speed --stdout $text`

                    # Decode the eSpeak-ng output. It is signed 16-bit PCM at 22050 Hz,
                    # with two bytes per sample in little-endian byte order.
                    pcm = read(command)
                    samples = Vector{Float64}(undef, div(length(pcm), 2))
                    for index in eachindex(samples)
                        # Pair of bytes: low = b[i], high = b[i + 1]
                        byte_index = 2 * (index - 1) + 1
                        low = UInt32(pcm[byte_index])
                        high = UInt32(pcm[byte_index + 1])

                        # Combine the bytes into one 16-bit unsigned value, then
                        # reinterpret its bits as a signed value in [-32768, 32767].
						# (32767=2^15 - 1 = maximum positive value of a signed 16-bit integer)
                        # Formula: raw = low + 256 * high
                        raw_value = UInt16(low | (high << 8)) 

                        # Normalize the PCM range to approximately [-1, 1].
                        samples[index] = Float64(reinterpret(Int16, raw_value)) / 32768
                    end
                    ESPEAK_PCM_CACHE[cache_key] = samples
                end

                if !isempty(samples)
                    sample_count = length(samples)

                    # Resample from 22050 Hz to sample_rate using linear interpolation.
                    # For each requested output index i:
                    # position = i * 22050 / sample_rate + 1
                    for output_index in 1:n_samples
                        position = (output_index - 1) * 22050 / sample_rate + 1
                        lower = clamp(floor(Int, position), 1, sample_count) #preceding sample
                        upper = clamp(lower + 1, 1, sample_count) # next sample
                        fraction = position - floor(position) # interpolation amount

                        # y(position) = (1 - fraction) * y(lower)
                        #               + fraction * y(upper)
                        sources[source_index, output_index] =
                            (1 - fraction) * samples[lower] + fraction * samples[upper]
                    end
                else
                    throw(ErrorException("eSpeak-ng returned no PCM samples for source $source_index and text: \"$text\""))
                end
            catch error
                if error isa ErrorException
                    rethrow()
                end

                details = sprint(showerror, error)
                throw(ErrorException("eSpeak-ng failed to synthesize source $source_index. Text: \"$text\". Error: $details"))
            end
        end
    else
        println("Please install eSpeak-ng. Linux: sudo apt-get install espeak-ng")
        throw(ErrorException("eSpeak-ng is not installed or not available in PATH"))
    end

    return sources
end

"""
	generate_iid_sources(n_sources, n_samples; rng)

	Generate independent, non-Gaussian i.i.d. benchmark sources.

	`n_sources` and `n_samples` must be positive integers. `rng` is the random
	number generator used to make generation reproducible. The result is a matrix
	of size `(n_sources, n_samples)`, with zero mean and unit variance per row.
"""
function generate_iid_sources(n_sources, n_samples; rng)
    n_sources > 0 || throw(ArgumentError("n_sources must be positive"))
    n_samples > 0 || throw(ArgumentError("n_samples must be positive"))

    sources = Matrix{Float64}(undef, n_sources, n_samples)

	float_eps = eps(Float64) #eps to avoid log(0) in the exponential distribution
    for source_index in 1:n_sources
        for sample_index in 1:n_samples
			# make independent draws from uniform samples
            exponential = -log(max(rand(rng, Float64), float_eps))
			# 50:50 chance of positive or negative sample value
            sources[source_index, sample_index] = rand(rng, Bool) ? exponential : -exponential
        end

        normalize_source!(view(sources, source_index, :))
    end

    return sources
end

"""
	generate_temporarily_correlated_sources(n_sources, n_samples; ar_coefficients, rng)

	Generate independent, temporally correlated AR(1) benchmark sources:
	x_t = a * x_{t-1} + innovation
	where: 
	- innovation (or noise) is drawn from a symmetric exponential distribution.
	- a = ar_coefficients[source_index] is the AR(1) coefficient for each source. |a| < 1
			a = 0.0 produces an i.i.d. source, while |a| = 0.9 produces a strongly (negative) correlated source.

	`n_sources` and `n_samples` must be positive integers. `ar_coefficients` must
	provide one stationary AR(1) coefficient per source (each coefficient has
	magnitude less than one). `rng` is the random number generator used to make
	generation reproducible. The result is a matrix of size `(n_sources, n_samples)`,
with one source per row.
"""
function generate_temporarily_correlated_sources(n_sources, n_samples; ar_coefficients, rng)
    n_sources > 0 || throw(ArgumentError("n_sources must be positive"))
    n_samples > 0 || throw(ArgumentError("n_samples must be positive"))
    length(ar_coefficients) == n_sources || throw(ArgumentError("ar_coefficients must contain one coefficient per source"))

    sources = Matrix{Float64}(undef, n_sources, n_samples)

    for source_index in 1:n_sources
        coefficient = ar_coefficients[source_index]
        (coefficient isa Real && abs(coefficient) < 1) || throw(ArgumentError("each AR coefficient must have magnitude less than one"))

        value = 0.0
        burn_in = 1000 #remove influence of initial value to reach stationary distribution
		
		float_eps = eps(Float64) #eps to avoid log(0) in the exponential distribution
        for sample_index in -(burn_in):n_samples 
            exponential = -log(max(rand(rng, Float64), float_eps))
			#50:50 chance of positive or negative innovation
            innovation = rand(rng, Bool) ? exponential : -exponential 
            value = Float64(coefficient) * value + innovation

            if sample_index > 0 #pos. index = non-burn-in samples
                sources[source_index, sample_index] = value
            end
        end

        normalize_source!(view(sources, source_index, :))
    end

    return sources
end
