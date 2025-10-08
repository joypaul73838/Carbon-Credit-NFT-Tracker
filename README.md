# 🌱 Carbon Credit NFT Tracker

A blockchain-based carbon credit tracking system that creates unique NFTs for each carbon offset action. Each NFT represents a verified carbon credit with complete metadata and lifecycle tracking.

## 🚀 Features

- 🎯 **Unique NFTs**: One NFT per carbon offset action
- 🔍 **Full Traceability**: Track credits from issuance to retirement
- ✅ **Project Verification**: Only verified projects can issue credits
- 📊 **User Analytics**: Track owned and retired credits per user
- 🔄 **Transfer Support**: Trade active credits between users
- ♻️ **Credit Retirement**: Permanently retire credits for offset claims
- 📦 **Batch Operations**: Mint multiple credits efficiently

## 🛠️ Contract Functions

### Read-Only Functions

- `get-last-token-id()` - Get the latest token ID
- `get-owner(token-id)` - Get NFT owner
- `get-token-metadata(token-id)` - Get complete credit metadata
- `get-project-info(project-name)` - Get project registry information
- `get-user-credits(user)` - Get user's credit statistics
- `get-retirement-info(token-id)` - Get retirement details
- `is-token-retired(token-id)` - Check if credit is retired

### Public Functions

- `register-project(project-name, registry-id)` - Register new carbon project
- `mint-carbon-credit(...)` - Issue new carbon credit NFT
- `retire-credit(token-id, reason)` - Permanently retire a credit
- `transfer(token-id, sender, recipient)` - Transfer credit ownership
- `batch-mint-credits(...)` - Mint multiple credits at once
- `update-contract-owner(new-owner)` - Update contract ownership

## 📋 Usage Examples

### Register a Carbon Project

```bash
clarinet console
```

```clarity
(contract-call? .carbon-credit-nft-tracker register-project "Amazon Reforestation" "VCS-001")
```

### Mint a Carbon Credit

```clarity
(contract-call? .carbon-credit-nft-tracker mint-carbon-credit 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Amazon Reforestation"
    "Brazil"
    u1000
    "VCS"
    u1000000)
```

### Retire a Credit

```clarity
(contract-call? .carbon-credit-nft-tracker retire-credit u1 "Corporate offset for 2024")
```

### Check User Credits

```clarity
(contract-call? .carbon-credit-nft-tracker get-user-credits 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🏗️ Development Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone <repository-url>
cd carbon-credit-nft-tracker
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy --testnet
```

## 📊 Data Structures

### Token Metadata
- Project name and location
- CO2 amount (in tons)
- Verification standard
- Issue and expiry dates
- Issuer and status

### Project Registry
- Total credits issued
- Verification status
- Registry ID

### User Credits
- Total owned credits
- Total retired credits

## 🔒 Security Features

- Owner-only project registration
- Transfer restrictions for retired credits
- Expiry date validation
- Project verification requirements

## 🌍 Real-World Applications

- **Corporate ESG**: Companies can purchase and retire credits for carbon neutrality
- **Carbon Markets**: Facilitate trading of verified carbon credits
- **Transparency**: Full audit trail of carbon offset actions
- **Compliance**: Meet regulatory requirements with immutable records

## 📈 Future Enhancements

- Integration with IoT sensors for automatic verification
- Price discovery mechanisms
- Cross-chain compatibility
- Mobile app integration

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

---

Built with ❤️ for a sustainable future 🌍
```

## Git Commit Message

```
feat: implement carbon credit NFT tracker with project registry and retirement system
```

## GitHub Pull Request Title

```
🌱 Add Carbon Credit NFT Tracker MVP - Complete tracking system for carbon offsets
```

## GitHub Pull Request Description

```markdown
## 🌱 Carbon Credit NFT Tracker MVP

This PR introduces a complete carbon credit tracking system using NFTs on the Stacks blockchain.

### ✨ Features Added

- **NFT-based Carbon Credits**: Each carbon offset action gets a unique NFT
- **Project Registry**: Verified carbon projects can issue credits
- **Credit Lifecycle**: Full tracking from issuance to retirement
- **User Analytics**: Track owned and retired credits per user
- **Transfer System**: Trade active credits between users
- **Batch Operations**: Efficient minting for large projects

### 🏗️ Technical Implementation

- Implements SIP-009 NFT trait for compatibility
- Complete metadata storage for each

