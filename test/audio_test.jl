# This audio_test.jl was made with help of AI model: GPT-6.2
using Test
using ICABSS
using WAV: wavwrite, wavread

# Test loading of a mono audio file (one channel)
@testset "Mono Audio Loading" begin

    # Define known audio samples for a single channel
    original = [0.1, 0.2, -0.3, 0.4]

    # Create a temporary directory for the test audio file
    mktempdir() do dir
        file_path = joinpath(dir, "mono.wav")

        # Create a mono WAV file with a sample rate of 8000 Hz
        wavwrite(original, file_path, Fs=8000)

        # Load the audio file using our implementation
        audio_data, sample_rate = load_audio(file_path)

        # Verify that the original sample rate is preserved
        @test sample_rate == 8000

        # Verify that the matrix contains one channel and four samples
        @test size(audio_data) == (1, 4)

        # Verify that the loaded samples match the original values
        # Allow small numerical differences due to WAV encoding
        @test isapprox(audio_data[1, :], original, atol=1e-4)
    end

end


# Test loading of a stereo audio file (two channels)
@testset "Stereo Audio Loading" begin

    # Define different audio samples for the left and right channels
    left = [0.1, 0.2, 0.3, 0.4]
    right = [-0.1, -0.2, -0.3, -0.4]

    # Combine both channels into a matrix (samples × channels)
    # This is the matrix layout expected by WAV.jl
    original = hcat(left, right)

    # Create a temporary directory for the test audio file
    mktempdir() do dir
        file_path = joinpath(dir, "stereo.wav")

        # Create a stereo WAV file with a sample rate of 16000 Hz
        wavwrite(original, file_path, Fs=16000)

        # Load the audio file using our implementation
        audio_data, sample_rate = load_audio(file_path)

        # Verify that the original sample rate is preserved
        @test sample_rate == 16000

        # Verify that the matrix contains two channels and four samples
        @test size(audio_data) == (2, 4)

        # Verify that the first row contains the left channel
        @test isapprox(audio_data[1, :], left, atol=1e-4)

        # Verify that the second row contains the right channel
        @test isapprox(audio_data[2, :], right, atol=1e-4)
    end

end


# Audio Saving Tests
@testset "Mono Audio Saving" begin

    # Create a mono audio matrix (1 channel, 4 samples)
    original = [0.1 0.2 -0.3 0.4]
    original_sample_rate = 8000

    mktempdir() do dir
        file_path = joinpath(dir, "mono_output.wav")

        # Save the audio using our implementation
        save_audio(file_path, original, original_sample_rate)

        # Verify that the file was created
        @test isfile(file_path)

        # Read the saved file using WAV.jl
        audio_data, sample_rate = wavread(file_path)

        # Verify the sample rate
        @test sample_rate == original_sample_rate

        # Verify the matrix dimensions
        @test size(audio_data) == (4, 1)

        # Verify that the original samples are preserved
        @test isapprox(audio_data[:, 1], original[1, :], atol=1e-4)
    end

end

@testset "Stereo Audio Saving" begin

    # Create a stereo audio matrix (2 channels, 4 samples)
    original = [ 0.1  0.2  0.3  0.4;
                -0.1 -0.2 -0.3 -0.4]

    original_sample_rate = 16000

    # Create a temporary directory for the output file
    mktempdir() do dir
        file_path = joinpath(dir, "stereo_output.wav")

        # Save the stereo audio matrix
        save_audio(file_path, original, original_sample_rate)

        # Verify that the output file was created
        @test isfile(file_path)

        # Read the saved file directly using WAV.jl
        audio_data, sample_rate = wavread(file_path)

        # Verify that the sample rate is preserved
        @test sample_rate == original_sample_rate

        # Verify the WAV matrix layout (samples, channels)
        @test size(audio_data) == (4, 2)

        # Verify that the left channel is preserved
        @test isapprox(audio_data[:, 1], original[1, :], atol=1e-4)

        # Verify that the right channel is preserved
        @test isapprox(audio_data[:, 2], original[2, :], atol=1e-4)
    end

end