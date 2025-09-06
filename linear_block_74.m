clear all;
close all;
clc;

% Generator matrix G (4,7) - From your handwritten notes in systematic form [I4 | P]
G = [1 0 0 0 1 1 0;
     0 1 0 0 1 0 1;
     0 0 1 0 0 1 1;
     0 0 0 1 1 1 1];

% Parity check matrix H (3,7) - Corresponding H matrix [P^T | I3]
H = [1 1 0 1 1 0 0;
     1 0 1 1 0 1 0;
     0 1 1 1 0 0 1];

% Verify that G*H^T = 0 (should be all zeros for valid code)
check = mod(G * H', 2);
fprintf('G*H^T check (should be all zeros):\n');
disp(check);

if any(check(:))
    error('Generator and parity check matrices are not orthogonal!');
end

fprintf('Using Generator Matrix G:\n');
disp(G);
fprintf('Using Parity Check Matrix H:\n');
disp(H);

% Create syndrome lookup table for error correction
% Calculate syndromes for all single-bit error patterns
fprintf('\nSyndrome Table:\n');
fprintf('Error Position | Syndrome\n');
fprintf('---------------|----------\n');

% Store syndrome-to-position mapping
syndrome_table = zeros(8, 3);  % 8 rows: no error + 7 single errors
error_positions = zeros(8, 1); % corresponding error positions (0 = no error)

% No error case
syndrome_table(1, :) = [0 0 0];
error_positions(1) = 0;
fprintf('     No error  | 000\n');

% Single bit error cases
for pos = 1:7
    error_vector = zeros(1, 7);
    error_vector(pos) = 1;
    syndrome = mod(H * error_vector', 2)';
    
    % Store in table
    syndrome_table(pos+1, :) = syndrome;
    error_positions(pos+1) = pos;
    
    fprintf('     Pos %d     | %d%d%d\n', pos, syndrome(1), syndrome(2), syndrome(3));
end

% Simulation parameters
SNR_dB = 0:1:10;  % SNR range in dB
num_bits = 10^7;  % Total information bits
num_blocks = num_bits / 4;  % Number of 4-bit blocks

% Initialize results
BER_uncoded_sim = zeros(size(SNR_dB));
BER_coded_power_sim = zeros(size(SNR_dB));

fprintf('\nStarting Monte Carlo Simulation...\n');
fprintf('Total information bits: %d\n', num_bits);
fprintf('Total 4-bit blocks: %d\n', num_blocks);

for snr_idx = 1:length(SNR_dB)
    fprintf('\nProcessing SNR = %d dB (%d/%d)\n', SNR_dB(snr_idx), snr_idx, length(SNR_dB));
    
    % Calculate noise variance for each case
    SNR_linear = 10^(SNR_dB(snr_idx)/10);
    
    % For uncoded BPSK: Eb/N0 = SNR_linear
    noise_var_uncoded = 1/(2*SNR_linear);
    
    % For coded BPSK (power scaled): Total power same as uncoded
    % 7 coded bits have same total power as 4 uncoded bits
    % So each coded bit has power 4/7 of uncoded bit
    % Noise variance scales accordingly
    noise_var_power = 7/(8*SNR_linear);  % Corrected noise variance
    
    % Generate random information bits for this SNR
    info_bits = randi([0 1], num_blocks, 4);
    
    % Initialize error counters
    errors_uncoded = 0;
    errors_coded_power = 0;
    
    for block_idx = 1:num_blocks
        current_info = info_bits(block_idx, :);
        
        % === UNCODED BPSK SIMULATION ===
        % BPSK modulation: 0 -> -1, 1 -> +1
        modulated_uncoded = 2*current_info - 1;
        
        % Add AWGN noise
        noise_uncoded = sqrt(noise_var_uncoded) * randn(1, 4);
        received_uncoded = modulated_uncoded + noise_uncoded;
        
        % Hard decision decoding
        decoded_uncoded = received_uncoded > 0;
        
        % Count bit errors
        errors_uncoded = errors_uncoded + sum(current_info ~= decoded_uncoded);
        
        % === CODED BPSK SIMULATION (Power Scaled) ===
        % Encode using generator matrix
        codeword = mod(current_info * G, 2);
        
        % BPSK modulation: 0 -> -1, 1 -> +1  
        modulated_coded = 2*codeword - 1;
        
        % Add AWGN noise (power scaled)
        noise_power = sqrt(noise_var_power) * randn(1, 7);
        received_power = modulated_coded + noise_power;
        
        % Hard decision decoding
        hard_decision = received_power > 0;
        
        % Calculate syndrome for error detection/correction
        syndrome = mod(H * hard_decision', 2)';
        
        % Find matching syndrome in lookup table
        error_pos = 0;  % Default: no error
        for k = 1:8
            if isequal(syndrome, syndrome_table(k, :))
                error_pos = error_positions(k);
                break;
            end
        end
        
        % Correct the error if detected
        corrected_codeword = hard_decision;
        if error_pos > 0
            corrected_codeword(error_pos) = 1 - corrected_codeword(error_pos);
        end
        
        % Extract information bits (systematic code: positions 1-4)
        decoded_info = corrected_codeword(1:4);
        
        % Count information bit errors
        errors_coded_power = errors_coded_power + sum(current_info ~= decoded_info);
    end
    
    % Calculate BER
    BER_uncoded_sim(snr_idx) = errors_uncoded / num_bits;
    BER_coded_power_sim(snr_idx) = errors_coded_power / num_bits;
    
    fprintf('  Uncoded BER: %.4e (Errors: %d)\n', BER_uncoded_sim(snr_idx), errors_uncoded);
    fprintf('  Coded Power BER: %.4e (Errors: %d)\n', BER_coded_power_sim(snr_idx), errors_coded_power);
end

% Theoretical results for comparison
SNR_dB_theory = 0:0.1:10;
SNR_linear_theory = 10.^(SNR_dB_theory/10);
BER_uncoded_theory = 0.5 * erfc(sqrt(SNR_linear_theory));
BER_coded_amplitude_theory = 0.5 * erfc(sqrt(4*SNR_linear_theory/7));

% Theoretical BER for power scaled version using binomial model
p = BER_coded_amplitude_theory;  % Symbol error probability for amplitude scaled
BER_coded_power_theory = zeros(size(p));
for i = 2:7
    BER_coded_power_theory = BER_coded_power_theory + nchoosek(7,i) * p.^i .* (1-p).^(7-i);
end

% Plot results
figure('Position', [100 100 1200 800]);
semilogy(SNR_dB_theory, BER_uncoded_theory, 'b-', 'LineWidth', 2, 'DisplayName', 'Uncoded BPSK (Theory)');
hold on;
semilogy(SNR_dB_theory, BER_coded_power_theory, 'r--', 'LineWidth', 2, 'DisplayName', '(7,4) Code Power Scaled (Theory)');
semilogy(SNR_dB_theory, BER_coded_amplitude_theory, 'g-.', 'LineWidth', 2, 'DisplayName', '(7,4) Code Amplitude Scaled (Theory)');

% Add simulation results
semilogy(SNR_dB, BER_uncoded_sim, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b', 'DisplayName', 'Uncoded BPSK (Simulation)');
semilogy(SNR_dB, BER_coded_power_sim, 'rs', 'MarkerSize', 8, 'MarkerFaceColor', 'r', 'DisplayName', '(7,4) Code Power Scaled (Simulation)');

grid on;
xlabel('SNR (dB)', 'FontSize', 12);
ylabel('Bit Error Rate (BER)', 'FontSize', 12);
title('BER Performance: Theory vs Monte Carlo Simulation for (7,4) Linear Block Code', 'FontSize', 14);
legend('show', 'Location', 'southwest', 'FontSize', 10);
xlim([0 10]);
ylim([1e-6 1]);

% Print detailed results comparison
fprintf('\n=== RESULTS COMPARISON ===\n');
fprintf('SNR(dB) | Uncoded(Sim) | Uncoded(Theory) | Power(Sim)  | Power(Theory) | Ampl(Theory)\n');
fprintf('--------|--------------|-----------------|-------------|---------------|-------------\n');
for i = 1:length(SNR_dB)
    theory_uncoded = interp1(SNR_dB_theory, BER_uncoded_theory, SNR_dB(i));
    theory_power = interp1(SNR_dB_theory, BER_coded_power_theory, SNR_dB(i));
    theory_amplitude = interp1(SNR_dB_theory, BER_coded_amplitude_theory, SNR_dB(i));
    
    fprintf('%7d | %12.3e | %15.3e | %11.3e | %13.3e | %11.3e\n', ...
        SNR_dB(i), BER_uncoded_sim(i), theory_uncoded, ...
        BER_coded_power_sim(i), theory_power, theory_amplitude);
end

% Calculate coding gains
fprintf('\n=== CODING GAINS ===\n');
target_ber = 1e-3;
try
    snr_uncoded = interp1(BER_uncoded_sim, SNR_dB, target_ber, 'linear', 'extrap');
    snr_power = interp1(BER_coded_power_sim, SNR_dB, target_ber, 'linear', 'extrap');
    gain_power = snr_uncoded - snr_power;
    fprintf('Coding Gain (Power Scaled) at BER = %.0e: %.2f dB\n', target_ber, gain_power);
catch
    fprintf('Could not calculate coding gain for power scaled at BER = %.0e\n', target_ber);
end

fprintf('\nSimulation completed successfully!\n');
fprintf('Total information bits processed: %d\n', num_bits);
fprintf('Change num_bits to 10^7 for full simulation\n');
