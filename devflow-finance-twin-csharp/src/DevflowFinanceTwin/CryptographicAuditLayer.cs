// Port of src/audit.py (sha256 3170f0c613046e208fdd0ea29558ce26f3ec857c5eccb49b2d4cad370c4caa20)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections.Generic;

namespace DevflowFinanceTwin
{
    public static class CryptographicAuditLayer
    {
        public const string SealVersion = "1.0.0";
        public const string HashAlgorithm = "sha256";

        public static Dictionary<string, object> GenerateSeal(
            string eventId,
            string parentEventHash,
            string timestamp,
            string actor,
            string operation,
            string previousStateHash,
            string resultingStateHash,
            Dictionary<string, object> metadata)
        {
            if (string.IsNullOrEmpty(eventId))
                throw new ArgumentException("event_id is required for seal generation.");
            if (string.IsNullOrEmpty(actor))
                throw new ArgumentException("actor is required for seal generation.");

            var sealData = new Dictionary<string, object>
            {
                ["seal_version"] = SealVersion,
                ["event_id"] = eventId,
                ["parent_event_hash"] = parentEventHash,
                ["timestamp"] = timestamp,
                ["actor"] = actor,
                ["operation"] = operation,
                ["previous_state_hash"] = previousStateHash,
                ["resulting_state_hash"] = resultingStateHash,
                ["metadata"] = metadata ?? new Dictionary<string, object>()
            };
            var canonical = PyJson.Dumps(sealData, defaultStr: true);
            var digest = WormStorageEngine.Sha256Hex(canonical);
            var result = new Dictionary<string, object>(sealData);
            result["cryptographic_digest"] = digest;
            return result;
        }

        public static bool VerifySeal(Dictionary<string, object> seal)
        {
            if (seal is null || seal.Count == 0) return false;
            if (!seal.TryGetValue("cryptographic_digest", out var storedObj) || storedObj is null)
                return false;
            var stored = Convert.ToString(storedObj);
            if (string.IsNullOrEmpty(stored)) return false;
            var check = new Dictionary<string, object>();
            foreach (var kv in seal)
                if (kv.Key != "cryptographic_digest") check[kv.Key] = kv.Value;
            var canonical = PyJson.Dumps(check, defaultStr: true);
            return stored == WormStorageEngine.Sha256Hex(canonical);
        }

        public static (bool ok, string err) ChainVerify(List<Dictionary<string, object>> seals)
        {
            for (int idx = 0; idx < seals.Count; idx++)
            {
                var seal = seals[idx];
                if (!VerifySeal(seal))
                    return (false, $"Seal at index {idx} failed integrity check (event: {Get(seal, "event_id")})");
                if (idx > 0)
                {
                    var prev = seals[idx - 1];
                    var expected = Convert.ToString(prev.GetValueOrDefault("cryptographic_digest", new string('0', 64)));
                    var actual = Convert.ToString(seal.GetValueOrDefault("parent_event_hash", ""));
                    if (expected != actual)
                    {
                        var exp16 = expected.Length >= 16 ? expected.Substring(0, 16) : expected;
                        var act16 = actual.Length >= 16 ? actual.Substring(0, 16) : actual;
                        return (false, $"Seal chain break at index {idx}: expected parent {exp16}, got {act16}");
                    }
                }
            }
            return (true, null);
        }

        static object Get(Dictionary<string, object> d, string k) =>
            d != null && d.TryGetValue(k, out var v) ? v : null;
    }

    internal static class DictExt
    {
        public static T GetValueOrDefault<T>(this Dictionary<string, object> d, string k, T def)
        {
            if (d != null && d.TryGetValue(k, out var v) && v is T t) return t;
            if (d != null && d.TryGetValue(k, out var v2) && v2 is not null)
            {
                try { return (T)Convert.ChangeType(v2, typeof(T)); } catch { }
            }
            return def;
        }
    }
}
