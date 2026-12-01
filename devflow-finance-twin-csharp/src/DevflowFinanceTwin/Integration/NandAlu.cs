// Integration: 64-bit balance arithmetic on the NAND ports (NandDag, NandVm).
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
//
// Add: a ripple-carry adder built from NandDag.FullAdder with carry-in
// and(x, not x) = 0. Sub: NandDag.AddWords(a, not b); AddWords seeds its
// carry with nand(x, not x) = 1, so AddWords(a, not b) = a + ~b + 1 = a - b.
// AddVm: the same full adder as a 9-NAND program on the NandVm, one bit per run.
// Values are two's-complement 64-bit words; results wrap like unchecked long.
using System;
using System.Collections.Generic;
using DevflowFinanceTwin.Nand;

namespace DevflowFinanceTwin.Integration
{
    public sealed class NandAlu
    {
        public const int Width = 64;

        readonly NandDag _addDag = new();
        readonly NandRef[] _addOut = new NandRef[Width];
        readonly NandDag _subDag = new();
        readonly NandRef[] _subOut = new NandRef[Width];
        readonly bool[] _addVals;
        readonly bool[] _subVals;
        readonly VirtualMachine _vm = new();
        readonly ushort[] _fullAdderRom;

        public int AddGateCount => _addDag.Gates.Count;
        public int SubGateCount => _subDag.Gates.Count;
        public long VmSteps { get; private set; }

        public NandAlu()
        {
            // a bits are inputs 0..63, b bits are inputs 64..127 (LSB first).
            var a = new NandRef[Width];
            var b = new NandRef[Width];
            for (int i = 0; i < Width; i++) { a[i] = _addDag.Input(i); b[i] = _addDag.Input(Width + i); }
            var zero = _addDag.And(a[0], _addDag.Not(a[0]));
            var carry = zero;
            for (int i = 0; i < Width; i++)
            {
                var (sum, cout) = _addDag.FullAdder(a[i], b[i], carry);
                _addOut[i] = sum;
                carry = cout;
            }
            _addVals = new bool[_addDag.Gates.Count];

            var sa = new NandRef[Width];
            var nb = new NandRef[Width];
            for (int i = 0; i < Width; i++) { sa[i] = _subDag.Input(i); nb[i] = _subDag.Not(_subDag.Input(Width + i)); }
            var (diff, _) = _subDag.AddWords(sa, nb);
            for (int i = 0; i < Width; i++) _subOut[i] = diff[i];
            _subVals = new bool[_subDag.Gates.Count];

            _fullAdderRom = BuildFullAdderRom();
        }

        public long Add(long a, long b) => Eval(_addDag, _addVals, _addOut, a, b);

        public long Sub(long a, long b) => Eval(_subDag, _subVals, _subOut, a, b);

        static long Eval(NandDag dag, bool[] vals, NandRef[] outs, long a, long b)
        {
            ulong ua = unchecked((ulong)a), ub = unchecked((ulong)b);
            var gates = dag.Gates;
            for (int i = 0; i < gates.Count; i++)
            {
                switch (gates[i])
                {
                    case NandGate.Input inp:
                        vals[i] = inp.Index < Width
                            ? ((ua >> inp.Index) & 1UL) != 0
                            : ((ub >> (inp.Index - Width)) & 1UL) != 0;
                        break;
                    case NandGate.Nand n:
                        vals[i] = !(vals[n.A.Id] && vals[n.B.Id]);
                        break;
                }
            }
            ulong r = 0;
            for (int i = 0; i < Width; i++)
                if (vals[outs[i].Id]) r |= 1UL << i;
            return unchecked((long)r);
        }

        // NandVm full adder. Memory[0]=a, [1]=b, [2]=carry in; out [3]=sum, [4]=carry out.
        static ushort[] BuildFullAdderRom()
        {
            var prog = new List<Instruction>
            {
                new() { Op = Opcode.Load, Dst = 1, SrcB = 0 },
                new() { Op = Opcode.Load, Dst = 2, SrcB = 1 },
                new() { Op = Opcode.Load, Dst = 3, SrcB = 2 },
                new() { Op = Opcode.Nand, Dst = 4, SrcA = 1, SrcB = 2 },   // n1 = nand(a,b)
                new() { Op = Opcode.Nand, Dst = 5, SrcA = 1, SrcB = 4 },
                new() { Op = Opcode.Nand, Dst = 6, SrcA = 2, SrcB = 4 },
                new() { Op = Opcode.Nand, Dst = 7, SrcA = 5, SrcB = 6 },   // x = a xor b
                new() { Op = Opcode.Nand, Dst = 8, SrcA = 7, SrcB = 3 },   // n2 = nand(x,c)
                new() { Op = Opcode.Nand, Dst = 9, SrcA = 7, SrcB = 8 },
                new() { Op = Opcode.Nand, Dst = 10, SrcA = 3, SrcB = 8 },
                new() { Op = Opcode.Nand, Dst = 11, SrcA = 9, SrcB = 10 }, // sum = x xor c
                new() { Op = Opcode.Nand, Dst = 12, SrcA = 4, SrcB = 8 },  // carry = nand(n1,n2)
                new() { Op = Opcode.Store, SrcA = 11, SrcB = 3 },
                new() { Op = Opcode.Store, SrcA = 12, SrcB = 4 },
                new() { Op = Opcode.Halt },
            };
            var rom = new ushort[prog.Count];
            for (int i = 0; i < prog.Count; i++) rom[i] = prog[i].Encode();
            return rom;
        }

        public long AddVm(long a, long b)
        {
            ulong ua = unchecked((ulong)a), ub = unchecked((ulong)b), r = 0;
            bool carry = false;
            for (int i = 0; i < Width; i++)
            {
                _vm.Memory[0] = ((ua >> i) & 1UL) != 0;
                _vm.Memory[1] = ((ub >> i) & 1UL) != 0;
                _vm.Memory[2] = carry;
                _vm.Pc = 0;
                _vm.Halted = false;
                while (!_vm.Halted) { _vm.Step(_fullAdderRom); VmSteps++; }
                if (_vm.Memory[3]) r |= 1UL << i;
                carry = _vm.Memory[4];
            }
            return unchecked((long)r);
        }
    }
}
