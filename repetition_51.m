clear all;
close all;
clc;

% System Parameters (matching your diagram)
N_bits = 10^7;          % Number of data bits (as specified)
SNR_dB = 0:1:10;        % SNR range in dB 
Eb_N0_dB = SNR_dB;      % Eb/N0 in dB
Eb_N0_linear = 10.^(Eb_N0_dB/10);

fprintf('=== (5,1) REPETITION CODE PERFORMANCE ANALYSIS ===\n');
fprintf('Data source: %d random bits\n', N_bits);
fprintf('Code rate: 1/5\n');
fprintf('Modulation: BPSK\n');
fprintf('Decoder: Minimum distance (majority voting)\n\n');

%% THEORETICAL BER CALCULATIONS

% Uncoded BPSK: Pe = Q(sqrt(2*Eb/N0))
BER_uncoded_theory = 0.5 * erfc(sqrt(Eb_N0_linear));
BER_amp_scaled_theory = 0.5 * erfc(sqrt(Eb_N0_linear/5));

% (3,1) Repetition Code Analysis:
% Code rate R = 1/3, so for same bit energy Eb:
% - Symbol energy Es = Eb (each coded symbol carries 1/3 bit)
% - Symbol error probability: Ps = Q(sqrt(2*Es/N0)) = Q(sqrt(2*Eb/N0))
Ps = 0.5 * erfc(sqrt(Eb_N0_linear));

% Bit error probability with majority decoding:
% Error occurs when 3 or 4 or 5 out of 5 symbols are wrong

BER_coded_theory = 10*Ps.^3.*(1-Ps).^2 + 5*Ps.^4.*(1-Ps) + Ps.^5;


%% MONTE CARLO SIMULATION

% Initialize result arrays
BER_uncoded_mc = zeros(size(Eb_N0_dB));
BER_coded_mc = zeros(size(Eb_N0_dB));

fprintf('Starting Monte Carlo Simulation...\n');
fprintf('Progress: ');

for i = 1:length(Eb_N0_dB)
    fprintf('[%d/%d] ', i, length(Eb_N0_dB));
    
    %% DATA SOURCE (Point A in your diagram)
    % Generate random binary data: 0s and 1s
    data_bits = randi([0 1], N_bits, 1);
    
    %% (5,1) REPETITION ENCODER
    % Each bit is repeated 5 times
    % Input: [b1, b2, b3, ...] → Output: [b1,b1,b1,b1,b1, b2,b2,b2,b2,b2, ...]
    coded_bits = repmat(data_bits, 1, 5);  % Repeat each bit 3 times
    coded_bits = coded_bits.';             % Transpose to get column vector
    coded_bits = coded_bits(:);            % Flatten to single column
    
    %% BPSK MODULATION
    % Mapping: 1 → +√Eb, 0 → -√Eb (or equivalently 1 → +1, 0 → -1)
    Eb = 1;  % Normalize bit energy to 1
    
    % Uncoded symbols
    uncoded_symbols = 2*data_bits - 1;  % 0→-1, 1→+1
    
    % Coded symbols  
    coded_symbols = 2*coded_bits - 1;   % 0→-1, 1→+1
    
    %% AWGN CHANNEL
    % Noise power: N0/2 per dimension
    % For normalized Eb=1: σ² = N0/2 = 1/(2*Eb/N0)
    noise_variance = 1/(2*Eb_N0_linear(i));
    noise_std = sqrt(noise_variance);
    
    % Add AWGN to transmitted symbols
    % Uncoded system
    uncoded_received = uncoded_symbols + noise_std * randn(N_bits, 1);
    
    % Coded system  
    coded_received = coded_symbols + noise_std * randn(5*N_bits, 1);
    
    %% DETECTION AND DECODING
    
    % Uncoded BPSK: Hard decision
    uncoded_detected = uncoded_received > 0;
    
    % Coded system: Minimum distance decoder (majority voting)
    % Reshape received symbols back to groups of 5
    coded_received_matrix = reshape(coded_received, 5, N_bits).'; % N_bits x 5
    
    % Hard decisions on each symbol
    coded_hard_decisions = coded_received_matrix > 0; % N_bits x 5 matrix
    
    % Majority voting: decode as 1 if at least 3 out of 5 are 1
    coded_detected = sum(coded_hard_decisions, 2) >= 3; % Majority rule
    
    %% BIT ERROR RATE CALCULATION
    BER_uncoded_mc(i) = sum(uncoded_detected ~= data_bits) / N_bits;
    BER_coded_mc(i) = sum(coded_detected ~= data_bits) / N_bits;
end

fprintf('\nSimulation completed!\n\n');

%% RESULTS AND ANALYSIS

% Create performance comparison plot
figure('Position', [100, 100, 1200, 800]);

% Plot theoretical curves
semilogy(Eb_N0_dB, BER_uncoded_theory, 'b-', 'LineWidth', 2.5, ...
         'DisplayName', 'Uncoded BPSK (Theory)');
hold on;

semilogy(Eb_N0_dB, BER_amp_scaled_theory, 'g-', 'LineWidth', 2.5, ...
         'DisplayName', 'Amplitude scaled Code (Theory)');
hold on;

semilogy(Eb_N0_dB, BER_coded_theory, 'r-', 'LineWidth', 2.5, ...
         'DisplayName', '(5,1) Repetition Code (Theory)');

% Plot Monte Carlo results
semilogy(Eb_N0_dB, BER_uncoded_mc, 'bo', 'MarkerSize', 8, ...
         'MarkerFaceColor', 'b', 'DisplayName', 'Uncoded BPSK (Simulation)');
semilogy(Eb_N0_dB, BER_coded_mc, 'rs', 'MarkerSize', 8, ...
         'MarkerFaceColor', 'r', 'DisplayName', '(5,1) Repetition Code (Simulation)');

grid on;
xlabel('E_b/N_0 (dB)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Bit Error Rate (BER)', 'FontSize', 14, 'FontWeight', 'bold');
title('Performance Comparison: Uncoded BPSK vs (5,1) Repetition Code', ...
      'FontSize', 16, 'FontWeight', 'bold');
legend('show', 'Location', 'southwest', 'FontSize', 12);
xlim([0 10]);
ylim([1e-9 1]);

% Add performance annotations
text(2, 1e-1, sprintf('Data bits: %d\nCode rate: 1/5\nDecoder: Majority voting', N_bits), ...
     'FontSize', 10, 'BackgroundColor', 'white', 'EdgeColor', 'black');

%% CODING GAIN ANALYSIS
fprintf('CODING GAIN ANALYSIS:\n');
fprintf('====================\n');

% Calculate coding gain at BER = 10^-3
target_BER = 1e-3;
try
    % Interpolate to find required Eb/N0 for target BER
    EbN0_uncoded = interp1(BER_uncoded_theory, Eb_N0_dB, target_BER, 'linear');
    EbN0_coded = interp1(BER_coded_theory, Eb_N0_dB, target_BER, 'linear');
    
    if ~isnan(EbN0_uncoded) && ~isnan(EbN0_coded)
        coding_gain = EbN0_uncoded - EbN0_coded;
        fprintf('At BER = %.0e:\n', target_BER);
        fprintf('  Uncoded BPSK requires: %.2f dB\n', EbN0_uncoded);
        fprintf('  (5,1) Rep. Code requires: %.2f dB\n', EbN0_coded);
        fprintf('  Coding Gain: %.2f dB\n\n', coding_gain);
    end
catch
    fprintf('Coding gain calculation failed - BER values may be out of range\n\n');
end

%% VERIFICATION OF THEORETICAL FORMULAS
fprintf('THEORETICAL FORMULA VERIFICATION:\n');
fprintf('=================================\n');
fprintf('For (5,1) repetition code with majority decoding:\n');
fprintf('Pe = 10*Ps^3*(1-Ps)^2 + 5*Ps^4*(1-Ps) + Ps^5, where Ps = Q(sqrt(2*Eb/N0))\n\n');

%% DETAILED RESULTS TABLE
fprintf('DETAILED RESULTS:\n');
fprintf('================\n');
fprintf('Eb/N0   | Uncoded      | Uncoded      | (3,1) Rep    | (3,1) Rep    | Improvement\n');
fprintf('(dB)    | Theory       | Simulation   | Theory       | Simulation   | Factor\n');
fprintf('--------|--------------|--------------|--------------|--------------|------------\n');

for i = 1:length(Eb_N0_dB)
    improvement = BER_uncoded_theory(i) / BER_coded_theory(i);
    fprintf('%7.1f | %12.4e | %12.4e | %12.4e | %12.4e | %10.2f\n', ...
            Eb_N0_dB(i), BER_uncoded_theory(i), BER_uncoded_mc(i), ...
            BER_coded_theory(i), BER_coded_mc(i), improvement);
end

%% MONTE CARLO ACCURACY CHECK
fprintf('\nMONTE CARLO ACCURACY:\n');
fprintf('====================\n');

% Calculate relative errors where BER > 1e-6
valid_idx_uncoded = BER_uncoded_theory > 1e-6;
valid_idx_coded = BER_coded_theory > 1e-6;

if sum(valid_idx_uncoded) > 0
    rel_error_uncoded = mean(abs(BER_uncoded_mc(valid_idx_uncoded) - ...
                               BER_uncoded_theory(valid_idx_uncoded)) ./ ...
                               BER_uncoded_theory(valid_idx_uncoded)) * 100;
    fprintf('Uncoded BPSK average relative error: %.2f%%\n', rel_error_uncoded);
end

if sum(valid_idx_coded) > 0
    rel_error_coded = mean(abs(BER_coded_mc(valid_idx_coded) - ...
                             BER_coded_theory(valid_idx_coded)) ./ ...
                             BER_coded_theory(valid_idx_coded)) * 100;
    fprintf('(5,1) Repetition code average relative error: %.2f%%\n', rel_error_coded);
end

%% SYSTEM SUMMARY
fprintf('\nSYSTEM PERFORMANCE SUMMARY:\n');
fprintf('===========================\n');
fprintf('• Data Source: %d random bits\n', N_bits);
fprintf('• Encoder: (5,1) repetition code (rate = 1/5)\n');
fprintf('• Modulation: BPSK (1→+√Eb, 0→-√Eb)\n');
fprintf('• Channel: AWGN\n');
fprintf('• Decoder: Minimum distance (majority voting)\n');
fprintf('• Result: Significant coding gain achieved!\n');

fprintf('\nKey Insight: The (5,1) repetition code trades bandwidth efficiency\n');
fprintf('(5x bandwidth) for improved error performance.\n');
