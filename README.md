# KipuBank V2

A production-ready, multi-token banking smart contract with Chainlink integration and comprehensive access control.

[![ETH Kipu](https://img.shields.io/badge/ETH%20Kipu-Ethereum%20Developer%20Pack-blue)](https://ethkipu.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.26-363636?logo=solidity)](https://soliditylang.org/)

> **Note**: This project was developed for educational and study purposes as part of the **Ethereum Developer Pack with ETH Kipu**. While the contract implements production-ready patterns and security measures, it is designed to help developers learn smart contract development best practices. The project is scalable and contributions are welcome!

## Overview

KipuBank V2 is an upgraded banking contract that enables users to deposit and withdraw both native ETH and ERC20 tokens. The contract features real-time USD valuation using Chainlink price feeds, configurable deposit caps, and enhanced security measures following the Checks-Effects-Interactions pattern.

### Key Features

- **Multi-Token Support**: Deposit and withdraw ETH and multiple ERC20 tokens
- **Real-Time USD Valuation**: Chainlink price feed integration for accurate ETH/USD conversion
- **Bank Cap System**: Configurable maximum total value in USD to manage risk
- **Withdrawal Limits**: Configurable per-transaction limits for enhanced security
- **Access Control**: Owner-only administrative functions using OpenZeppelin's Ownable
- **Safe Token Handling**: SafeERC20 implementation to prevent token loss
- **Event Logging**: Comprehensive event emissions for transaction tracking
- **Backward Compatibility**: Legacy functions maintained for existing integrations

## Technical Specifications

- **Solidity Version**: 0.8.26
- **License**: MIT
- **Dependencies**:
  - OpenZeppelin Contracts (Ownable, IERC20, SafeERC20, IERC20Metadata)
  - Chainlink Contracts (AggregatorV3Interface)

### Architecture

The contract uses a vault mapping structure: `user => token => balance`, allowing each user to maintain balances across multiple supported tokens.

## Contract Features

### Deposit Operations

- **ETH Deposits**: Deposit native Ethereum
- **ERC20 Deposits**: Deposit supported ERC20 tokens (USDC by default)
- **USD Tracking**: All deposits are tracked in USD equivalent value

### Withdrawal Operations

- **ETH Withdrawals**: Withdraw native Ethereum with per-transaction limits
- **ERC20 Withdrawals**: Withdraw supported ERC20 tokens
- **Balance Verification**: Automatic balance checking before processing

### Administrative Functions

- **Add Tokens**: Owner can add support for new ERC20 tokens
- **Remove Tokens**: Owner can remove support for ERC20 tokens
- **View Functions**: Multiple view functions for balance and status queries

## Deployment Instructions

### Prerequisites

1. Node.js and npm installed
2. Hardhat or Truffle development environment (optional)
3. MetaMask wallet with testnet funds
4. Remix IDE access (for browser-based deployment)

### Constructor Parameters

The contract requires three parameters during deployment:

```solidity
constructor(
    uint256 _usdBankCap,      // Maximum total value in USD (e.g., 1000000 for $1M)
    address _ethUsdPriceFeed,  // Chainlink ETH/USD price feed address
    address _usdcToken         // USDC token contract address
)
```

### Testnet Price Feed Addresses

**Sepolia Testnet**:
- ETH/USD: `0x694AA1769357215DE4FAC081bf1f309aDC325306`
- USDC: `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` (mock)

**Arbitrum Sepolia**:
- ETH/USD: `0xd30e2101a97dcbAeBCBC04F14C3f624E67A35165`

## Deployment Using Remix Ethereum

### Step 1: Setup

1. Navigate to [Remix IDE](https://remix.ethereum.org)
2. Create a new file named `KipuBankV2.sol`
3. Copy the entire contract code into the file

### Step 2: Install Dependencies

1. In the File Explorer, create a new folder structure:
   ```
   contracts/
   └── KipuBankV2.sol
   ```
2. Remix will automatically handle OpenZeppelin and Chainlink imports

### Step 3: Compile

1. Click on the "Solidity Compiler" tab (left sidebar)
2. Select compiler version `0.8.26`
3. Enable optimization (200 runs recommended)
4. Click "Compile KipuBankV2.sol"
5. Verify there are no compilation errors

### Step 4: Deploy

1. Click on the "Deploy & Run Transactions" tab
2. Select "Injected Provider - MetaMask" as the environment
3. Connect your MetaMask wallet to the desired testnet
4. Select "KipuBankV2" from the contract dropdown
5. Fill in the constructor parameters:
   - `_USDBBANKCAP`: e.g., `1000000000000` (1M USDC, 6 decimals)
   - `_ETHUSDPRICEFEED`: Chainlink price feed address for your network
   - `_USDCTOKEN`: USDC token address for your network
6. Click "Deploy"
7. Confirm the transaction in MetaMask
8. Wait for deployment confirmation

### Step 5: Verify Deployment

1. Copy the deployed contract address from the Remix console
2. Verify the contract on the testnet block explorer (optional but recommended)
3. Test basic functions like `getETHPrice()` to ensure proper setup

## Interacting with the Contract

### Using Remix IDE

#### 1. Deposit ETH

```solidity
// Method 1: Using depositETH()
1. Expand the deployed contract instance
2. Find "depositETH" function
3. Enter ETH amount in the "VALUE" field (e.g., 0.1 ETH)
4. Click "depositETH"
5. Confirm transaction in MetaMask

// Method 2: Using legacy deposit()
1. Enter ETH amount in the "VALUE" field
2. Click "deposit"
3. Confirm transaction
```

#### 2. Deposit ERC20 Tokens

```solidity
// First, approve the contract to spend your tokens
1. Navigate to the ERC20 token contract
2. Call approve(kipuBankAddress, amount)
3. Confirm approval transaction

// Then deposit
1. Go back to KipuBank contract
2. Find "depositToken" function
3. Enter parameters:
   - token: ERC20 token address
   - amount: amount to deposit (with proper decimals)
4. Click "depositToken"
5. Confirm transaction
```

#### 3. Check Balance

```solidity
// Check balance for a specific token
1. Find "getUserBalance" function
2. Enter parameters:
   - user: user's wallet address
   - token: token address (use 0x0000000000000000000000000000000000000000 for ETH)
3. Click "call"
4. View returned balance

// Check total balance in USD
1. Find "getUserTotalBalanceInUSD" function
2. Enter user's wallet address
3. Click "call"
4. View total balance in USD (6 decimals)
```

#### 4. Withdraw Tokens

```solidity
// Withdraw ETH
1. Find "withdrawToken" function
2. Enter parameters:
   - token: 0x0000000000000000000000000000000000000000 (for ETH)
   - amount: amount to withdraw (max 0.01 ETH per transaction)
3. Click "withdrawToken"
4. Confirm transaction

// Withdraw ERC20
1. Find "withdrawToken" function
2. Enter parameters:
   - token: ERC20 token address
   - amount: amount to withdraw
3. Click "withdrawToken"
4. Confirm transaction
```

#### 5. Administrative Functions (Owner Only)

```solidity
// Add a new supported token
1. Find "addSupportedToken" function
2. Enter token address
3. Click "transact"
4. Confirm transaction

// Remove a supported token
1. Find "removeSupportedToken" function
2. Enter token address
3. Click "transact"
4. Confirm transaction
```

### Using Web3.js / Ethers.js

```javascript
// Example using Ethers.js
const { ethers } = require("ethers");

// Connect to contract
const provider = new ethers.providers.Web3Provider(window.ethereum);
const signer = provider.getSigner();
const kipuBank = new ethers.Contract(contractAddress, abi, signer);

// Deposit ETH
await kipuBank.depositETH({ value: ethers.utils.parseEther("0.1") });

// Deposit ERC20
const token = new ethers.Contract(tokenAddress, erc20Abi, signer);
await token.approve(contractAddress, amount);
await kipuBank.depositToken(tokenAddress, amount);

// Check balance
const balance = await kipuBank.getUserBalance(userAddress, tokenAddress);

// Withdraw
await kipuBank.withdrawToken(tokenAddress, amount);
```

## Important Constants

- `AMOUNT_PER_WITHDRAW`: 0.01 ETH (maximum ETH withdrawal per transaction)
- `USDC_DECIMALS`: 6
- `ETH_DECIMALS`: 18

## Security Considerations

1. **Withdrawal Limits**: ETH withdrawals are limited to 0.01 ETH per transaction
2. **Bank Cap**: Total deposits are capped at the configured USD limit
3. **Access Control**: Administrative functions restricted to contract owner
4. **Reentrancy Protection**: Follows Checks-Effects-Interactions pattern
5. **Safe Transfers**: Uses OpenZeppelin's SafeERC20 for token operations

## Events

The contract emits the following events:

- `KipuBankV2_Deposited(address user, address token, uint256 amount, uint256 usdValue)`
- `KipuBankV2_Withdrawn(address user, address token, uint256 amount, uint256 usdValue)`
- `KipuBankV2_TokenAdded(address token, uint8 decimals)`
- `KipuBankV2_TokenRemoved(address token)`

## Error Handling

The contract includes custom errors for gas efficiency:

- `KipuBankV2_BankCapReached`
- `KipuBankV2_AmountExceedBalance`
- `KipuBankV2_TransferFailed`
- `KipuBankV2_InvalidToken`
- `KipuBankV2_InvalidAmount`
- `KipuBankV2_PriceFeedError`
- `KipuBankV2_WithdrawalLimitExceeded`
- `KipuBankV2_TokenAlreadySupported`
- `KipuBankV2_CannotRemoveNativeToken`


## Deployed Contract Addresses

### Testnet
- **Network**: Sepolia Testnet
- **Address**: 0xf6F314d70CEfC9cb89D6F79cF4AC961E8C7Be1AB
- **Explorer**: https://sepolia.etherscan.io/address/0xf6F314d70CEfC9cb89D6F79cF4AC961E8C7Be1AB



## Testing

### Recommended Test Cases

1. Deposit ETH and verify balance
2. Deposit ERC20 tokens and verify balance
3. Withdraw within limits and verify balance update
4. Attempt withdrawal exceeding balance (should fail)
5. Attempt withdrawal exceeding limit (should fail)
6. Verify USD conversion accuracy
7. Test bank cap limit
8. Test administrative functions (owner only)

## License

This project is licensed under the MIT License.

## Author

Magaiaia

## About ETH Kipu

This project is part of the **Ethereum Developer Pack with ETH Kipu**, an educational initiative designed to help developers master Ethereum smart contract development through hands-on projects and real-world implementations.

### Learning Objectives

Through this project, developers will learn:
- Multi-token banking system architecture
- Chainlink oracle integration for price feeds
- OpenZeppelin security patterns and best practices
- Access control and ownership management
- Safe ERC20 token handling
- Event-driven architecture
- Gas optimization techniques
- Solidity 0.8.x features and improvements

## Contributing

**Contributions are welcome and encouraged!** This is an educational project that can be scaled and improved. Whether you're a beginner or an experienced developer, your contributions help make this a better learning resource for everyone.

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Contribution Ideas

- Add support for additional price feeds (BTC/USD, other tokens)
- Implement interest-bearing deposits
- Add time-locked deposits/withdrawals
- Create comprehensive test suites
- Improve gas efficiency
- Add more administrative features
- Enhance documentation
- Create integration examples
- Build a frontend interface
- Add support for more DeFi protocols

### Code of Conduct

Please be respectful and constructive in all interactions. This is a learning environment, and questions at all levels are welcome.

## Support

For issues and questions, please open an issue on the project repository.

### Learning Resources

- [ETH Kipu Ethereum Developer Pack](https://ethkipu.com)
- [Solidity Documentation](https://docs.soliditylang.org)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts)
- [Chainlink Documentation](https://docs.chain.link)

---

**Disclaimer**: This smart contract was developed for educational and study purposes as part of the ETH Kipu Ethereum Developer Pack. While it implements production-ready patterns and security measures, always perform thorough testing and professional auditing before deploying to mainnet with real funds. Use at your own risk.

**Educational Use**: Feel free to use this project as a learning resource, reference, or foundation for your own projects. Feedback and contributions help improve the learning experience for everyone in the community!