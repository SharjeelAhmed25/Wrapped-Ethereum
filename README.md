# Wrapped Ethereum – Solidity Assignment

**Technologies Used:** Solidity, Foundry (Forge), forge-std

## Project Description

This project implements Wrapped Ether (WETH), an ERC20 token backed 1:1 by native ETH, built from scratch in Solidity without any external libraries such as OpenZeppelin. Users deposit ETH through the payable `deposit()` function (or by simply sending ETH to the contract, which triggers `receive()`/`fallback()`) and receive an equal amount of WETH. Calling `withdraw(amount)` burns the caller's WETH and returns the same amount of ETH. Because every WETH in circulation is backed by ETH held in the contract, `totalSupply` always equals the contract's ETH balance.

## Key Features

- ERC20 token: name `Wrapped Ether`, symbol `WETH`, 18 decimals
- `deposit()` payable mints WETH 1:1 with the ETH sent
- `withdraw(amount)` burns WETH and sends the same amount of ETH back (checks-effects-interactions pattern)
- `receive()` and `fallback()` both route plain ETH transfers into `deposit()`
- Full ERC20 interface: `transfer`, `approve`, `transferFrom`, `allowance`, `balanceOf`, `totalSupply`
- Events: `Deposit`, `Withdrawal`, `Transfer`, `Approval`
- Custom errors for zero amounts, insufficient balance/allowance, zero-address transfers, and failed ETH transfers
- Infinite (`type(uint256).max`) allowance is not decremented on `transferFrom`, matching common ERC20 behaviour
- Fuzz test proving the invariant `totalSupply == contract ETH balance`

## Project Structure

```
wrapped-ethereum-assignment/
├── foundry.toml
├── src/
│   └── WETH.sol          # Wrapped Ether ERC20 contract
├── test/
│   └── WETH.t.sol        # Foundry test suite (14 tests)
└── script/
    └── Deploy.s.sol      # Deployment script
```

## Testing

Tested with Foundry. All 14 tests passed, covering token metadata, 1:1 deposit minting and its events, zero-amount deposit/withdraw reverts, deposits via `receive()` and `fallback()`, withdrawal burning WETH and returning ETH, over-withdrawal reverts, transfers (including insufficient-balance and zero-address reverts), approve/`transferFrom` allowance handling and its revert case, and a fuzz test asserting `totalSupply` is always backed 1:1 by the contract's ETH balance.

## How to Run

```bash
forge install foundry-rs/forge-std
forge test -vv
```

Deploy to a local Anvil node:

```bash
anvil
forge script script/Deploy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --private-key <anvil-private-key>
```
