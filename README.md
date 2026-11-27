![Solidity Build](https://github.com/artablok/arta-contracts/actions/workflows/solidity.yml/badge.svg)
# Arta Blockchain — Smart Contracts

Official smart contract repository of the Arta Blockchain ecosystem.

This repository contains reference implementations of the ART20 token standard and core ecosystem tokens.

---

## Overview

Arta Blockchain is a modular blockchain infrastructure project focused on building interoperable digital asset systems and cross-chain financial infrastructure.

The ecosystem includes experimental token deployments and infrastructure components designed for digital asset interoperability.

---

## Token Standard

### ART20

ART20 is an experimental token standard designed for modular digital assets and ecosystem infrastructure.

Key features:

• ERC20 compatibility  
• modular token architecture  
• infrastructure-level token deployment  
• ecosystem interoperability  

---

## Smart Contracts

The repository currently includes:

• **TINERTIA.sol** — core ecosystem token  
• **USDTa.sol** — experimental digital asset  
• **USDCa.sol** — experimental digital asset  
• **ART20.sol** — ART20 infrastructure token standard (`interfaces/IART20.sol`, `libraries/Math.sol`)  
• **ValidatorStaking.sol** — validator staking

---

## Repository Structure

```
contracts/        ART20.sol, TINERTIA.sol, USDTa.sol, USDCa.sol
ValidatorStaking.sol
interfaces/       IART20.sol
libraries/        Math.sol
docs/             ART20.md
```

---

## Documentation

- [CHANGELOG.md](./CHANGELOG.md) — release notes
- [VALIDATOR_ARCHITECTURE.md](./VALIDATOR_ARCHITECTURE.md) — validator staking architecture
- [docs/ART20.md](./docs/ART20.md) — ART20 standard documentation
- [CONTRIBUTING.md](./CONTRIBUTING.md) · [SECURITY.md](./SECURITY.md)

---

## Ecosystem

Arta Blockchain infrastructure includes:

• ART20 token standard  
• modular token architecture  
• cross-chain asset infrastructure  
• ecosystem interoperability  

---

## License

MIT License
