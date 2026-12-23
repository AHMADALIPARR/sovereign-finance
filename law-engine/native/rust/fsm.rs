// Verbatim inclusion of the original CARTO Nemotron FSM.
//
// This file sits at law-engine/native/rust/fsm.rs, so the path below
// resolves as:
//   law-engine/native/rust/  +  ../../carto/runtime/nemotron-fsm.rs
//   = law-engine/carto/runtime/nemotron-fsm.rs
// (From src/main.rs the equivalent path would need one more "../".)
// Keeping the include! here, one level above src/, is what makes the
// ../../carto/... form correct.
//
// Nothing is copied or reimplemented: FabricState, FabricEvent,
// FabricLog and NemotronFabric::handle are exactly the upstream
// definitions (carto upstream c5d9c1d).
include!("../../carto/runtime/nemotron-fsm.rs");
