# RiddleVault 🧩

A gamified smart contract on the Stacks blockchain featuring daily riddle challenges with escalating difficulty levels and token prizes.

## Overview

RiddleVault is a decentralized riddle game where users compete to solve riddles and earn STX tokens. The contract uses cryptographic hashing to ensure answers remain secret until solved, creating a fair and transparent gaming experience.

## Features

- 🎯 **Four Difficulty Levels** with increasing rewards
- 💰 **Automatic Prize Distribution** upon solving riddles
- 📊 **Player Statistics Tracking** including streaks and earnings
- 🔒 **Secure Answer Hashing** (SHA-256) to prevent cheating
- 🎮 **One-Time Solve** per user per riddle
- 💵 **Community Prize Pool** that anyone can contribute to

## Prize Structure

| Difficulty | Level | Prize (STX) |
|-----------|-------|-------------|
| Easy | 1 | 1.0 STX |
| Medium | 2 | 2.5 STX |
| Hard | 3 | 5.0 STX |
| Expert | 4 | 10.0 STX |

## Smart Contract Functions

### Read-Only Functions

#### `get-riddle (riddle-id uint)`
Retrieves riddle details including question, difficulty, prize, and solver status.

```clarity
(contract-call? .RiddleVault get-riddle u1)
```

#### `get-user-stats (user principal)`
Returns user statistics: riddles solved, total earned, and current streak.

```clarity
(contract-call? .RiddleVault get-user-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-user-attempts (user principal) (riddle-id uint)`
Checks if a user has solved a specific riddle and their attempt count.

```clarity
(contract-call? .RiddleVault get-user-attempts 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

#### `get-current-riddle-id`
Returns the ID of the most recently created riddle.

```clarity
(contract-call? .RiddleVault get-current-riddle-id)
```

#### `get-prize-pool`
Shows the total STX available in the prize pool.

```clarity
(contract-call? .RiddleVault get-prize-pool)
```

#### `calculate-prize (difficulty uint)`
Calculates the prize amount for a given difficulty level.

```clarity
(contract-call? .RiddleVault calculate-prize u3)
```

### Public Functions

#### `create-riddle (question string-ascii) (answer string-ascii) (difficulty uint)`
**Owner only** - Creates a new riddle with a hashed answer.

```clarity
(contract-call? .RiddleVault create-riddle 
  "What has keys but no locks, space but no room, and you can enter but can't go inside?"
  "keyboard"
  u2)
```

**Parameters:**
- `question`: The riddle text (max 500 characters)
- `answer`: The correct answer (max 100 characters, will be hashed)
- `difficulty`: Difficulty level (1-4)

**Returns:** Riddle ID

#### `solve-riddle (riddle-id uint) (answer string-ascii)`
Submit an answer to solve a riddle and claim the prize.

```clarity
(contract-call? .RiddleVault solve-riddle u1 "keyboard")
```

**Parameters:**
- `riddle-id`: The ID of the riddle to solve
- `answer`: Your answer attempt

**Returns:** Prize amount (in microSTX) if correct

**Errors:**
- `err-not-found` (u101): Riddle doesn't exist
- `err-already-solved` (u102): You've already solved this riddle
- `err-incorrect-answer` (u103): Wrong answer
- `err-not-active` (u106): Riddle is no longer active

#### `submit-wrong-answer (riddle-id uint)`
Records a failed attempt (optional, for tracking purposes).

```clarity
(contract-call? .RiddleVault submit-wrong-answer u1)
```

#### `fund-contract (amount uint)`
Add STX to the prize pool (anyone can contribute).

```clarity
(contract-call? .RiddleVault fund-contract u10000000) ;; 10 STX
```

**Parameters:**
- `amount`: Amount in microSTX (1 STX = 1,000,000 microSTX)

#### `deactivate-riddle (riddle-id uint)`
**Owner only** - Deactivates a riddle (emergency use only).

```clarity
(contract-call? .RiddleVault deactivate-riddle u1)
```

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-found | Riddle not found |
| u102 | err-already-solved | User has already solved this riddle |
| u103 | err-incorrect-answer | Submitted answer is incorrect |
| u104 | err-insufficient-funds | Contract has insufficient funds |
| u105 | err-already-exists | Riddle ID already exists |
| u106 | err-not-active | Riddle is not active |
| u107 | Invalid difficulty | Difficulty must be between 1-4 |

## Data Structures

### Riddle Data
```clarity
{
  question: (string-ascii 500),
  answer-hash: (buff 32),        // SHA-256 hash of answer
  difficulty: uint,               // 1-4
  prize: uint,                    // Amount in microSTX
  active: bool,                   // Can be solved
  solver: (optional principal),   // Who solved it
  created-at: uint               // Block height
}
```

### User Stats
```clarity
{
  riddles-solved: uint,
  total-earned: uint,
  current-streak: uint
}
```

### User Attempt Record
```clarity
{
  solved: bool,
  attempts: uint
}
```

## Deployment

1. **Deploy the Contract**
```bash
clarinet deploy --testnet
```

2. **Fund the Contract**
```bash
stx call-contract fund-contract amount=10000000
```

3. **Create Your First Riddle**
```bash
stx call-contract create-riddle \
  question="What gets wetter the more it dries?" \
  answer="towel" \
  difficulty=1
```

## Usage Example

### For Players

1. **Check current riddle:**
```clarity
(contract-call? .RiddleVault get-riddle u1)
```

2. **Submit your answer:**
```clarity
(contract-call? .RiddleVault solve-riddle u1 "your-answer")
```

3. **Check your stats:**
```clarity
(contract-call? .RiddleVault get-user-stats tx-sender)
```

### For Contract Owner

1. **Create daily riddle:**
```clarity
(contract-call? .RiddleVault create-riddle
  "I speak without a mouth and hear without ears. I have no body, but I come alive with wind. What am I?"
  "echo"
  u3)
```

2. **Check prize pool:**
```clarity
(contract-call? .RiddleVault get-prize-pool)
```

## Security Features

- **Answer Hashing**: All answers are stored as SHA-256 hashes, making them unreadable
- **One Solve Per User**: Each user can only solve each riddle once
- **Owner Controls**: Only the contract owner can create or deactivate riddles
- **Immutable Records**: All solves and attempts are permanently recorded on-chain

## Testing

Use Clarinet for local testing:

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Interactive console
clarinet console
```

## Future Enhancements

- [ ] Time-limited riddles (24-hour windows)
- [ ] Leaderboard system
- [ ] Bonus multipliers for streaks
- [ ] Collaborative riddles requiring multiple solvers
- [ ] NFT rewards for top solvers
- [ ] Category-based riddles

## Contributing

Contributions are welcome! Please ensure all code passes Clarity validation before submitting PRs.

## Contact

For questions or support, please open an issue on the repository.

---

**Built with ❤️ on Stacks blockchain**