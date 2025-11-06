## Changes

This PR introduces two smart contracts that implement a motivation dependency injection system on the Stacks blockchain.

## Contracts Added

### rainy-day-fallback.clar (274 lines)

A fallback mechanism that provides backup motivation sources when primary willpower fails. The contract decouples productivity from environmental conditions by maintaining a registry of alternative motivation providers.

**Core Features:**
- Fallback motivation registry with reliability tracking
- User motivation state management
- Emergency motivation injection system
- Global motivation reserve pool
- Activation/deactivation controls

**Key Functions:**
- `register-fallback` - Register a new fallback motivation source
- `activate-fallback` - Activate a fallback when motivation drops
- `boost-motivation` - Manual motivation boost
- `emergency-motivation-injection` - Emergency reserve access for critical situations
- `get-user-motivation` - Query user's current motivation state

### vibes-to-actions-adapter.clar (362 lines)

An adapter layer that converts ambient vibes and environmental energy into actionable task completions. Implements beat synchronization for productivity triggers.

**Core Features:**
- Vibe-to-energy conversion system
- Task registry and completion tracking
- Beat synchronization (BPM tracking)
- Energy-based task execution
- Productivity streak counting

**Key Functions:**
- `record-vibe` - Record current vibe level and generate energy
- `create-task` - Create a new task with energy requirements
- `convert-to-action` - Complete a task by consuming energy
- `sync-with-beats` - Synchronize with lo-fi beats for productivity boost
- `boost-energy` - Manual energy boost

## Architecture Decisions

**No Cross-Contract Dependencies:** Both contracts operate independently without trait usage or cross-contract calls, maintaining simplicity and reducing attack surface.

**State Management:** Efficient use of Clarity maps for tracking user states, fallback registries, and task management.

**Validation:** Comprehensive input validation and authorization checks throughout all public functions.

**Constants:** Well-defined thresholds and limits for motivation levels, energy conversion rates, and system parameters.

## Testing

Both contracts pass `clarinet check` with only minor warnings about unchecked input data (which is intentional for string parameters).

**Line Count:**
- `rainy-day-fallback.clar`: 274 lines
- `vibes-to-actions-adapter.clar`: 362 lines
- **Total: 636 lines of Clarity code**

## Use Cases

1. **Weather-Proof Productivity:** Maintain consistent output regardless of external conditions
2. **Mood-Based Task Management:** Automatically match tasks to current energy levels
3. **Habit Formation:** Build reliable productivity systems independent of emotional state
4. **Team Coordination:** Share motivation states across distributed teams

## Future Enhancements

- Analytics dashboard for motivation patterns
- Social features for shared motivation pools
- Integration with external oracles for weather/vibe data
- Gamification elements (achievements, leaderboards)

## Technical Notes

- All block height references use `stacks-block-height`
- Error codes are uniquely defined per contract (u100-u107 for fallback, u200-u207 for adapter)
- Owner-only functions protected by `contract-owner` constant
- Comprehensive read-only functions for state inspection
