module ICABSS

using Random

include("signals.jl")
include("audio.jl")

export generate_speech_like_sources
export generate_iid_sources
export generate_temporarily_correlated_sources

include("mixing.jl")
export mix_signals

end
