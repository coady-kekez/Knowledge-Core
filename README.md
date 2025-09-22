# Knowledge Core - Adaptive Learning Rewards Smart Contract

A decentralized learning platform built on the Stacks blockchain that incentivizes skill development through verified assessments and adaptive reward mechanisms.

## Overview

Knowledge Core is a smart contract that creates a gamified learning ecosystem where users can:
- Complete skill assessments and earn rewards
- Progress through prerequisite-based learning paths  
- Receive adaptive rewards based on performance and consistency
- Build learning streaks for bonus incentives
- Track comprehensive learning analytics

## Features

### 🎯 **Skill Management**
- Create learning modules with customizable difficulty levels
- Set prerequisite requirements for structured learning paths
- Define base reward amounts for skill completion
- Activate/deactivate skills as needed

### 📈 **Adaptive Learning System**
- Dynamic skill level progression based on user performance
- Learning streak tracking with bonus multipliers
- Prerequisite validation ensures proper learning sequence
- Personalized user profiles with comprehensive analytics

### ✅ **Skill Verification**
- Minimum 70% passing score requirement
- Performance-based reward multipliers:
  - 90%+ score: 150% of base reward
  - 80%+ score: 120% of base reward
  - 70%+ score: 100% of base reward
- Attempt tracking and duplicate prevention

### 🏆 **Reward System**
- Adaptive rewards calculated based on:
  - Base skill reward amount
  - Performance score multiplier
  - Learning streak bonus (20% for 5+ day streaks)
  - User skill level progression
- Separate reward claiming mechanism for gas optimization

## Smart Contract Structure

### Constants
```clarity
ERR_NOT_AUTHORIZED (u100)     - User lacks permission
ERR_SKILL_NOT_FOUND (u101)    - Skill doesn't exist
ERR_ALREADY_COMPLETED (u102)  - Skill already finished
ERR_INSUFFICIENT_SCORE (u103) - Score below passing threshold
ERR_INVALID_SKILL_ID (u104)   - Invalid skill parameters
ERR_USER_NOT_FOUND (u105)     - User progress not found
```

### Data Maps
- **skills**: Core skill information and metadata
- **user-skills**: Individual progress tracking per user/skill
- **user-profiles**: Comprehensive learning analytics
- **skill-prerequisites**: Learning path requirements

## Core Functions

### Public Functions

#### `create-skill`
Creates a new learning skill module.
```clarity
(create-skill name description difficulty base-reward)
```
- **name**: Skill title (max 50 characters)
- **description**: Detailed description (max 200 characters)  
- **difficulty**: 1=Beginner, 2=Intermediate, 3=Advanced
- **base-reward**: Base STX reward amount

#### `complete-skill`
Submits skill assessment results.
```clarity
(complete-skill skill-id score)
```
- **skill-id**: Target skill identifier
- **score**: Assessment score (0-100, minimum 70 to pass)

#### `claim-reward`
Claims earned rewards for completed skills.
```clarity
(claim-reward skill-id)
```
- **skill-id**: Skill to claim reward for

#### `set-skill-prerequisites`
Defines prerequisite skills for advanced modules.
```clarity
(set-skill-prerequisites skill-id prerequisites)
```
- **skill-id**: Target skill
- **prerequisites**: List of required skill IDs (max 10)

### Read-Only Functions

#### `get-skill`
Retrieves skill information.
```clarity
(get-skill skill-id)
```

#### `get-user-skill-progress`
Gets user progress for specific skill.
```clarity
(get-user-skill-progress user skill-id)
```

#### `get-user-profile`
Retrieves comprehensive user learning profile.
```clarity
(get-user-profile user)
```

#### `check-prerequisites`
Validates if user meets skill prerequisites.
```clarity
(check-prerequisites user skill-id)
```

#### `calculate-adaptive-reward`
Calculates personalized reward amount.
```clarity
(calculate-adaptive-reward user skill-id score)
```

## Usage Examples

### Creating a Skill
```clarity
;; Create a beginner JavaScript skill
(contract-call? .knowledge-core create-skill 
  "JavaScript Basics" 
  "Learn variables, functions, and control structures"
  u1 
  u1000000) ;; 1 STX base reward
```

### Completing an Assessment
```clarity
;; Complete skill with 85% score
(contract-call? .knowledge-core complete-skill u1 u85)
```

### Claiming Rewards
```clarity
;; Claim earned rewards
(contract-call? .knowledge-core claim-reward u1)
```

### Setting Prerequisites
```clarity
;; Advanced skill requires completion of basics
(contract-call? .knowledge-core set-skill-prerequisites u2 (list u1))
```

## Deployment Instructions

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured
- STX tokens for deployment

### Steps
1. **Clone and Setup**
   ```bash
   git clone <repository-url>
   cd knowledge-core
   npm install
   ```

2. **Test Contract**
   ```bash
   clarinet check
   clarinet test
   ```

3. **Deploy to Testnet**
   ```bash
   clarinet deploy --testnet
   ```

4. **Deploy to Mainnet**
   ```bash
   clarinet deploy --mainnet
   ```

## Testing

Run the comprehensive test suite:
```bash
npm test
```

Tests cover:
- Skill creation and management
- User progress tracking
- Reward calculation algorithms
- Prerequisites validation
- Error handling scenarios
- Gas optimization verification

## Architecture Benefits

### Decentralization
- No central authority controls learning content
- Community-driven skill creation
- Transparent reward distribution

### Scalability  
- Efficient data structures minimize gas costs
- Modular design supports feature extensions
- Optimized for high-frequency interactions

### Security
- Comprehensive input validation
- Reentrancy protection
- Authorization checks on all mutations
- Immutable learning records

## Roadmap

### Phase 1 (Current)
- ✅ Core skill management
- ✅ Basic reward system
- ✅ Prerequisites validation
- ✅ User progress tracking

### Phase 2 (Planned)
- [ ] NFT certificates for completed skills
- [ ] Peer-to-peer skill verification
- [ ] Advanced analytics dashboard
- [ ] Multi-language support

### Phase 3 (Future)
- [ ] DAO governance for skill curation
- [ ] Cross-chain compatibility
- [ ] AI-powered personalized learning paths
- [ ] Enterprise integration APIs

## Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on:
- Code style standards
- Testing requirements
- Pull request process
- Community guidelines

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
