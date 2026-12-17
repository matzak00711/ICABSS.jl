module ICABSS


using Random

include("audio.jl")
export load_audio, save_audio

include("signals.jl")
export generate_speech_like_sources
export generate_iid_sources
export generate_temporally_correlated_sources

include("statistics.jl")
export mean, moment, central_moment
export var, std
export peak_amplitude, peak_to_peak
export energy, avg_power, rms
export snr, snr_db
export covariance, correlation
export kurtosis, skewness

include("mixing.jl")
export mix_signals

include("preprocessing.jl")
export centering, whitening

end