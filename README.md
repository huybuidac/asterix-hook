# Asterix Uniswap V4 Custom Hook

A custom Uniswap V4 hook implementation for collecting treasury fees on token swaps with automated buyback functionality.

## 📋 Overview

This project implements a custom hook for Uniswap V4 that collects treasury fees on all swaps while maintaining a 1% liquidity provider fee. The treasury fees are used for token buybacks and burning mechanisms through the AsterixTreasury contract.

## 🎯 Functional Requirements

### Fee Structure
- **Liquidity Provider (LP) Fee**: 1%
- **Treasury Fee**: 8%
- **Main Treasury Fee**: 1%

### Treasury Functions
- Execute token buybacks with ETH using Universal Router
- Burn collected tokens to DeadHole contract
- Automated fee collection and distribution

## 🛠️ Implementation Details

### LP Fee (1%)
**Implementation**: Pool initialized with native 1% fee tier
- ✅ Gas-efficient solution
- ✅ Standard Uniswap approach
- ✅ Minimal complexity

### Treasury Fees (8% + 1%)
**Implementation Strategy**:
- Custom hook triggers on `afterSwap` and `afterSwapReturnDelta`
- Calculates 8% treasury fee + 1% main treasury fee on each swap
- Transfers fees to designated contracts:
  - 8% to AsterixTreasury contract
  - 1% to Main Treasury contract
- For ETH: fees sent directly to treasury addresses
- For ERC20 tokens: fees sent to DeadHole for burning

## 💰 Fee Collection Model

To ensure predictable user experience, fees are taken from the variable amount of the swap:

### swapExactIn (Fixed Input) 0.1 ETH -> x ASTERIX -> take 9% of x ASTERIX
- User sells a fixed amount of tokens
- **9% total treasury fees** (8% + 1%) are deducted from the output tokens received
- User receives less output than expected

### swapExactOut (Fixed Output) x ETH -> 1 ASTERIX -> take 9% of x ETH
- User buys a fixed amount of tokens
- **9% total treasury fees** (8% + 1%) are added to the input tokens required
- User must supply more input than expected

## 🏗️ Contract Architecture

### AsterixHook.sol
- **Purpose**: Custom Uniswap V4 hook that collects treasury fees on swaps
- **Key Features**:
  - Triggers on `afterSwap` and `afterSwapReturnDelta` hooks
  - Collects 8% treasury fee + 1% main treasury fee
  - Configurable fee rates via `setFees()` function
  - Owner-controlled main treasury address via `setMainTreasury()`
- **Fee Distribution**:
  - ETH fees: sent directly to treasury addresses
  - ERC20 fees: sent to DeadHole for burning

### AsterixTreasury.sol
- **Purpose**: Upgradeable treasury contract for automated token buybacks
- **Key Features**:
  - Executes buybacks using Universal Router
  - Burns tokens by sending them to DeadHole
  - Role-based access control (BUY_BACK_ROLE)
  - Upgradeable via UUPS proxy pattern
- **Buyback Process**:
  - Swaps ETH for ASTERIX tokens
  - Sends tokens directly to DeadHole for burning
  - Uses V4Router with exact input single swap

### DeadHole.sol
- **Purpose**: Simple contract to receive and permanently lock tokens
- **Function**: Acts as a burn address for token destruction
- **Usage**: Receives tokens from treasury buybacks and hook fees
