# 💰 Debt Swap Marketplace

> 🤝 A P2P smart contract for trading debts and IOUs on Stacks blockchain

## 📋 Overview

The Debt Swap Marketplace transforms informal lending into a transparent, tokenized market. Users can create, trade, and settle debts in a decentralized environment, turning IOUs into tradeable assets.

## ✨ Features

- 📝 **Create Debts**: Issue IOUs with amount, description, and due date
- 🏪 **Marketplace Trading**: List debts for sale at custom prices  
- 💸 **Buy/Sell Debts**: Transfer debt ownership through STX payments
- ✅ **Debt Settlement**: Debtors can settle directly to current creditor
- 💵 **Platform Fees**: Configurable fee structure (2.5% default)
- 👤 **User Management**: Track all debts per user

## 🚀 Usage

### Creating a Debt

```clarity
(contract-call? .debt-swap-marketplace create-debt 
    'SP2...<debtor-address>
    u1000000  ; 1 STX in microSTX
    "Payment for services" 
    u1672531200) ; Unix timestamp
```

### Listing for Sale

```clarity
(contract-call? .debt-swap-marketplace list-debt-for-sale 
    u1        ; debt ID
    u800000)  ; 0.8 STX sale price
```

### Buying a Debt

```clarity
(contract-call? .debt-swap-marketplace buy-debt u1)
```

### Settling a Debt

```clarity
(contract-call? .debt-swap-marketplace settle-debt u1)
```

## 🔍 Read-Only Functions

- `get-debt`: Get debt details by ID
- `get-debt-owner`: Get current debt owner
- `get-user-debts`: Get all debts owned by a user
- `get-marketplace-listing`: Get marketplace listing details
- `get-platform-fee-rate`: Get current platform fee rate
- `get-debt-counter`: Get total debts created

## 💡 How It Works

1. **🎯 Create**: Creditor creates debt specifying debtor, amount, and terms
2. **📈 List**: Debt owner lists debt for sale at desired price
3. **🛒 Trade**: Buyers purchase debt ownership through STX transfer
4. **💰 Settle**: Original debtor pays current debt owner to settle

## 🏗️ Development

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## 📊 Contract Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Fee Structure**: 2.5% platform fee on trades
- **Max Debts per User**: 100
- **Description Length**: 256 characters max

## 🛡️ Security Features

- ✅ Owner-only debt management
- ✅ Settlement validation
- ✅ Amount and date validation  
- ✅ Duplicate prevention
- ✅ Unauthorized access protection

## 📄 License

MIT License - Feel free to use and modify! 🎉
