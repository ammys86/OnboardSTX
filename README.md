# OnboardSTX
User Onboarding Infrastructure

Streamlined onboarding flows that get new users from zero to transacting safely. OnboardSTX handles progressive feature unlocking, account recovery setups, and educational milestone tracking on-chain.

## What This Does

Getting started with crypto is overwhelming. OnboardSTX breaks the learning curve into manageable steps, tracks user progress through guided tutorials, and ensures proper security setup before users handle real assets.

## Current Features

### Guided Tutorial Progress Tracking

On-chain milestone system that tracks user progression through onboarding steps, unlocks features gradually, and verifies completion of critical security tasks like backup recovery setup.

**How it works:** Each user gets an onboarding profile recording completed tutorials, security checkpoints passed, and feature access levels. The contract enforces sequential learning—users can't skip wallet backup to start trading—ensuring they build proper security habits from day one.

## Getting Started

### Prerequisites

- Clarinet 3.7.0 or higher
- Understanding of user onboarding flows

### Installation

```bash
clarinet new onboardstx
cd onboardstx
```

## Project Structure

```
onboardstx/
├── contracts/
│   └── tutorial-tracker.clar
├── tests/
│   └── tutorial-tracker_test.ts
└── Clarinet.toml
```

## Roadmap

1. ✅ **Guided Tutorials** - Current implementation
2. ⏳ Account Recovery - Multi-sig recovery mechanisms
3. ⏳ Seed Phrase Management - Secure backup verification
4. ⏳ Educational Content - Interactive learning modules
5. ⏳ Progressive Disclosure - Feature gating system
6. ⏳ Testnet Faucets - Risk-free learning environment
7. ⏳ Community Support - Integrated help system
8. ⏳ Referral System - Growth incentive mechanics

## Why It Matters

Poor onboarding leads to abandoned accounts and lost funds. OnboardSTX ensures users understand security fundamentals before risking real money, reducing support burden while improving user retention.

## Contributing

Feedback on tutorial effectiveness and onboarding friction points welcome. Help make Stacks accessible to everyone.

## License

MIT License
