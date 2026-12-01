<!--
SPDX-License-Identifier: AGPL-3.0-only OR LicenseRef-SnapKitty-Opaque-1.0
Copyright (C) 2026 Ahmad Ali Parr / SnapKitty Research Lab
-->

# excluded/finance-csharp

These two files are copied byte-for-byte from
`SNAPKITTYWEST/devflow-finance-twin` paths `finance/csharp/LedgerGateway.cs` and
`finance/csharp/RtpRailAdapter.cs`. They are not included in the compiled
projects.

`RtpRailAdapter.cs` references types that do not exist in the source tree
(`IPaymentRailAdapter`, `ICobolGateway`, `RailSubmissionRequest`,
`SubmissionResult`, `SubmissionAck`, `RailNotification`,
`LedgerCommandRecord`, `CobolGateway`, `IbmInvoker`) and has no `using`
directives. Those types were not invented here, so the file cannot be compiled
as-is.

`LedgerGateway.cs` is self-contained and could compile on its own, but both
files are kept together in this excluded folder as they appear in the source
repository, without a `.csproj`.
