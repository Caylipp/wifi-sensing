#!/bin/sh
# Unit-Tests der gemeinsamen Logik (shared/Sensing.swift), ohne Xcode/XCTest.
set -eu
cd "$(dirname "$0")"
T=$(mktemp -d)
swiftc -o "$T/tests" Sensing.swift Tests/main.swift
"$T/tests"; rc=$?; rm -rf "$T"; exit $rc
