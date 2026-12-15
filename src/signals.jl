## lets repeated calls return exactly the same cached samples to avoid repeated calls
const ESPEAK_PCM_CACHE = Dict{Tuple{String, String, Int, Int}, Tuple{Int, Vector{Float64}}}()
const ESPEAK_STREAMING_DATA_SIZE = Int(0x7ffff000) # eSpeak-ng uses this placeholder value in the WAV header instead of the actual data length when streaming output.

function read_le16(bytes, offset)
    # WAV stores multi-byte numbers little-endian: the lowest byte comes first.
    return Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
end

function read_le32(bytes, offset)
    # again little-endian handling
    return Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8) |
           (Int(bytes[offset + 2]) << 16) | (Int(bytes[offset + 3]) << 24)
end


# AI Assistance Disclosure:
# Co-Pilot (model gpt-6-luna)  was used to assist with the wav-decoding implementation.
"""
    decode_espeak_wav(wav)

    Decode the raw PCM data from an eSpeak-ng WAV file. The input `wav` is a
    vector of bytes (UInt8) containing the entire WAV file. The function returns
    a tuple `(sample_rate, samples)`, where `sample_rate` is the sampling frequency
    in hertz, and `samples` is a vector of Float64 values in the range [-1, 1].

    Definition of the WAV file format is based on the RIFF specification. The definition used is
    available here: https://en.wikipedia.org/wiki/WAV
"""
function decode_espeak_wav(wav)
    # RIFF bytes 1-4 are "RIFF", 5-8 are the file size minus 8, and 9-12 are "WAVE".
    length(wav) >= 12 || throw(ArgumentError("eSpeak-ng returned an incomplete WAV header"))
    String(@view wav[1:4]) == "RIFF" && String(@view wav[9:12]) == "WAVE" ||
        throw(ArgumentError("eSpeak-ng output is not a RIFF/WAVE file"))

    sample_rate = nothing
    audio_format = nothing
    channels = nothing
    bits_per_sample = nothing
    data_start = nothing
    data_length = nothing
    chunk_offset = 13

    ## Each chunk begins with a 4-byte ID and 4-byte payload size. Chunk offsets
    # are 1-based Julia indices, and odd-sized chunks have one padding byte.

    # while checks if all eight chunk-header bytes are present
    while chunk_offset + 7 <= length(wav) # +7 because we need at least 8 bytes for the chunk header
    ## find data and fmt chunks, ignore others (e.g. LIST, fact, etc.)
        chunk_id = String(@view wav[chunk_offset:(chunk_offset + 3)]) # chunk ID is 4 bytes
        chunk_size = read_le32(wav, chunk_offset + 4)
        chunk_data = chunk_offset + 8

        if chunk_id == "data"
            data_start = chunk_data
            if chunk_size == ESPEAK_STREAMING_DATA_SIZE
                # eSpeak's streaming output uses this placeholder instead of the
                # final payload length; use the bytes actually received.
                data_length = length(wav) - chunk_data + 1
            else
                chunk_end = chunk_data + chunk_size - 1
                chunk_end <= length(wav) || throw(ArgumentError("eSpeak-ng returned a truncated WAV data chunk"))
                data_length = chunk_size
            end
            break # no need to parse further chunks after the data chunk
        end

        chunk_end = chunk_data + chunk_size - 1
        chunk_end <= length(wav) || throw(ArgumentError("eSpeak-ng returned a truncated WAV chunk"))

        if chunk_id == "fmt "
            if chunk_size < 16 # the minimum size of the fmt chunk for PCM format
                throw(ArgumentError("WAV format chunk is incomplete"))
            end
            # Offsets below are relative to the fmt payload: format (2 bytes),
            # channels (2), sample rate (4), byte rate (4), block align (2),
            # then bits per sample (2). Byte rate and block align are unused.
            audio_format = read_le16(wav, chunk_data)
            channels = read_le16(wav, chunk_data + 2)
            sample_rate = read_le32(wav, chunk_data + 4)
            bits_per_sample = read_le16(wav, chunk_data + 14)
        end

        ## move to the next chunk (mod for padding if the chunk size is odd)
        chunk_offset = chunk_data + chunk_size + mod(chunk_size, 2)
    end

    if sample_rate === nothing || audio_format === nothing || channels === nothing ||
       bits_per_sample === nothing 
        throw(ArgumentError("eSpeak-ng WAV is missing required fmt chunk"))
    end

    audio_format == 1 || throw(ArgumentError("eSpeak-ng WAV must use uncompressed PCM"))
    channels == 1 || throw(ArgumentError("eSpeak-ng WAV must be mono"))
    bits_per_sample == 16 || throw(ArgumentError("eSpeak-ng WAV must use 16-bit samples"))
    sample_rate > 0 || throw(ArgumentError("eSpeak-ng WAV has an invalid sample rate"))
    data_start !== nothing || throw(ArgumentError("eSpeak-ng WAV has no data chunk"))
    data_length !== nothing || throw(ArgumentError("eSpeak-ng WAV has no data chunk"))
    iseven(data_length) || throw(ArgumentError("eSpeak-ng WAV has an incomplete PCM sample"))

    samples = Vector{Float64}(undef, div(data_length, 2))
    for index in eachindex(samples)
        # 16-bit mono PCM is two little-endian bytes per sample.
        byte_offset = data_start + 2 * (index - 1)
        # Combine the bytes into one 16-bit unsigned value, then
        # reinterpret its bits as a signed value in [-32768, 32767]
        raw_value = UInt16(read_le16(wav, byte_offset))
        # Normalize the PCM range to approximately [-1, 1].
        samples[index] = Float64(reinterpret(Int16, raw_value)) / 32768
    end

    return sample_rate, samples
end

"""
    resample_speech_samples(samples, source_rate, target_rate, n_samples)

    Resample the speech samples from `source_rate` to `target_rate` using linear interpolation.
    The input `samples` is a vector of Float64 values in the range [-1, 1]. 
    returns a vector of `n_samples` Float64 values in the range [-1, 1].
    If the resampled position exceeds the length of the input samples, the output will be zero-padded. 
"""
function resample_speech_samples(samples, source_rate, target_rate, n_samples)
    output = zeros(Float64, n_samples)
    sample_count = length(samples)

    for output_index in 1:n_samples
        # map output to a possibly fractional, 1-based input position.
        position = (output_index - 1) * source_rate / target_rate + 1
        position > sample_count && continue # beyond the end of the source samples, leave as zero

        ## linear interpolation between the surrounding input samples. For example, at
        # position 2.25, use 75% of sample 2 and 25% of sample 3.
        lower = floor(Int, position)
        upper = min(lower + 1, sample_count)
        fraction = position - lower
        output[output_index] = (1 - fraction) * samples[lower] + fraction * samples[upper]
    end

    return output
end

function normalize_source!(source)
    source_mean = sum(source) / length(source)
    source .-= source_mean

    variance = sum(abs2, source) / length(source)
    variance > 0 || throw(ArgumentError("source must have nonzero variance"))
    source ./= sqrt(variance)

    return source
end


# AI Assistance Disclosure:
# Co-Pilot (model gpt-6-luna)  was used to assist with the conversion of eSpeak-ng output
# (raw PCM data) into the sampled audio signal, including PCM decoding
# and linear interpolation for resampling.
# The implementation was reviewed and adapted by the author.
# All comments and explanations were written by the author.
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
    voices = ("en-us+f3", "en-us+m3", "en-gb+m3", "en-gb+f3")
    n_voices = length(voices)

    if espeak !== nothing
        for source_index in 1:n_sources
            # Vary eSpeak pitch and words-per-minute speed to diversify sources;
            # the supplied RNG keeps those choices reproducible for a given seed.
            pitch = rand(rng, 42:76)
            speed = rand(rng, 125:165)
            voice_index = mod(source_index - 1, n_voices)

            text = String(source_texts[source_index])
            voice = voices[voice_index + 1]
            cache_key = (text, voice, pitch, speed)

            try
                if haskey(ESPEAK_PCM_CACHE, cache_key)
                    source_rate, samples = ESPEAK_PCM_CACHE[cache_key]
                else
                    command = `$espeak -v $voice -p $pitch -s $speed --stdout $text`
                    source_rate, samples = decode_espeak_wav(read(command))
                    ESPEAK_PCM_CACHE[cache_key] = (source_rate, samples)
                end

                if !isempty(samples)
                    sources[source_index, :] = resample_speech_samples(
                        samples, source_rate, sample_rate, n_samples)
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

	Generate independent, non-Gaussian i.i.d. benchmark sources for FastICA.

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

# AI Assistance Disclosure:
# Co-Pilot (model gpt-6-luna) was used to support the conceptual design of the
# temporarily correlated source generation algorithm, particularly
# the use of a burn-in period to reduce the influence of initial
# conditions and the design of the autoregressive (AR) process.
# The implementation was developed and adapted by the author.
# All comments and explanations were written by the author.
"""
	generate_temporally_correlated_sources(n_sources, n_samples; ar_coefficients, rng)

	Generate independent, temporally correlated AR(1) benchmark sources for SOBI:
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
function generate_temporally_correlated_sources(n_sources, n_samples; ar_coefficients, rng)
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
