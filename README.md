# LargeHolderLabs

**Institutional Bitcoin Movement Analytics & Prediction Platform**

LargeHolderLabs is a sophisticated decentralized prediction market built on Stacks that enables data-driven insights into large-scale Bitcoin holder transaction patterns. Our platform empowers users to analyze, predict, and profit from whale behavior and market dynamics.

## Overview

LargeHolderLabs transforms Bitcoin whale watching from passive observation into active participation. By creating prediction markets around institutional Bitcoin movements, we provide:

- **Predictive Analytics**: Forecast large holder behavior with market-driven insights
- **Risk Assessment**: Evaluate potential market impacts from whale movements  
- **Reward Mechanisms**: Earn STX tokens for accurate predictions
- **Transparency**: All predictions and outcomes are recorded on-chain

## Key Features

### Advanced Analytics Engine
- **Movement Categories**: Track massive outflows, accumulation, distribution, and consolidation patterns
- **Threshold Monitoring**: Set custom satoshi thresholds for significant movements
- **Confidence Scoring**: Dynamic market confidence indicators based on position imbalances

### Sophisticated Market Mechanics
- **Long/Short Positions**: Take directional bets on whale behavior
- **Dynamic Pricing**: Market-driven probability calculations
- **Reputation System**: Resolver performance tracking and scoring
- **Fee Optimization**: Competitive 2% platform fee structure

### Enhanced Security & Governance
- **Authorized Resolvers**: Trusted oracle network for outcome determination
- **Multi-layer Validation**: Comprehensive parameter and authorization checks
- **Flexible Administration**: Configurable fees, stakes, and duration limits

## How It Works

1. **Market Creation**: Authorized users create prediction markets for specific whale addresses and movement types
2. **Position Taking**: Participants stake STX tokens on long (movement will occur) or short (movement won't occur) positions  
3. **Resolution**: Trusted resolvers determine outcomes based on on-chain Bitcoin data
4. **Reward Distribution**: Winners receive their stake plus proportional share of losing positions (minus platform fee)

## Technical Architecture

### Smart Contract Functions

#### Core Market Operations
- `create-analytics`: Launch new whale movement prediction markets
- `take-position`: Stake STX on long or short positions
- `resolve-analytics`: Determine market outcomes (resolver only)
- `claim-rewards`: Withdraw winnings after resolution

#### Administrative Functions  
- `authorize-resolver`: Add trusted outcome resolvers
- `update-platform-fee`: Adjust platform fee (max 5%)
- `update-min-stake`: Set minimum position requirements

#### Analytics & Queries
- `get-analytics`: Retrieve market details
- `calculate-market-probabilities`: Get real-time probability calculations
- `get-resolver-reputation`: Check resolver performance metrics

### Data Structures

**Whale Analytics Markets**
```clarity
{
  creator: principal,
  title: string,
  description: string,
  target-address: string,
  movement-category: string,
  threshold-amount: uint,
  expiry-block: uint,
  total-long-positions: uint,
  total-short-positions: uint,
  confidence-score: uint
}
