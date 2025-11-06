# Motivation Dependency Injector

## Overview

The Motivation Dependency Injector is a blockchain-based system that decouples your willpower from external factors like weather and vibes. Built on the Stacks blockchain using Clarity smart contracts, this project provides a decentralized framework for motivation management and productivity enhancement.

## Concept

Traditional motivation systems are tightly coupled to environmental factors and emotional states. This project introduces a dependency injection pattern for motivation, allowing you to:

- **Decouple willpower from external conditions**: Your productivity shouldn't depend on whether it's sunny or rainy
- **Mock motivation services**: Swap out "not today" excuses with reliable motivation providers
- **Convert vibes into actions**: Transform ambient energy (like lo-fi beats) into concrete task completions

## Smart Contracts

### 1. rainy-day-fallback

The `rainy-day-fallback` contract provides a fallback mechanism that activates when your primary motivation source fails. It maintains a registry of backup motivation providers and automatically switches to alternatives when you're having an off day.

**Key Features:**
- Fallback motivation registry
- Automatic failover mechanisms
- Motivation service health monitoring
- Emergency motivation reserves

### 2. vibes-to-actions-adapter

The `vibes-to-actions-adapter` contract converts ambient vibes and environmental energy into actionable TODO completions. It acts as an adapter layer between your current mood state and your productivity system.

**Key Features:**
- Vibe-to-action conversion logic
- Energy state tracking
- TODO completion automation
- Beat-synchronized productivity triggers

## Architecture

This project follows a clean architecture approach:
- **Smart Contracts**: Core business logic implemented in Clarity
- **No External Dependencies**: Self-contained contracts without cross-contract calls
- **Simple State Management**: Efficient data structures for tracking motivation and tasks
- **Event-Driven Design**: Actions trigger state changes and emit events

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for running tests)
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Motivation-Dependency-Injector

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check all contracts
clarinet check

# Open Clarinet console
clarinet console
```

## Contract Interaction

### rainy-day-fallback

```clarity
;; Register a fallback motivation source
(contract-call? .rainy-day-fallback register-fallback "emergency-motivation")

;; Activate fallback when needed
(contract-call? .rainy-day-fallback activate-fallback)
```

### vibes-to-actions-adapter

```clarity
;; Record current vibe state
(contract-call? .vibes-to-actions-adapter record-vibe u75)

;; Convert vibes to action
(contract-call? .vibes-to-actions-adapter convert-to-action "finish-project")
```

## Testing

The project includes comprehensive test suites for each contract:

```bash
# Run all tests
npm test

# Run specific test file
npm test rainy-day-fallback.test.ts
```

## Use Cases

1. **Productivity Apps**: Integrate motivation failover into task management systems
2. **Habit Tracking**: Ensure consistent habit execution regardless of mood
3. **Team Coordination**: Share motivation states across distributed teams
4. **Wellness Platforms**: Track and optimize motivation patterns over time

## Philosophy

This project embraces the principle that motivation is a system, not a feeling. By treating motivation as an injectable dependency, we can:

- Test different motivation strategies
- Swap implementations without changing core behavior
- Build resilient productivity systems
- Maintain consistency through environmental changes

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License - See LICENSE file for details

## Acknowledgments

Inspired by software engineering design patterns and the need for weather-proof productivity systems.

---

*"When vibes are low, fallbacks flow."*
