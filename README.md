# role-registry

Eight role flags per account, one admin to flip them. Written for the nginx log
pipeline where shippers, rotators and auditors each need a separate bit.

## Behaviour

- roles are bit positions 0..7 in a uint256 mask, so one SLOAD answers what an account can do
- `grant(role, account)` and `revoke(role, account)` are admin only and revert on no-op changes
- `grantMany` sets several bits for one account, one `RoleGranted` per bit
- `grantToMany` sets one bit across a fleet of accounts
- `holderCount` tracks accounts with a non-zero mask so dashboards skip log scans
- reads: `hasRole`, `hasAll`, `hasAny`, `flagsOf`, `roleName`
- custom errors everywhere, no revert strings, no imports, pragma ^0.8.20

## Usage

    solc --bin --abi -o build src/RoleRegistry.sol

Deploy with the admin address, then flip bits:

    registry.grant(1, shipper)      # shipper may push log batches
    registry.revoke(1, shipper)     # push access gone, other bits stay
    registry.flagsOf(shipper)       # 0

## Caveats

- admin is a single address, move it with `setAdmin` before rotating keys
- no self-service grants, the contract has no idea who deserves a bit
- batch helpers are O(n) in the input, keep role arrays under a dozen entries
- flags are not enumerable per role, `holderCount` is the only aggregate

## Checks

    ./scripts/compile.sh

Compiles with `--bin --abi` and leaves artifacts in `build/`.
