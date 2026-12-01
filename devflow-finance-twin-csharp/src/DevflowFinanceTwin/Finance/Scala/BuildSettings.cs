// Port of finance/scala/build.sbt (build constants only)
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// DEED-089: Sovereign Treasury Engine — SBT Build Configuration
namespace DevflowFinanceTwin.Finance.Scala
{
    public static class BuildSettings
    {
        public const string Name = "devflow-finance-twin-scala";
        public const string Version = "1.0.0";
        public const string ScalaVersion = "3.3.1";
        public const string ZioVersion = "2.1.1";
        public static readonly string[] LibraryDependencies =
        {
            "dev.zio:zio:2.1.1",
            "dev.zio:zio-streams:2.1.1"
        };
        public static readonly string[] ScalacOptions =
        {
            "-deprecation", "-feature", "-unchecked", "-Xlint:unused"
        };
        public const string UnmanagedResourceDirectory = "data";
    }
}
