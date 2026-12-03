#!/usr/bin/env perl
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
#
# Thin runner for the QCExact self-test suite.
# Executes the built-in exact arithmetic / gate / circuit / Born / stabilizer checks.
#
# Usage:
#   perl run_qcexact_selftest.pl
#
# Exit code is the Test::More result (0 = all pass).

use strict;
use warnings;
use FindBin;
use lib $FindBin::Bin;

# Load and run the self-test directly.
require './QCExact.pm';

@ARGV = ('--self-test');
QCExact::main();
