import Foundation

struct UORPrismSnapshot: Codable, Equatable {
    let organization: String
    let sdkName: String
    let sdkVersion: String
    let isBeta: Bool
    let headline: String
    let subheadline: String
    let skillPromptLabel: String
    let cliCommand: String
    let cliArguments: [String]
    let stewardship: String
}

let parsedUORPrism = UORPrismSnapshot(
    organization: "UOR Foundation",
    sdkName: "Prism SDK",
    sdkVersion: "v0.4",
    isBeta: true,
    headline: "Your Verifiable Agentic Foundation",
    subheadline: "Build, ship and run AI applications that just work. From edge to cloud, and beyond.",
    skillPromptLabel: "TRY AGENT SKILL",
    cliCommand: "npx prism-code@latest init",
    cliArguments: ["prism-code@latest", "init"],
    stewardship: "Stewarded by an independent 501(c)(3)."
)

// Quick helper to execute or copy the parsed CLI command in Swift
func buildShellInvocation(_ snapshot: UORPrismSnapshot) -> [String] {
    ["/usr/bin/env"] + snapshot.cliCommand.split(separator: " ").map(String.init)
}
