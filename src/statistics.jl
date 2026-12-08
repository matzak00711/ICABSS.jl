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
    sum((data .- mean(data)).^2) / length(data)
    # Matrix variation
var(data::Matrix{<:Real}) = 
    sum( (data .- reshape(mean(data), :, 1)).^2; dims=2) ./ size(data, 2)
    # Mathematial shortcut
s²(data::Union{Vector{<:Real}, Matrix{<:Real}}) = var(data)

"""
    Standard Derivation
"""
std(data::Union{Vector{<:Real}, Matrix{<:Real}}) = 
    sqrt.(var(data))

σ(data::Union{Vector{<:Real}, Matrix{<:Real}}) = std(data)

"""
    Peak

    Shows the total dynamic swing.
"""
peak(data::Vector{<:Real}) = maximum(data) - minimum(data)
peak(data::Matrix{<:Real}) = 
    vec(maximum(data; dims=2) .- minimum(data; dims=2))


"""
Root Mean Square

The effective magnitude of the signal.
"""
RMS(data::Array{<:Real}) = sqrt.(sum(abs2, data.^2) / length(data))

RMS(data::Matrix{<:Real}) = 
    sqrt.(sum(abs2, data.^2; dims=2) ./ size(data, 2))