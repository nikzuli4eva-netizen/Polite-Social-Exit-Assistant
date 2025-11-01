# Polite Social Exit Assistant

A blockchain-based system that gracefully extricates you from threads, DMs, and events you've outgrown with dignity and minimal drama.

## Overview

The Polite Social Exit Assistant is a smart contract system built on the Stacks blockchain using Clarity. It provides two core functionalities to help users navigate social situations with grace:

1. **Closure Linguistics Model** - Generates sincere, context-aware goodbye messages with minimal reopen risk
2. **Cooldown Window Scheduler** - Strategically times exits to avoid drama and maximize mutual dignity

## Features

### Closure Linguistics Model

- Generate personalized goodbye messages based on relationship context
- Score messages for sincerity and reopen risk
- Track message effectiveness over time
- Support for various social contexts (threads, DMs, events)

### Cooldown Window Scheduler

- Calculate optimal exit timing based on social patterns
- Avoid peak drama windows
- Schedule graceful exits with dignity preservation
- Track cooldown periods to prevent premature re-engagement

## Architecture

The system consists of two independent smart contracts:

- `closure-linguistics-model.clar` - Handles goodbye message generation and scoring
- `cooldown-window-scheduler.clar` - Manages exit timing and cooldown periods

Both contracts operate independently without cross-contract calls, maintaining simplicity and gas efficiency.

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet unit tests

## Contract Details

### Closure Linguistics Model

Manages the linguistic aspects of polite exits:
- Message template storage and retrieval
- Sincerity scoring algorithms
- Reopen risk assessment
- Usage analytics

### Cooldown Window Scheduler

Handles the timing and scheduling of exits:
- Optimal timing calculations
- Drama risk assessment
- Cooldown period management
- Exit history tracking

## Use Cases

1. **Professional Networking**: Exit from professional threads without burning bridges
2. **Social Media**: Leave group chats and conversations gracefully
3. **Event Management**: Decline invitations with appropriate timing
4. **Digital Wellbeing**: Manage social media boundaries with dignity

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js (for testing framework)
- Git

### Installation

```bash
git clone <repository-url>
cd Polite-Social-Exit-Assistant
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Development

This project follows a standard Clarinet project structure:

```
Polite-Social-Exit-Assistant/
├── contracts/
│   ├── closure-linguistics-model.clar
│   └── cooldown-window-scheduler.clar
├── tests/
├── settings/
└── Clarinet.toml
```

## Contributing

Contributions are welcome! Please ensure:
- All contracts pass `clarinet check`
- Tests are included for new features
- Code follows Clarity best practices

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
