# AI Disclosure:
# Co-Pilot (model GPT Luna) was used to assist with the implementation of this test file.
# All comments and explanations were written by the author. What should be tested was 
# determined by the author.

using Random

"""Compute the root-mean-square of a non-empty numeric signal vector."""
function mean_square_root(signal)
	sqrt(sum(abs2, signal) / length(signal))
end

"""Compute activity per frame for a signal vector and positive frame size."""
function frame_root_mean_squared(signal, frame_size)
    # sqrt(1/N * sum(x_i^2)) 
    # frame of size N
    # x_i are the samples in the frame
    ## basically checks if the signal is active in that frame (not silent)
	values = Float64[]
	for first_sample in 1:frame_size:length(signal)
		last_sample = min(first_sample + frame_size - 1, length(signal))
		frame = @view signal[first_sample:last_sample]
		push!(values, mean_square_root(frame))
	end
	return values
end

"""Return the strongest normalized autocorrelation over the requested frame and lag ranges.

`signal` must contain numeric samples; `frame_size` must fit in the signal, and
`min_lag:max_lag` must be valid positive lags smaller than `frame_size`.
"""
function max_pitch_band_autocorrelation(signal; frame_size=2048, min_lag=53, max_lag=200)
	## idea: look for a strong vowel-like repeating pattern at a lag corresponding to a voice pitch.
    # => vowels are often voiced and periodic, while many consonants are unvoiced and less periodic.
	# at 16 kHz the default lags correspond to roughly 80-300 Hz  (pitch in Hz is approximately sample_rate / lag)
	
    best_correlation = -Inf
	for first_sample in 1:frame_size:(length(signal) - frame_size + 1)
		frame = @view signal[first_sample:(first_sample + frame_size - 1)]
		frame_energy = sum(abs2, frame)
		if frame_energy == 0 # avoid division by zero
			continue
		end
        
        # compare each frame with itself at different lags to find the strongest correlation
		for lag in min_lag:max_lag 
			overlap = frame_size - lag
			first_segment = @view frame[1:overlap]
			lagged_segment = @view frame[(lag + 1):frame_size]

			# normalized correlation = dot(a, b) / sqrt(sum(a^2) * sum(b^2))
			dot_product = sum(first_segment.*lagged_segment)
			segment_energies = sum(abs2, first_segment) * sum(abs2, lagged_segment)
			normalized_correlation = dot_product / sqrt(segment_energies)

			best_correlation = max(best_correlation, normalized_correlation)
		end
	end
	return best_correlation
end

"""Return the mean and variance of a non-empty numeric signal vector."""
function mean_and_variance(signal)
	signal_mean = sum(signal) / length(signal)
	variance = sum((value - signal_mean)^2 for value in signal) / length(signal)
	return signal_mean, variance
end

"""Compute excess kurtosis for a non-empty signal with nonzero variance."""
function excess_kurtosis(signal)
    ## idea: check if the signal is non-Gaussian by looking at the kurtosis
    # kurtosis = E[(X - μ)^4] / σ^4 - 3 (https://de.wikipedia.org/wiki/W%C3%B6lbung_(Statistik))
    # 0 = Gaussian, >0 = heavy-tailed (extreme values are more common i.e. signal peaks), <0 = light-tailed
	signal_mean, variance = mean_and_variance(signal)
	return sum((value - signal_mean)^4 for value in signal) / (length(signal) * variance^2) - 3
end

"""Compute Pearson correlation for equal-length, non-constant numeric vectors."""
function correlation(left, right)
    # pearson correlation = cov(X, Y) / (σ_X * σ_Y)
	left_centered = left .- sum(left) / length(left)
	right_centered = right .- sum(right) / length(right)
	return sum(left_centered .* right_centered) / sqrt(sum(abs2, left_centered) * sum(abs2, right_centered))
end

"""Compute lag-one correlation for a signal vector with at least two samples."""
function lag_one_correlation(signal)
	return correlation(@view(signal[1:(end - 1)]), @view(signal[2:end]))
end

@testset "Speech-like source generation" begin
	@testset "WAV decoding and resampling" begin
		@test ICABSS.read_le16(UInt8[0x34, 0x12], 1) == 0x1234
		@test ICABSS.read_le32(UInt8[0x78, 0x56, 0x34, 0x12], 1) == 0x12345678

		fixture_path = joinpath(@__DIR__, "fixtures", "tiny_pcm.wav") #use test .wav audio file
		wav = read(fixture_path)

		source_rate, samples = ICABSS.decode_espeak_wav(wav)
		@test source_rate == 8_000
		@test length(samples) == 8_000
		@test samples[1] == 0.0
		@test isapprox(samples[2], 0.5 * sin(2pi * 440 / source_rate); atol=1e-4)
		padded = ICABSS.resample_speech_samples(samples, source_rate, 8_000, 8_002)
		@test padded[1:8_000] == samples
		@test padded[8_001:8_002] == [0.0, 0.0]
		@test ICABSS.resample_speech_samples([0.0, 1.0], 8_000, 16_000, 4) ==
			[0.0, 0.5, 1.0, 0.0]

		## test that the decoder correctly identifies a placeholder value in the data chunk of the WAV file
		placeholder_wav = copy(wav)
		data_chunk = findfirst(index -> wav[index:(index + 3)] == codeunits("data"), 37:(length(wav) - 7))
		@test data_chunk !== nothing
		placeholder_wav[(data_chunk + 4):(data_chunk + 7)] = UInt8[0x00, 0xf0, 0xff, 0x7f]
		@test ICABSS.decode_espeak_wav(placeholder_wav) == (source_rate, samples)

		## test that the decoder throws an error for invalid WAV files
		@test_throws ArgumentError ICABSS.decode_espeak_wav(UInt8[])
		@test_throws ArgumentError ICABSS.decode_espeak_wav(wav[1:(end - 1)])
		@test_throws ArgumentError ICABSS.decode_espeak_wav(UInt8[])
	end

    # 2 second signal, 16 kHz sample rate, 2 speakers, reproducible with seed 17
	sources = generate_speech_like_sources(2, 32_000; sample_rate=16_000, rng=MersenneTwister(17))

	@test size(sources) == (2, 32_000)
	@test all(isfinite, sources) # check NaN or Inf
    # check that each source is not mute and that the two sources are not identical
	@test all(!all(iszero, source) for source in eachrow(sources))
	@test !all(isapprox.(sources[1, :], sources[2, :]))

	for source in eachrow(sources)
		## Measure activity in 1600-sample frames (100 ms at 16 kHz).
		activity = frame_root_mean_squared(source, 1_600)
        # check that at least one frame is active
		@test maximum(activity) > 0
		# check for a quiet interval (at least one frame is quiet)
		@test minimum(activity) < 0.1 * maximum(activity)
        # check for a strong vowel-like periodicity 
		@test max_pitch_band_autocorrelation(source) > 0.3
	end

    # check if generation is reproducible with the same seed
	repeated = generate_speech_like_sources(2, 32_000; sample_rate=16_000, rng=MersenneTwister(17))
	@test sources == repeated

    # check per-source custom texts and text-count validation
    custom = generate_speech_like_sources(2, 32_000; sample_rate=16_000,
        rng=MersenneTwister(17), texts=["The first speaker says a test sentence.", "The second speaker says another test sentence."])
    @test size(custom) == (2, 32_000)
    @test all(isfinite, custom)
    @test_throws ArgumentError generate_speech_like_sources(2, 32_000;
        sample_rate=16_000, rng=MersenneTwister(17), texts=["Only one text"])
end

@testset "i.i.d. non-Gaussian benchmark sources" begin
	sources = generate_iid_sources(3, 20_000; rng=MersenneTwister(23))

	@test size(sources) == (3, 20_000)
	@test all(isfinite, sources) # no NaN or Inf
	for source in eachrow(sources)
        ## FastICA assumes that the sources are zero-mean, unit-variance, and non-Gaussian.
		signal_mean, variance = mean_and_variance(source)
		@test abs(signal_mean) < 0.05 # check for zero mean 
		@test 0.8 < variance < 1.2 # check for unit variance 
		@test excess_kurtosis(source) > 1.0 # check for heavy-tailed distribution (non-Gaussian) 
	end

	@test abs(correlation(sources[1, :], sources[2, :])) < 0.05 # check for independence
	@test abs(correlation(sources[1, :] .^ 2, sources[2, :] .^ 2)) < 0.05 # check for independence of squares

    @testset "Reproducibility" begin
        # check if generation is reproducible with the same seed
        repeated = generate_iid_sources(3, 20_000; rng=MersenneTwister(23))
        @test sources == repeated
    end
end

@testset "Temporally correlated benchmark sources" begin
	coefficients = [0.8, -0.5] 
	sources = generate_temporally_correlated_sources(2, 20_000; ar_coefficients=coefficients, rng=MersenneTwister(31))

	@test size(sources) == (2, 20_000)
	@test all(isfinite, sources) #no NaN or Inf
	@test lag_one_correlation(sources[1, :]) > 0.65 # check for strong positive correlation in the first source
	@test lag_one_correlation(sources[2, :]) < -0.3 # check for strong negative correlation in the second source

    # test independence of the two sources
    @test abs(correlation(sources[1, :], sources[2, :])) < 0.05 # check for independence

    @testset "Reproducibility" begin
        # check if generation is reproducible with the same seed
        repeated = generate_temporally_correlated_sources(2, 20_000; ar_coefficients=coefficients, rng=MersenneTwister(31))
        @test sources == repeated
    end
end