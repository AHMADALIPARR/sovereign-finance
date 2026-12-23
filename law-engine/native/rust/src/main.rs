//! CLI adapter over the original CARTO Nemotron FSM.
//!
//! All state/transition logic lives in the upstream
//! `law-engine/carto/runtime/nemotron-fsm.rs`, included verbatim by
//! `../fsm.rs`. This file only parses event lines, calls
//! `NemotronFabric::handle` directly, and prints the state before and
//! after each event. There is no alternate transition table here: an
//! out-of-order event is rejected by `handle` itself.
//!
//! Usage (event lines on stdin, one per line, `<Event> <arg>`):
//!
//! ```text
//! printf '%s\n' \
//!   'AttachEngine nemotron_reasoner' \
//!   'AuditCase case-001' \
//!   'SummonKernel carto_kernel' \
//!   'SpawnMetaLawyer corporate_builder' \
//!   'SealReceipt receipt-001' \
//!   | cargo run --quiet
//! ```
//!
//! Blank lines and lines starting with `#` are skipped. State is kept
//! in one `NemotronFabric` across the whole input. Exit codes:
//! 0 = every event accepted, 1 = `handle` rejected a transition,
//! 2 = malformed input line / unknown event name.

#[path = "../fsm.rs"]
mod fsm;

use fsm::{FabricEvent, NemotronFabric};
use std::io::{self, BufRead};
use std::process::ExitCode;

/// `FabricEvent` payloads are `&'static str` in the original source,
/// so a CLI argument is leaked to `'static`. The process is
/// short-lived and the number of event lines is bounded by the input,
/// so this is the smallest adapter that calls `handle` unchanged.
fn leak(s: &str) -> &'static str {
    Box::leak(s.to_owned().into_boxed_str())
}

fn parse_event(name: &str, arg: &'static str) -> Option<FabricEvent> {
    match name {
        "AttachEngine" => Some(FabricEvent::AttachEngine(arg)),
        "AuditCase" => Some(FabricEvent::AuditCase(arg)),
        "SummonKernel" => Some(FabricEvent::SummonKernel(arg)),
        "SpawnMetaLawyer" => Some(FabricEvent::SpawnMetaLawyer(arg)),
        "SealReceipt" => Some(FabricEvent::SealReceipt(arg)),
        _ => None,
    }
}

fn run() -> ExitCode {
    let mut fabric = NemotronFabric::new();
    let stdin = io::stdin();
    for line in stdin.lock().lines() {
        let line = match line {
            Ok(line) => line,
            Err(err) => {
                eprintln!("error: reading stdin: {err}");
                return ExitCode::from(2);
            }
        };
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let (name, arg) = match line.split_once(char::is_whitespace) {
            Some((name, arg)) if !arg.trim().is_empty() => (name, arg.trim()),
            _ => {
                eprintln!("error: expected '<Event> <arg>', got: {line:?}");
                return ExitCode::from(2);
            }
        };
        let event = match parse_event(name, leak(arg)) {
            Some(event) => event,
            None => {
                eprintln!("error: unknown event: {name:?}");
                return ExitCode::from(2);
            }
        };
        let before = fabric.state;
        match fabric.handle(event) {
            Ok(after) => {
                println!("before={before:?} event={name} arg={arg} after={after:?}");
            }
            Err(err) => {
                eprintln!("before={before:?} event={name} arg={arg} rejected: {err}");
                return ExitCode::from(1);
            }
        }
    }
    println!("final={:?}", fabric.state);
    for entry in &fabric.log.entries {
        println!("log: {entry}");
    }
    ExitCode::SUCCESS
}

fn main() -> ExitCode {
    if std::env::args().nth(1).is_some() {
        eprintln!("usage: carto-nemotron-fsm-adapter < event-lines");
        eprintln!("event lines: AttachEngine|AuditCase|SummonKernel|SpawnMetaLawyer|SealReceipt <arg>");
        return ExitCode::from(2);
    }
    run()
}

#[cfg(test)]
mod tests {
    use super::fsm::{FabricEvent, FabricState, NemotronFabric};

    #[test]
    fn full_sequence_reaches_worm_sealed() {
        let mut fabric = NemotronFabric::new();
        assert_eq!(fabric.state, FabricState::Idle);
        assert_eq!(
            fabric.handle(FabricEvent::AttachEngine("nemotron_reasoner")),
            Ok(FabricState::EnginesAttached)
        );
        assert_eq!(
            fabric.handle(FabricEvent::AuditCase("case-001")),
            Ok(FabricState::AuditReady)
        );
        assert_eq!(
            fabric.handle(FabricEvent::SummonKernel("carto_kernel")),
            Ok(FabricState::SummonsOpen)
        );
        assert_eq!(
            fabric.handle(FabricEvent::SpawnMetaLawyer("corporate_builder")),
            Ok(FabricState::MetaLawyerActive)
        );
        assert_eq!(
            fabric.handle(FabricEvent::SealReceipt("receipt-001")),
            Ok(FabricState::WormSealed)
        );
        assert_eq!(fabric.log.entries.len(), 5);
    }

    #[test]
    fn out_of_order_event_is_rejected_by_handle() {
        let mut fabric = NemotronFabric::new();
        // SealReceipt from Idle: rejected by the original handle().
        assert!(fabric.handle(FabricEvent::SealReceipt("receipt-001")).is_err());
        assert_eq!(fabric.state, FabricState::Idle);
        // SpawnMetaLawyer before attach/audit/summon: also rejected.
        assert!(fabric
            .handle(FabricEvent::SpawnMetaLawyer("corporate_builder"))
            .is_err());
        assert_eq!(fabric.state, FabricState::Idle);
    }
}
