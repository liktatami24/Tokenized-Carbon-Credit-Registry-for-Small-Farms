# 🌱 Tokenized Carbon Credit Registry for Small Farms

A Clarity smart contract that enables small farms to mint, trade, and retire certified carbon credits based on verified sustainable farming practices.

## 🎯 Overview

This registry allows small farms to:
- Register their farm details and get certified 📜
- Record sustainable farming practices 🚜
- Mint carbon credits based on verified CO2 reductions 💰
- Trade credits with other participants 🤝
- Retire credits to claim environmental impact 🌍

## 🔧 Key Features

- **Farm Registration**: Register farm details including name, location, and size
- **Certification Process**: Admin-controlled farm certification system
- **Practice Tracking**: Record and verify sustainable farming practices
- **Credit Minting**: Generate tradeable carbon credits from verified practices
- **Credit Trading**: Transfer ownership of carbon credits
- **Credit Retirement**: Permanently retire credits to claim environmental benefit
- **Transparency**: View all farm data, credits, and registry statistics

## 📋 Contract Functions

### 🏪 Farm Management

```clarity
(register-farm "Farm Name" "Location" size-in-hectares)
(certify-farm farm-principal)  ; Admin only
(add-farm-practice "practice-type" co2-reduction-amount)
(verify-practice farm-principal practice-id)  ; Admin only
```

### 💎 Carbon Credit Operations

```clarity
(mint-credits amount "methodology")
(transfer-credits credit-id recipient-principal)
(retire-credits credit-id)
```

### 📊 Read-Only Functions

```clarity
(get-farm farm-principal)
(get-credit credit-id)
(get-farm-practice farm-principal practice-id)
(get-registry-stats)
```

## 🚀 Usage Example

1. **Register your farm**:
   ```clarity
   (contract-call? .carbon-registry register-farm "Green Valley Farm" "Iowa, USA" u100)
   ```

2. **Wait for certification** (admin process)

3. **Add sustainable practices**:
   ```clarity
   (contract-call? .carbon-registry add-farm-practice "cover-crops" u500)
   ```

4. **Mint carbon credits** (after practice verification):
   ```clarity
   (contract-call? .carbon-registry mint-credits u10 "Soil Carbon Protocol")
   ```

5. **Trade or retire credits**:
   ```clarity
   (contract-call? .carbon-registry transfer-credits u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
   ```

## 🔒 Access Control

- **Anyone**: Can register farms, add practices, mint/transfer/retire credits
- **Contract Owner**: Can certify farms and verify practices

## 📈 Data Structures

- **Farms**: Store registration details, certification status, and credit totals
- **Carbon Credits**: Track ownership, vintage, methodology, and retirement status  
- **Farm Practices**: Record sustainable practices and their CO2 reduction impact
- **Registry Stats**: Global statistics on credit issuance and retirement

## 🛠️ Development

Built with Clarinet for the Stacks blockchain. All functions include proper error handling and access control.

## 🌟 Impact

This registry democratizes access to carbon markets for small farms, providing financial incentives for sustainable agricultural practices while ensuring transparency and preventing double-counting of carbon credits.
