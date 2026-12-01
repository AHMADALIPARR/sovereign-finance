# HERMETIC-Ω (hermetic-array) · flake.nix
# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# License-ID: SL-AGPL3-001 | Covenant-Version: 1.0
# Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
# Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms (LICENSE-SOVEREIGN-LEVIATHAN).
# Hark, though this node be but a spark,
# Its covenant endureth through the dark.

# HERMETIC ARRAY Ω (HAΩ)
# Copyright (C) 2026 AHMAD ALI PARR
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

# Hermetic build and test of HERMETIC-Ω with Nix (additions only).
#
#   nix flake check -L        build with GCC 14, Clang and CompCert 3.18 and run
#                             every C, BQN and .hao test (CBQN as the reference)
#   nix build                 hao, hao-bqn and hao-lang built with GCC 14
#   nix build .#compcert      the same programs built with CompCert
#   nix run . -- file.hao     run a HAΩ program
#   nix develop               a shell with the pinned toolchains
#
# Every tool comes from the nixpkgs revision locked in flake.lock. CompCert is
# under the INRIA non-commercial licence, which nixpkgs marks unfree, so it is
# allowed here by name only and built from source. The Agda files in proofs/
# do not type-check (README §9), so Agda is not part of the checks.
{
  description = "HERMETIC-Ω (HAΩ): C11 array engine, BQN-family interpreter and the HAΩ language";

  inputs.nixpkgs.url = "https://github.com/NixOS/nixpkgs/archive/e713fda5ec9fad59317d86214b1ee646a11896ea.tar.gz";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: lib.getName pkg == "compcert";
      };
      src = lib.cleanSource self;

      # One derivation per compiler: build with Makefile.hao (which includes
      # Makefile.ext), optionally run the full test suite, install the programs.
      hermetic = { name, cc, compiler, runChecks ? false, extraFlags ? [ ] }:
        pkgs.stdenv.mkDerivation {
          pname = "hermetic-array-${name}";
          version = "1.0.0";
          inherit src;
          nativeBuildInputs = [ compiler ] ++ lib.optional runChecks pkgs.cbqn;
          dontConfigure = true;
          # ccomp preprocesses with cpp but is not GCC, so glibc warns about the
          # _FORTIFY_SOURCE that the Nix hardening wrapper adds; leave it out for CompCert.
          hardeningDisable = lib.optional (compiler == compcert) "fortify";
          buildPhase = ''
            runHook preBuild
            make -j"$NIX_BUILD_CORES" -f Makefile.hao CC=${cc} ${lib.escapeShellArgs extraFlags} hao-all
            runHook postBuild
          '';
          doCheck = runChecks;
          checkPhase = ''
            runHook preCheck
            # Makefile.ext check (C tests, BQN tests) and the .hao tests; CBQN is the reference
            make -f Makefile.hao CC=${cc} ${lib.escapeShellArgs extraFlags} CBQN=${pkgs.cbqn}/bin/BQN check
            runHook postCheck
          '';
          installPhase = ''
            runHook preInstall
            mkdir -p $out/bin
            install -m755 bin-${baseNameOf cc}/hao bin-${baseNameOf cc}/hao-bqn bin-${baseNameOf cc}/hao-lang $out/bin/
            runHook postInstall
          '';
          meta.mainProgram = "hao-lang";
        };

      gcc14 = pkgs.gcc14;
      clang = pkgs.clang;
      compcert = pkgs.compcert;
    in
    {
      packages.${system} = {
        default = hermetic { name = "gcc"; cc = "${gcc14}/bin/gcc"; compiler = gcc14; };
        compcert = hermetic { name = "compcert"; cc = "${compcert}/bin/ccomp"; compiler = compcert; };
      };

      apps.${system}.default = {
        type = "app";
        program = "${self.packages.${system}.default}/bin/hao-lang";
        meta.description = "Run HAΩ (.hao) programs";
      };

      checks.${system} = {
        gcc = hermetic { name = "gcc-check"; cc = "${gcc14}/bin/gcc"; compiler = gcc14; runChecks = true; };
        clang = hermetic { name = "clang-check"; cc = "${clang}/bin/clang"; compiler = clang; runChecks = true; };
        compcert = hermetic { name = "compcert-check"; cc = "${compcert}/bin/ccomp"; compiler = compcert; runChecks = true; };
        sanitizers = hermetic {
          name = "asan-check";
          cc = "${gcc14}/bin/gcc";
          compiler = gcc14;
          runChecks = true;
          extraFlags = [
            "CFLAGS=-std=c11 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer -D_POSIX_C_SOURCE=200809L -I src"
            "LDFLAGS=-lm -fsanitize=address,undefined"
          ];
        };
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = [ gcc14 clang compcert pkgs.cbqn pkgs.gnumake ];
      };
    };
}
