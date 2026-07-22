# Gas notes

Rough numbers from a local solc run with the optimizer on, 200 runs. Shape,
not truth.

## Writes

- `grant` on a fresh account: about 44k, one zero-to-nonzero slot plus the holder bump
- `grant` on an account that already holds a bit: about 29k, warm slot, no count change
- `revoke` down to an empty mask: about 34k, slot cleared and holderCount decremented
- `revoke` leaving other bits set: about 29k
- `grantMany` with three roles: about 62k, roughly 22k per extra bit

## Reads

- `hasRole`: one SLOAD, about 2.1k cold
- `hasAll`: one SLOAD plus a loop over the caller supplied array
- `flagsOf`: cheapest way to render a whole permission panel off-chain

## Habits

- batch related bits in one `grantMany` instead of three `grant` calls
- keep role arrays short, the loops are unbounded by design
- read `flagsOf` once and decode client side instead of N `hasRole` calls
