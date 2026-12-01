// Port of he-binary-functor/gfnand/src/nand_lowering.rs
// (sha256 883dda70491a6767ac8eedd15d721726763178c5ee285e8345cdf7502d81e063)
// add_words uses temporaries so the two input() calls are not overlapping
// mutable borrows (the Rust source does not compile as written for that reason).
// Gate structure matches the Rust methods: not=nand(a,a), and, or, xor, half/full adder.
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;
using System.Collections.Generic;

namespace DevflowFinanceTwin.Nand
{
    public readonly struct NandRef : IEquatable<NandRef>
    {
        public readonly int Id;
        public NandRef(int id) { Id = id; }
        public bool Equals(NandRef other) => Id == other.Id;
        public override bool Equals(object obj) => obj is NandRef r && Equals(r);
        public override int GetHashCode() => Id;
    }

    public abstract class NandGate : IEquatable<NandGate>
    {
        public sealed class Input : NandGate
        {
            public readonly int Index;
            public Input(int index) { Index = index; }
            public override bool Equals(NandGate other) => other is Input i && i.Index == Index;
            public override int GetHashCode() => HashCode.Combine(0, Index);
        }
        public sealed class Nand : NandGate
        {
            public readonly NandRef A, B;
            public Nand(NandRef a, NandRef b) { A = a; B = b; }
            public override bool Equals(NandGate other) => other is Nand n && n.A.Equals(A) && n.B.Equals(B);
            public override int GetHashCode() => HashCode.Combine(1, A, B);
        }
        public abstract bool Equals(NandGate other);
        public override bool Equals(object obj) => obj is NandGate g && Equals(g);
        public abstract override int GetHashCode();
    }

    public sealed class NandDag
    {
        public List<NandGate> Gates { get; } = new();
        readonly Dictionary<NandGate, NandRef> _cache = new();

        NandRef Intern(NandGate gate)
        {
            if (_cache.TryGetValue(gate, out var rf)) return rf;
            rf = new NandRef(Gates.Count);
            Gates.Add(gate);
            _cache[gate] = rf;
            return rf;
        }

        public NandRef Input(int index) => Intern(new NandGate.Input(index));
        public NandRef Nand(NandRef a, NandRef b) => Intern(new NandGate.Nand(a, b));
        public NandRef Not(NandRef a) => Nand(a, a);
        public NandRef And(NandRef a, NandRef b) => Not(Nand(a, b));
        public NandRef Or(NandRef a, NandRef b) => Nand(Not(a), Not(b));
        public NandRef Xor(NandRef a, NandRef b)
        {
            var ab = Nand(a, b);
            return Nand(Nand(a, ab), Nand(b, ab));
        }
        public (NandRef sum, NandRef carry) HalfAdder(NandRef a, NandRef b) => (Xor(a, b), And(a, b));
        public (NandRef sum, NandRef carry) FullAdder(NandRef a, NandRef b, NandRef cin)
        {
            var (s1, c1) = HalfAdder(a, b);
            var (sum, c2) = HalfAdder(s1, cin);
            return (sum, Or(c1, c2));
        }

        public (List<NandRef> result, NandRef cout) AddWords(NandRef[] a, NandRef[] b)
        {
            if (a.Length != b.Length) throw new ArgumentException("word lengths must match");
            var result = new List<NandRef>(a.Length);
            var in0 = Input(0);
            var cin = Nand(in0, Not(in0)); // constant false, as in the Rust: nand(input(0), not(input(0)))
            for (int i = 0; i < a.Length; i++)
            {
                var (sum, cout) = FullAdder(a[i], b[i], cin);
                result.Add(sum);
                cin = cout;
            }
            return (result, cin);
        }
    }
}
