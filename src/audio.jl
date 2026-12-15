# load and save audio files

using WAV: wavread, wavwrite
"""
    load_audio(file_path)

Load an adio file (WAV) and return audio data and sample rate in Hz
Returns the audio data as a matrix where each row is a channel and each column is a sample
"""
function load_audio(file_path::AbstractString)
    audio_data, sample_rate = wavread(file_path)
    audio_data = permutedims(audio_data)
    return audio_data, sample_rate
end

"""
    save_audio(file_path, audio_data, sample_rate)

Save audio data as a WAV file with the given sample rate in Hz
In format, audio_data is a matrix where each row is a sample and each column is a channel (WAV.jl expects this format)
"""
function save_audio(file_path::AbstractString, audio_data::AbstractMatrix, sample_rate::Real)
    audio_data = permutedims(audio_data)
    wavwrite(audio_data, file_path, Fs=sample_rate)
end