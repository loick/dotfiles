#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
jq_path=$(command -v jq) || { echo "Install jq before enabling the T3 Git filter." >&2; exit 1; }

# Use the absolute path so Git clients without Homebrew on PATH work too.
git config --local filter.t3-json.clean "\"$jq_path\" -S -s 'if length == 1 then .[0] else error(\"Expected one JSON document\") end'"
git config --local filter.t3-json.smudge cat
git config --local filter.t3-json.required true
