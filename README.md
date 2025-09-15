# Error Control Coding – Simulation of Repetition and Hamming Codes

This repository contains MATLAB simulations for analyzing the performance of error control coding techniques under **BPSK modulation over an AWGN channel**.  
The focus is on simple **repetition codes** ((3,1) and (5,1)) and the **(7,4) Hamming code**, comparing their **Bit Error Rate (BER)** performance against uncoded transmission.

## Description

### 1. (3,1) Repetition Code
- Each bit is repeated **3 times** (rate 1/3).  
- Majority voting used at the receiver.  
- Improves BER but requires **3× bandwidth**.

### 2. (5,1) Repetition Code
- Each bit is repeated **5 times** (rate 1/5).  
- Stronger error protection but **5× bandwidth overhead**.  
- Best BER among the tested schemes.

### 3. (7,4) Hamming Code
- Linear block code (rate 4/7).  
- Corrects **single-bit errors** using **syndrome decoding**.  
- More bandwidth-efficient compared to repetition codes.




