using ICABSS: μ, s², s, peak_amplitude, peak_to_peak, rms, energy, E, avg_power, P̂, snr, snr_db
using Statistics: mean, var, std
using Random

"""
    tests for the statistics.jl
    each test looks at the shapes and values of each of the functions

"""

array = randn(5,100)
list = rand(100)
single_val= [1]
single_column = [1; 1;;]
empty_list = Float64[]
empty_array = zeros(3, 0) # 3 channels, 0 samples
@testset "mean" begin
    @testset "shapes" begin
        @test size(μ(array))==(5,1)
        @test size(μ(list)) == ()
    end
    @testset "values" begin
        @test μ([10,20]) ≈ 15
        @test μ(list) ≈ mean(list)
        @test μ(array) ≈ mean(array, dims=2)
        
    end
    @testset "edgecases" begin
        @test_throws ArgumentError μ(empty_list)
        @test_throws ArgumentError μ(empty_array)
    end
end

@testset "variance" begin
    @testset "shapes" begin
        @test size(s²(array))==(5,1)
        @test size(s²(list)) == ()
    end
    @testset "values" begin
        @test s²([10,20]) ≈ var([10,20])
        @test s²([10,20], corrected = false) ≈ var([10,20], corrected=false)
        @test s²(list) ≈ var(list)
        @test s²(array) ≈ var(array, dims=2)
        @test s²(array, corrected=false) ≈ var(array, dims=2, corrected=false)
    end
    @testset "edgecases" begin
        @test_throws ArgumentError s²(single_val)
        @test_throws ArgumentError s²(single_column)
        @test s²(single_val, corrected=false) == 0
        @test s²(single_column, corrected=false) == [0; 0;;]
        @test_throws ArgumentError s²(empty_list)
        @test_throws ArgumentError s²(empty_list, corrected=false)
        @test_throws ArgumentError s²(empty_array)
        @test_throws ArgumentError s²(empty_array, corrected=false)
    end
end

@testset "std" begin
    @testset "shapes" begin
        @test size(s(array))==(5,1)
        @test size(s(list)) == ()
    end
    @testset "values" begin
        @test s([10,20]) ≈ std([10,20])
        @test s([10,20], corrected = false) ≈ 5
        @test s(list) ≈ std(list)
        @test s(array) ≈ std(array, dims=2)
        @test s(array, corrected=false) ≈ std(array, dims=2, corrected=false)
    end
    @testset "edgecases" begin
        @test_throws ArgumentError s(single_val)
        @test_throws ArgumentError s(single_column)
        @test s(single_val, corrected=false) == 0
        @test s(single_column, corrected=false) == [0; 0;;]
        @test_throws ArgumentError s(empty_list)
        @test_throws ArgumentError s(empty_list, corrected=false)
        @test_throws ArgumentError s(empty_array)
        @test_throws ArgumentError s(empty_array, corrected=false)
    end
end

basic_signal = [5, -2, 89] # 1 channel 3 values
multi_channel = [1 2 3 ; 99 98 97] # 2 channels 3 values each

@testset "peak amplitude" begin
    @testset "shapes" begin
        @test size(peak_amplitude(basic_signal)) == ()
        @test size(peak_amplitude(multi_channel)) == (2,1)
    end
    @testset "values" begin
        @test peak_amplitude(basic_signal) == 89
        @test peak_amplitude(multi_channel) == [3; 99;;]
    end
end

@testset "peak to peak" begin
    @testset "shapes" begin
        @test size(peak_to_peak(basic_signal)) == ()
        @test size(peak_to_peak(multi_channel)) == (2,1)
    end
    @testset "values" begin
        @test peak_to_peak(basic_signal) == 91
        @test peak_to_peak(multi_channel) == [2; 2;;]
    end
end


@testset "energy" begin
    @testset "shapes" begin
        @test size(energy(basic_signal)) == ()
        @test size(energy(multi_channel)) == (2,1)
        @test size(E(basic_signal)) == ()
        @test size(E(multi_channel)) == (2,1)
    end
    @testset "values" begin
        @test energy(basic_signal) == 7950
        @test energy(multi_channel) == [14; 28814;;]
        @test E(basic_signal) == 7950
        @test E(multi_channel) == [14; 28814;;]
    end
end

@testset "avg_power" begin
    @testset "shapes" begin
        @test size(avg_power(basic_signal)) == ()
        @test size(avg_power(multi_channel)) == (2,1)
        @test size(P̂(basic_signal)) == ()
        @test size(P̂(multi_channel)) == (2,1)
    end
    @testset "values" begin
        @test avg_power(basic_signal) ≈ 2650
        @test avg_power(multi_channel) ≈ [14 / 3; 28814 / 3;;]
        @test P̂(basic_signal) ≈ 2650
        @test P̂(multi_channel) ≈ [14 / 3; 28814 / 3;;]
    end
    @testset "edgecases" begin
        @test avg_power([0, 0, 0]) == 0
        @test avg_power([0 0; 0 0]) == [0; 0;;]
        @test_throws ArgumentError avg_power(empty_list)
        @test_throws ArgumentError avg_power(empty_array)
    end
end

@testset "rms" begin
    @testset "shapes" begin
        @test size(rms(basic_signal)) == ()
        @test size(rms(multi_channel)) == (2,1)
    end
    @testset "values" begin
        @test rms(basic_signal) ≈ sqrt(2650)
        @test rms(multi_channel) ≈ [sqrt(14 / 3); sqrt(28814 / 3);;]
    end
    @testset "edgecases" begin
        @test rms([0, 0, 0]) == 0
        @test rms([0 0; 0 0]) == [0; 0;;]
        @test_throws ArgumentError rms(empty_list)
        @test_throws ArgumentError rms(empty_array)
    end
end

noise = [0, -5, 0]
noise_channels = [0 -5 0; 2 2 2]
shorted_noise = [0, -5]
reshaped_channels = [0 2; -5 2; 0 2]
zero_noise = [0, 0, 0]
zero_noise_channel = [0 -5 0; 0 0 0] # second channel has zero power
@testset "snr" begin
    @testset "shapes" begin
        @test size(snr(basic_signal, noise)) == ()
        @test size(snr(multi_channel, noise_channels)) == (2,1)
    end
    @testset "values" begin
        @test snr(basic_signal, noise) ≈ 318 # 7950 / 25
        @test snr(multi_channel, noise_channels) ≈ [14 / 25; 28814 / 12;;]
    end
    @testset "dim mismatch" begin
        @test_throws DimensionMismatch snr(basic_signal, shorted_noise)
        @test_throws DimensionMismatch snr(multi_channel, reshaped_channels)        
    end
    # AI Generated (Claude Opus 5.5, medium) — Start
    @testset "edgecases" begin
        @test_throws DomainError snr(basic_signal, zero_noise)
        @test_throws DomainError snr(multi_channel, zero_noise_channel)
        @test snr([0, 0, 0], noise) == 0 # zero signal power is fine
        @test_throws ArgumentError snr(empty_list, empty_list)
        @test_throws ArgumentError snr(empty_array, empty_array)
    end
    @testset "mixed inputs" begin
        # a matrix and a vector cannot be compared
        @test_throws MethodError snr(multi_channel, noise)
        @test_throws MethodError snr(basic_signal, noise_channels)
    end
    # AI Generated (Claude Opus 5.5, medium) — End
end

@testset "snr_db" begin
    @testset "shapes" begin
        @test size(snr_db(basic_signal, noise)) == ()
        @test size(snr_db(multi_channel, noise_channels)) == (2,1)
    end
    @testset "values" begin
        @test snr_db(basic_signal, noise) ≈ 10 * log10(318)
        @test snr_db(multi_channel, noise_channels) ≈ [10 * log10(14/25); 10*log10(28814/12);;]
    end
    @testset "dim mismatch" begin
        @test_throws DimensionMismatch snr_db(basic_signal, shorted_noise)
        @test_throws DimensionMismatch snr_db(multi_channel, reshaped_channels)        
    end
    # AI Generated (Claude Opus 5.5, medium) — Start
    @testset "edgecases" begin
        @test_throws DomainError snr_db(basic_signal, zero_noise)
        @test_throws DomainError snr_db(multi_channel, zero_noise_channel)
        @test snr_db([0, 0, 0], noise) == -Inf # zero signal power -> -Inf dB
        @test_throws DomainError snr_db([NaN, 1.0, 2.0], [1.0, 1.0, 1.0])
        @test_throws ArgumentError snr_db(empty_list, empty_list)
        @test_throws ArgumentError snr_db(empty_array, empty_array)
    end
    @testset "mixed inputs" begin
        @test_throws MethodError snr_db(multi_channel, noise)
        @test_throws MethodError snr_db(basic_signal, noise_channels)
    end
    # AI Generated (Claude Opus 5.5, medium) — End
end

# AI Generated (Claude Opus 5.5, medium) — Start
@testset "extreme values" begin
    # Integer inputs near typemax/typemin must not overflow silently
    big_int = typemax(Int)
    @testset "integer overflow" begin
        @test μ([big_int, big_int]) ≈ Float64(big_int)
        @test μ([big_int big_int]) ≈ [Float64(big_int);;]
        @test peak_amplitude([typemin(Int), 0]) ≈ -Float64(typemin(Int))
        @test peak_to_peak([typemin(Int), big_int]) ≈ Float64(big_int) - Float64(typemin(Int))
        @test energy([big_int, big_int]) ≈ 2 * Float64(big_int)^2
        @test avg_power([big_int, big_int]) ≈ Float64(big_int)^2
        @test rms([big_int, big_int]) ≈ Float64(big_int)
        @test snr([big_int, big_int], [1, 1]) ≈ Float64(big_int)^2
    end
    @testset "very large and very small floats" begin
        @test μ([1e300, 1e300]) ≈ 1e300
        @test rms([1e100, 1e100]) ≈ 1e100
        @test rms([1e-100, 1e-100]) ≈ 1e-100
        @test s²([1e-100, 3e-100]) ≈ 2e-200
        @test snr_db([1e50, 1e50], [1e-50, 1e-50]) ≈ 2000
    end
end
# AI Generated (Claude Opus 5.5, medium) — End