// Port of src/quantum.py
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text;

namespace DevflowFinanceTwin
{
    public sealed class QuantumAbstractionLayer
    {
        public const int EntropyBits = 256;
        public const double MinPortfolioWeight = 0.0;
        public const double MaxPortfolioWeight = 1.0;

        public string Mode { get; }
        readonly string _deterministicSeed;

        public QuantumAbstractionLayer(string mode = "simulator", string deterministicSeed = null)
        {
            Mode = mode;
            _deterministicSeed = deterministicSeed;
        }

        public string GetQuantumEntropy(string seedModifier = "")
        {
            string rawSeed;
            if (_deterministicSeed is not null)
                rawSeed = $"QUANTUM_ENTROPY_{Mode}_{_deterministicSeed}_{seedModifier}";
            else
            {
                var randomBits = Convert.ToHexString(RandomNumberGenerator.GetBytes(EntropyBits / 8)).ToLowerInvariant();
                rawSeed = $"QUANTUM_ENTROPY_{Mode}_{randomBits}_{seedModifier}";
            }
            return Sha3_256Hex(rawSeed);
        }

        public Dictionary<string, object> RunOptimizationCircuit(Dictionary<string, double> portfolioWeights)
        {
            if (portfolioWeights is null || portfolioWeights.Count == 0)
                throw new ArgumentException("portfolio_weights must not be empty.");
            foreach (var (key, weight) in portfolioWeights)
            {
                if (weight < MinPortfolioWeight || weight > MaxPortfolioWeight)
                    throw new ArgumentException(
                        $"Weight for {key} must be in [{MinPortfolioWeight}, {MaxPortfolioWeight}], got {weight}");
            }
            var entropy = GetQuantumEntropy("optimization");
            var adjustmentFactor = Convert.ToInt32(entropy.Substring(0, 4), 16) / 65535.0 * 0.05;
            var optimized = new Dictionary<string, object>();
            foreach (var (k, v) in portfolioWeights)
                optimized[k] = Math.Round(v * (1.0 + adjustmentFactor), 4);
            return new Dictionary<string, object>
            {
                ["circuit_type"] = "QAOA_PORTFOLIO_OPTIMIZER",
                ["quantum_entropy_digest"] = entropy,
                ["suggested_allocations"] = optimized,
                ["status"] = "VALIDATED_PENDING_DETERMINISTIC_APPROVAL"
            };
        }

        public byte[] GenerateRandomBytes(int n = 32)
        {
            if (n <= 0 || n > 1024)
                throw new ArgumentException($"Byte count must be in [1, 1024], got {n}");
            return RandomNumberGenerator.GetBytes(n);
        }

        public string HashInput(string data, string algorithm = "sha3_256")
        {
            if (algorithm == "sha3_256")
                return Sha3_256Hex(data);
            if (algorithm == "sha256")
                return WormStorageEngine.Sha256Hex(data);
            throw new ArgumentException($"Unsupported hash algorithm: {algorithm}");
        }

        public static string Sha3_256Hex(string s)
        {
            var bytes = SHA3_256.HashData(Encoding.UTF8.GetBytes(s));
            var sb = new StringBuilder(64);
            foreach (var b in bytes) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }
    }
}
