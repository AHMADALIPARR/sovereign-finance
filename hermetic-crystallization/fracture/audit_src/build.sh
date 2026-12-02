#!/bin/sh
# Hermetic Crystallization — build and self-test.
# g++ 13.3.0, C++17, standard library only. No Python anywhere in this build.
set -e
cd "$(dirname "$0")"
g++ -std=c++17 -O2 -Wall -Wextra -Werror -Isrc src/main.cpp -o hermetic
./hermetic selftest
