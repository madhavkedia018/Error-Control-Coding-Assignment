% BPSK BER Performance: Uncoded vs (3,1) Repetition Code
% SNR range from 0 dB to 10 dB
clear all;
close all;
clc;

% Define SNR range in dB
SNR_dB = 0:2:10;

% Convert SNR from dB to linear scale
SNR_linear = 10.^(SNR_dB/10);

% Calculate BER for uncoded BPSK
% BER = Q(sqrt(2*SNR))
% Q-function implementation: Q(x) = 0.5 * erfc(x/sqrt(2))
BER_uncoded = 0.5 * erfc(sqrt(SNR_linear));

% Calculate BER for (3,1) repetition code - Power Scaled
% For repetition code, we need to consider the probability of 2 or 3 errors
% out of 3 transmitted bits (majority decoding)
% P_error = 3*p^2*(1-p) + p^3, where p is the bit error probability
%p = BER_uncoded; % Bit error probability for each coded bit


% Calculate BER for (3,1) repetition code - Amplitude Scaled
% Each bit has 1/3 the power, so SNR per bit is SNR/3
% BER = Q(sqrt(2*SNR/3))
BER_coded_amplitude = 0.5 * erfc(sqrt(SNR_linear/5));

p = BER_coded_amplitude;
BER_coded_power = 10*p.^3.*(1-p).^2 + 5*p.^4.*(1-p) + p.^3;

% Plot the results
figure;
semilogy(SNR_dB, BER_uncoded, 'b-', 'LineWidth', 2, 'DisplayName', 'Uncoded BPSK');
hold on;
semilogy(SNR_dB, BER_coded_power, 'r--', 'LineWidth', 2, 'DisplayName', '(5,1) Repetition Code - Power Scaled');
semilogy(SNR_dB, BER_coded_amplitude, 'g-.', 'LineWidth', 2, 'DisplayName', '(5,1) Repetition Code - Amplitude Scaled');
grid on;

% Formatting
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title('BER Performance: Uncoded BPSK vs (5,1) Repetition Code');
legend('show', 'Location', 'southwest');
xlim([0 10]);
ylim([1e-6 1]);

% Display some key values
fprintf('BER at SNR = 6 dB:\n');
fprintf('Uncoded BPSK: %.2e\n', interp1(SNR_dB, BER_uncoded, 6));
fprintf('(3,1) Repetition Code - Power Scaled: %.2e\n', interp1(SNR_dB, BER_coded_power, 6));
fprintf('(3,1) Repetition Code - Amplitude Scaled: %.2e\n', interp1(SNR_dB, BER_coded_amplitude, 6));

% Calculate coding gains at BER = 1e-3 (if achievable in the SNR range)
try
    gain_power = interp1(BER_uncoded, SNR_dB, 1e-3) - interp1(BER_coded_power, SNR_dB, 1e-3);
    fprintf('\nCoding Gain (Power Scaled) at BER = 1e-3: %.2f dB\n', gain_power);
catch
    fprintf('\nBER = 1e-3 not achievable in given SNR range for power scaled comparison\n');
end

try
    gain_amplitude = interp1(BER_uncoded, SNR_dB, 1e-4) - interp1(BER_coded_amplitude, SNR_dB, 1e-4);
    fprintf('Coding Gain (Amplitude Scaled) at BER = 1e-4: %.2f dB\n', gain_amplitude);
catch
    fprintf('BER = 1e-4 not achievable in given SNR range for amplitude scaled comparison\n');
end

% Show the difference between power and amplitude scaling
fprintf('\nAt SNR = 8 dB:\n');
fprintf('Power Scaled BER: %.2e\n', interp1(SNR_dB, BER_coded_power, 8));
fprintf('Amplitude Scaled BER: %.2e\n', interp1(SNR_dB, BER_coded_amplitude, 8));
