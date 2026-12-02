// FRACTURE probe: ALOAD/ASTORE with a forged length cell.
// mem[100] is set to INT64_MAX (a "length"), then ALOAD reads index 5000.
// The computed cell is 100+1+5000 = 5101, past the 4096-cell memory.
// A fail-closed machine must return BadAddress. Anything else (crash,
// silent garbage value, ok=true) is the defect. Run under timeout; this
// program is deliberately isolated from the negative suite.
#include <cstdint>
#include <iostream>
#include <vector>

#include "pmachine.hpp"

using namespace hermetic;

int main(int argc, char** argv) {
  Machine m;
  std::string which = argc > 1 ? argv[1] : "aload";
  if (which == "aload") {
    std::vector<Instr> code = {{Op::LIT, INT64_MAX, 0},
                               {Op::STO, 100, 0},
                               {Op::LIT, 100, 0},
                               {Op::LIT, 5000, 0},
                               {Op::ALOAD, 0, 0},
                               {Op::PRINT, 0, 0},
                               {Op::HALT, 0, 0}};
    Outcome o = m.run(code);
    std::cout << "ALOAD probe: ok=" << o.ok << " fail=" << fail_name(o.fail);
    if (o.ok && !o.output.empty()) std::cout << " output=" << o.output[0];
    std::cout << "\n";
    return 0;
  }
  std::vector<Instr> code = {{Op::LIT, INT64_MAX, 0},
                             {Op::STO, 100, 0},
                             {Op::LIT, 100, 0},
                             {Op::LIT, 5000, 0},
                             {Op::LIT, 7, 0},
                             {Op::ASTORE, 0, 0},
                             {Op::HALT, 0, 0}};
  Outcome o = m.run(code);
  std::cout << "ASTORE probe: ok=" << o.ok << " fail=" << fail_name(o.fail) << "\n";
  return 0;
}
