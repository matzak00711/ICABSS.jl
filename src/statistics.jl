# Literatue: https://ee.stanford.edu/~gray/sp.pdf

"""
# We assume that the data comes in as channels x samples (d x N).
# Each columns is one time sample.
"""

"""
    Mean

    Calculates the mean of the data-Array.
"""
    # Vector variation
mean(data::Vector{<:Real}) = sum(data) / length(data)
    # Matrix variation
mean(data::Matrix{<:Real}) = 
    sum(data; dims=2) ./ size(data, 2)
    # Mathematical shortcut
μ(data::Union{Vector{<:Real}, Matrix{<:Real}}) = mean(data)

"""
    Variance
"""
    # Vector variation
var(data::Vector{<:Real}) = 
    sum((data .- mean(data)).^2) / (length(data)-1)
    # Matrix variation
var(data::Matrix{<:Real}) = 
    sum( (data .- reshape(mean(data), :, 1)).^2; dims=2) ./ (size(data, 2) -1)
    # Mathematial shortcut
s²(data::Union{Vector{<:Real}, Matrix{<:Real}}) = var(data)

"""
    Standard Derivation
"""
std(data::Union{Vector{<:Real}, Matrix{<:Real}}) = 
    sqrt.(var(data))

σ(data::Union{Vector{<:Real}, Matrix{<:Real}}) = std(data)

"""
    Peak Amplitude

    Shows the biggest peak.
"""
peak_amplitude(data::Vector{<:Real}) = maximum(abs, data)
peak_amplitude(data::Matrix{<:Real}) = maximum(abs, data; dims=2)

"""
    Peak to Peak

    Shows the total dynamic swing.
"""
peak_to_peak(data::Vector{<:Real}) = maximum(data) - minimum(data)
peak_to_peak(data::Matrix{<:Real}) = maximum(data; dims=2) .- minimum(data; dims=2)

"""
    Root Mean Square

    The effective magnitude of the signal.
"""
rms(data::Vector{<:Real}) = sqrt.(sum(abs2, data) / length(data))

rms(data::Matrix{<:Real}) = 
    sqrt.(sum(abs2, data; dims=2) ./ size(data, 2))

"""
    Energy
"""
energy(data::Vector{<:Real}) = sum(abs2, data)
energy(data::Matrix{<:Real}) = sum(abs2, data; dims=2)
E(data::Union{Vector{<:Real}, Matrix{<:Real}}) = energy(data)

"""
    Average Power
"""
avg_power(data::Vector{<:Real}) = E(data) / length(data)
avg_power(data::Matrix{<:Real}) = E(data) ./ size(data, 2)

P̅(data::Union{Vector{<:Real}, Matrix{<:Real}}) = avg_power(data)

"""
    snr(signal, noise)

    Returns the signal-to-noise power ratio.
"""
function snr(signal::Vector{<:Real}, noise::Vector{<:Real})
    length(signal) == length(noise) || 
        throw(DimensionMismatch("Signal and nosie must have the same length."))
    avg_power(signal) / avg_power(noise)
end

function snr(signal::Matrix{<:Real}, noise::Matrix{<:Real})
    size(signal) == size(noise) ||
        throw(DimensionMismatch("Signal and noise must have the same size."))
    avg_power(signal) ./ avg_power(noise)
end

"""
    snr_db(signal, noise)
    
    Returns the signal-to-noise ratio in decibels.
"""
snr_db(signal, noise) = 10 .* log10.(snr(signal, noise))