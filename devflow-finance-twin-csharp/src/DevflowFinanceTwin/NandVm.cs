// Port of he-binary-functor/nand-architecture/rust/src/lib.rs
// (sha256 a4797e039f100c1b2b5b757949a42e8f81b024047ef0e7efd14d8b524a833688)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
using System;

namespace DevflowFinanceTwin.Nand
{
    public enum Opcode : byte { Nand = 0b000, Load = 0b001, Store = 0b010, JmpZ = 0b011, Halt = 0b111 }

    public struct Instruction
    {
        public Opcode Op;
        public byte Dst, SrcA, SrcB;

        public ushort Encode()
        {
            return (ushort)(((ushort)Op << 13) | ((Dst & 0x0F) << 9) | ((SrcA & 0x0F) << 5) | (SrcB & 0x1F));
        }

        public static Instruction Decode(ushort word)
        {
            int opVal = (word >> 13) & 0x07;
            Opcode op = opVal switch
            {
                0b000 => Opcode.Nand,
                0b001 => Opcode.Load,
                0b010 => Opcode.Store,
                0b011 => Opcode.JmpZ,
                0b111 => Opcode.Halt,
                _ => throw new ArgumentException("Invalid Opcode")
            };
            return new Instruction
            {
                Op = op,
                Dst = (byte)((word >> 9) & 0x0F),
                SrcA = (byte)((word >> 5) & 0x0F),
                SrcB = (byte)(word & 0x1F)
            };
        }
    }

    public sealed class VirtualMachine
    {
        public bool[] Regs { get; } = new bool[16];
        public bool[] Memory { get; } = new bool[65536];
        public ushort Pc;
        public bool Halted;

        public void Step(ushort[] rom)
        {
            if (Halted || Pc >= rom.Length) { Halted = true; return; }
            ushort word = rom[Pc];
            checked { Pc++; }
            var inst = Instruction.Decode(word);
            switch (inst.Op)
            {
                case Opcode.Nand:
                {
                    bool a = inst.SrcA == 0 ? false : Regs[inst.SrcA];
                    int bVal = inst.SrcB & 0x0F;
                    bool b = bVal == 0 ? false : Regs[bVal];
                    bool res = !(a && b);
                    if (inst.Dst > 0) Regs[inst.Dst] = res;
                    break;
                }
                case Opcode.Load:
                    if (inst.Dst > 0) Regs[inst.Dst] = Memory[inst.SrcB];
                    break;
                case Opcode.Store:
                {
                    bool val = inst.SrcA == 0 ? false : Regs[inst.SrcA];
                    Memory[inst.SrcB] = val;
                    break;
                }
                case Opcode.JmpZ:
                {
                    bool cond = inst.SrcA == 0 ? false : Regs[inst.SrcA];
                    if (!cond) Pc = inst.SrcB;
                    break;
                }
                case Opcode.Halt:
                    Halted = true;
                    break;
            }
        }
    }
}
