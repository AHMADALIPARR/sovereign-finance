// Port of finance/rpgle/JsonExtractField.rpgle
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Licensing: see LICENSES/LicenseRef-Sovereign-Leviathan-SL-AGPL3-001.txt; preserve existing contributor notices.
using System.Text.Json;

namespace DevflowFinanceTwin.Finance.Rpgle
{
    public sealed class JsonExtractResult
    {
        public string Out { get; set; } = new string(' ', 1024);
        public decimal OutLen { get; set; }
        public string Status { get; set; } = new string(' ', 16);
    }

    public static class JsonExtractField
    {
        // As written: on success pOut is set to the field name (placeholder), not the JSON value.
        public static JsonExtractResult Extract(string pJson, decimal pJsonLen, string pField)
        {
            var result = new JsonExtractResult();
            try
            {
                var slice = pJson ?? "";
                var len = (int)pJsonLen;
                if (len < 0) len = 0;
                if (len > slice.Length) len = slice.Length;
                slice = slice.Substring(0, len);
                using var doc = JsonDocument.Parse(slice);
                if (!doc.RootElement.TryGetProperty(pField.Trim(), out _))
                {
                    result.Status = "NOTFOUND";
                    result.OutLen = 0;
                    return result;
                }
                var val = pField; // placeholder: real implementation uses yajl_tree_get to extract
                result.Out = val;
                result.OutLen = val.Trim().Length;
                result.Status = "OK";
                return result;
            }
            catch (JsonException)
            {
                result.Status = "PARSEERR";
                result.OutLen = 0;
                return result;
            }
        }
    }
}
