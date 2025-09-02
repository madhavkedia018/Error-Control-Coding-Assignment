SNR_dB = 0:0.1:10;
SNR_linear = 10.^(SNR_dB/10);

BER_uncoded = 0.5 * erfc(sqrt(SNR_linear));

BER_coded_amplitude = 0.5 * erfc(sqrt(4*SNR_linear/7));

p = BER_coded_amplitude;
BER_coded_power = zeros(size(p));
for i = 2:7
    BER_coded_power = BER_coded_power + nchoosek(7,i) * p.^i .* (1-p).^(7-i);
end

% Plot the results
figure;
semilogy(SNR_dB, BER_uncoded, 'b-', 'LineWidth', 2, 'DisplayName', 'Uncoded BPSK');
hold on;
semilogy(SNR_dB, BER_coded_power, 'r--', 'LineWidth', 2, 'DisplayName', '(7,4) Linear Block code - Power Scaled');
semilogy(SNR_dB, BER_coded_amplitude, 'g-.', 'LineWidth', 2, 'DisplayName', '(7,4) Linear Block code - Amplitude Scaled');
grid on;

% Formatting
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title('BER Performance: Uncoded BPSK vs (7,4) Linear Block Code');
legend('show', 'Location', 'southwest');
xlim([0 10]);
ylim([1e-6 1]);

% Display some key values
fprintf('BER at SNR = 6 dB:\n');
fprintf('Uncoded BPSK: %.2e\n', interp1(SNR_dB, BER_uncoded, 6));
fprintf('(7,4) Linear Block Code- Power Scaled: %.2e\n', interp1(SNR_dB, BER_coded_power, 6));
fprintf('(7,4) Linear Block Code - Amplitude Scaled: %.2e\n', interp1(SNR_dB, BER_coded_amplitude, 6));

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
