// Hermetic Crystallization — unified debt architecture.
// One ledger format for every liability system: Technical, Proof,
// Feature, Verification, Mock Feature, Fabrication Temporal Strain,
// Process Drift, Tool Availability, Resolver Equivalence, Post-Quantum
// Integrity, and Fabrication Confirmation Debt (FCD-001..FCD-016).
// Historical entries and identifiers are preserved by reference; no
// positive feature valuation cancels an unresolved mandatory liability.
// A liability is CLOSED only with evidence naming the discharging check.
#pragma once

#include <fstream>
#include <string>

#include "common.hpp"

namespace hermetic {

struct Liability {
  std::string id;         // e.g. FCD-005, TOOL-001, PQD-001
  std::string cls;        // liability class, e.g. Fabrication Confirmation Debt
  std::string title;      // one line, ASCII, no quotes
  std::string evidence;   // where the evidence lives: file, hash, command
  std::string status;     // OPEN or CLOSED
};

inline std::string json_escape(const std::string& s) {
  std::string out;
  for (char c : s) {
    if (c == '\\') out += "\\\\";
    else if (c == '"') out += "\\\"";
    else if (c == '\n') out += "\\n";
    else if (static_cast<unsigned char>(c) < 0x20) out += "?";
    else out += c;
  }
  return out;
}

class Ledger {
 public:
  explicit Ledger(const std::string& path) : path_(path) {}
  void append(const Liability& l) {
    std::ofstream out(path_, std::ios::app);
    if (!out) throw Error("ledger: cannot append to '" + path_ + "'");
    out << "{\"id\":\"" << json_escape(l.id) << "\",\"class\":\"" << json_escape(l.cls)
        << "\",\"title\":\"" << json_escape(l.title) << "\",\"evidence\":\""
        << json_escape(l.evidence) << "\",\"status\":\"" << json_escape(l.status) << "\"}\n";
  }
  const std::string& path() const { return path_; }

 private:
  std::string path_;
};

}  // namespace hermetic
