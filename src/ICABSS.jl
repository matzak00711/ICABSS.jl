module ICABSS


using Random

include("audio.jl")
export load_audio, save_audio

include("signals.jl")
export generate_speech_like_sources
export generate_iid_sources
export generate_temporally_correlated_sources

include("statistics.jl")
# Write your package code here.
include("mixing.jl")
export mix_signals

include("statistics.jl")
include("preprocessing.jl")

end