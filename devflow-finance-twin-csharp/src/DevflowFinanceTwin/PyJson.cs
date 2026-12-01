// Port of Python json.dumps(..., sort_keys=True, separators=(',', ':'), default=str)
// Source: src/worm.py, src/twin.py, src/audit.py
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;

namespace DevflowFinanceTwin
{
    internal static class PyJson
    {
        public static string Dumps(object value, bool defaultStr = false)
        {
            var sb = new StringBuilder();
            Write(sb, value, defaultStr);
            return sb.ToString();
        }

        static void Write(StringBuilder sb, object value, bool defaultStr)
        {
            if (value is null)
            {
                sb.Append("null");
                return;
            }
            switch (value)
            {
                case bool b:
                    sb.Append(b ? "true" : "false");
                    return;
                case string s:
                    WriteString(sb, s);
                    return;
                case int or long or uint or ulong or short or ushort or byte or sbyte:
                    sb.Append(Convert.ToString(value, CultureInfo.InvariantCulture));
                    return;
                case IDictionary dict:
                {
                    var keys = dict.Keys.Cast<object>().Select(k => k?.ToString() ?? "null").ToList();
                    keys.Sort(StringComparer.Ordinal);
                    sb.Append('{');
                    bool first = true;
                    foreach (var key in keys)
                    {
                        if (!first) sb.Append(',');
                        first = false;
                        WriteString(sb, key);
                        sb.Append(':');
                        object val = null;
                        foreach (DictionaryEntry e in dict)
                        {
                            if ((e.Key?.ToString() ?? "null") == key) { val = e.Value; break; }
                        }
                        Write(sb, val, defaultStr);
                    }
                    sb.Append('}');
                    return;
                }
                case IEnumerable seq when value is not string:
                {
                    sb.Append('[');
                    bool first = true;
                    foreach (var item in seq)
                    {
                        if (!first) sb.Append(',');
                        first = false;
                        Write(sb, item, defaultStr);
                    }
                    sb.Append(']');
                    return;
                }
                default:
                    if (defaultStr)
                    {
                        WriteString(sb, Convert.ToString(value, CultureInfo.InvariantCulture) ?? "");
                        return;
                    }
                    throw new InvalidOperationException($"Unserializable type: {value.GetType().FullName}");
            }
        }

        static void WriteString(StringBuilder sb, string s)
        {
            sb.Append('"');
            foreach (var ch in s)
            {
                switch (ch)
                {
                    case '"': sb.Append("\\\""); break;
                    case '\\': sb.Append("\\\\"); break;
                    case '\b': sb.Append("\\b"); break;
                    case '\f': sb.Append("\\f"); break;
                    case '\n': sb.Append("\\n"); break;
                    case '\r': sb.Append("\\r"); break;
                    case '\t': sb.Append("\\t"); break;
                    default:
                        if (ch < 0x20)
                            sb.Append("\\u").Append(((int)ch).ToString("x4", CultureInfo.InvariantCulture));
                        else
                            sb.Append(ch);
                        break;
                }
            }
            sb.Append('"');
        }
    }
}
