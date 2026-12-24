
clc;
clear;
close all;

%% Part 0: Get a Sound

% Select audio file
[file, path] = uigetfile('*.*', 'Choose Audio File', 'R:\Work');

if isequal(file, 0)
    error('No audio file selected');
end

% Read audio
[y, Fs] = audioread(fullfile(path, file));

% Convert stereo to mono
if size(y, 2) == 2
    y = mean(y, 2);
end

% Take 3 seconds
duration = 3;
y = y(1:min(length(y), duration*Fs));

% Time vector
t = (0:length(y)-1)/Fs;

% Plot waveform
figure;
plot(t, y);
xlabel('Time (seconds)');
ylabel('Amplitude');
title('Original Audio Signal');
grid on;

% Display sampling frequency
disp(['Sampling Frequency = ', num2str(Fs), ' Hz']);


%% Part 1: Fourier Series

% Take a short piece (0.05 seconds)
T = 0.05;
L = round(T * Fs);

x = y(1:L);
t_piece = (0:L-1)' / Fs;

T = L / Fs;
w0 = 2*pi/T;

% Number of harmonics
N = 50;

% Calculate a0
a0 = (2/T) * trapz(t_piece, x);

% Calculate Fourier coefficients
an = zeros(1,N);
bn = zeros(1,N);

for n = 1:N

    an(n) = (2/T) * trapz(t_piece, ...
        x .* cos(n*w0*t_piece));

    bn(n) = (2/T) * trapz(t_piece, ...
        x .* sin(n*w0*t_piece));

end

disp('Fourier coefficients calculated successfully');

%% Amplitude and Phase

% Convert to amplitude-phase form
An = sqrt(an.^2 + bn.^2);

phi = atan2(bn, an);

% Plot amplitude spectrum
figure;
stem(1:N, An, 'filled');
xlabel('Harmonic Number (n)');
ylabel('Amplitude');
title('Fourier Amplitude Spectrum');
grid on;

% Plot phase spectrum
figure;
stem(1:N, phi, 'filled');
xlabel('Harmonic Number (n)');
ylabel('Phase (Radians)');
title('Fourier Phase Spectrum');
grid on;

%% Reconstruct the Signal

harmonics = [5 15 50];

figure;

for k = 1:length(harmonics)

    M = harmonics(k);

    x_reconstructed = (a0/2) * ones(size(x));

    for n = 1:M
        x_reconstructed = x_reconstructed + ...
            an(n)*cos(n*w0*t_piece) + ...
            bn(n)*sin(n*w0*t_piece);
    end

    subplot(3,1,k);

    plot(t_piece, x, 'b');
    hold on;
    plot(t_piece, x_reconstructed, 'r');
    hold off;

    xlabel('Time (seconds)');
    ylabel('Amplitude');

    title(['Reconstruction using ', num2str(M), ' Harmonics']);

    legend('Original', 'Reconstructed');
    grid on;

end

%% Part 2: Fourier Transform

% Time vector
t_audio = (0:length(y)-1)' / Fs;

% Frequency range
f = 0:5:4000;

% Numerical Fourier Transform
X_trapz = zeros(size(f));

for k = 1:length(f)

    X_trapz(k) = trapz(t_audio, ...
        y .* exp(-1i*2*pi*f(k)*t_audio));

end

% Plot using Numerical Integration
figure;
plot(f, abs(X_trapz), 'b');
xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Fourier Transform using trapz');
grid on;

% FFT Method
L = length(y);

X_fft = fft(y)/Fs;
f_fft = (0:L-1)*Fs/L;

% Positive frequencies
idx = f_fft <= 4000;

X_fft_compare = interp1(f_fft(idx), ...
    X_fft(idx), f, 'linear');

% Compare both methods
figure;
plot(f, abs(X_trapz), 'b', 'LineWidth', 1.5);
hold on;

plot(f, abs(X_fft_compare), 'r--', 'LineWidth', 1.5);

xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Comparison: trapz vs FFT');
legend('Numerical Integration', 'FFT');
grid on;
% Mark the harmonics
hold on;

f0 = 1/T;
harmonic_freq = (1:10)*f0;

harmonic_values = interp1(f, abs(X_trapz), ...
    harmonic_freq, 'linear');

stem(harmonic_freq, harmonic_values, 'r');

hold off;
hold off;

disp('Part 2 completed successfully');

%% Part 3: Filtering

% 1. Keep original signal as clean signal
clean = y;

% Add white noise
noisy = clean + 0.1*randn(size(clean));

% Plot noisy signal
figure;
plot(t_audio, noisy);
xlabel('Time (seconds)');
ylabel('Amplitude');
title('Noisy Audio Signal');
grid on;

% 2. Design Low Pass Filter
fc = 1500;  % Cutoff frequency in Hz

L3 = length(noisy);

% FFT of noisy signal
X_noisy = fft(noisy);

% Frequency vector (positive and negative frequencies)
freq3 = (0:L3-1)' * Fs/L3;
freq3(freq3 > Fs/2) = freq3(freq3 > Fs/2) - Fs;

% Low Pass Filter H(f)
H = double(abs(freq3) <= fc);

% Multiply X(f) by H(f)
X_filtered = X_noisy .* H;

% Return to time domain using IFFT
filtered = real(ifft(X_filtered));

% 3. Calculate SNR before filtering
SNR_before = 10*log10( ...
    sum(clean.^2) / sum((clean-noisy).^2));

% Calculate SNR after filtering
SNR_after = 10*log10( ...
    sum(clean.^2) / sum((clean-filtered).^2));

% Display results
disp(['SNR Before Filtering = ', num2str(SNR_before), ' dB']);
disp(['SNR After Filtering = ', num2str(SNR_after), ' dB']);

% Plot comparison
figure;

subplot(3,1,1);
plot(t_audio, clean);
title('Clean Signal');
grid on;

subplot(3,1,2);
plot(t_audio, noisy);
title('Noisy Signal');
grid on;

subplot(3,1,3);
plot(t_audio, filtered);
title('Filtered Signal');
grid on;

% Listen to noisy signal
disp('Playing noisy signal...');
sound(noisy, Fs);
pause(length(noisy)/Fs + 1);

% Listen to filtered signal
disp('Playing filtered signal...');
sound(filtered, Fs);

disp('Part 3 completed successfully');

%% Part 4: Audio Compression

% 1. Apply FFT to clean signal
X_comp = fft(clean);
L_comp = length(X_comp);

% Positive frequency indices
positive_idx = 1:floor(L_comp/2)+1;

% Magnitude spectrum
mag = abs(X_comp(positive_idx));

% Test at least 8 values of K
K_values = [10 25 50 100 200 500 1000 2000];

% Store relative errors and reconstructed signals
relative_error = zeros(size(K_values));
reconstructed = cell(size(K_values));

% Sort frequency components by magnitude
[~, sorted_idx] = sort(mag, 'descend');

% 2. Keep the largest K components
for j = 1:length(K_values)

    K = K_values(j);

    selected = positive_idx(sorted_idx(1:K));

    % Create frequency mask
    mask = false(L_comp,1);

    % Keep selected positive frequencies
    mask(selected) = true;

    % Keep matching negative frequencies
    mirror_idx = L_comp - selected + 2;

    % DC and Nyquist components do not need mirroring
    mirror_idx = mirror_idx(mirror_idx >= 1 & ...
        mirror_idx <= L_comp);

    mask(mirror_idx) = true;

    % Set remaining frequencies to zero
    X_compressed = zeros(size(X_comp));
    X_compressed(mask) = X_comp(mask);

    % Reconstruct using IFFT
    reconstructed{j} = real(ifft(X_compressed));

    % Calculate relative error
    relative_error(j) = norm(clean - reconstructed{j}) ...
        / norm(clean);

end

% 3. Plot Relative Error against K
figure;

plot(K_values, relative_error, 'bo-', ...
    'LineWidth', 1.5, 'MarkerSize', 7);

xlabel('Number of Frequency Components (K)');
ylabel('Relative Error');
title('Audio Compression: Relative Error vs K');
grid on;

% Display results
disp('Compression Results:');

for j = 1:length(K_values)
    disp(['K = ', num2str(K_values(j)), ...
        ' , Relative Error = ', ...
        num2str(relative_error(j))]);
end
K_listen = 1000;

% Use the same positive-frequency bins selected during compression.
K_listen = min(K_listen, length(sorted_idx));
selected_listen = positive_idx(sorted_idx(1:K_listen));

mask_listen = false(L_comp,1);
mask_listen(selected_listen) = true;

% Add matching negative-frequency bins to preserve a real signal.
mirror_listen = L_comp - selected_listen + 2;
mirror_listen = mirror_listen(mirror_listen >= 1 & ...
    mirror_listen <= L_comp);
mask_listen(mirror_listen) = true;

X_compressed = zeros(size(X_comp));
X_compressed(mask_listen) = X_comp(mask_listen);
compressed_signal = real(ifft(X_compressed));

sound(compressed_signal, Fs);
disp('Part 4 completed successfully');





