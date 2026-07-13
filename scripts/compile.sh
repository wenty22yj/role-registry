#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="${root}/build"
solc_bin="${SOLC:-solc}"

if ! command -v "${solc_bin}" >/dev/null 2>&1; then
    echo "solc not found; point SOLC at the compiler binary" >&2
    exit 1
fi

mkdir -p "${out}"
"${solc_bin}" --bin --abi --optimize -o "${out}" "${root}/src/RoleRegistry.sol"
echo "artifacts in ${out}"
