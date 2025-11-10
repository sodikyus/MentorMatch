# MentorMatch

A blockchain-based mentorship agreement registry and tracking system built on the Stacks blockchain using Clarity smart contracts.

## Overview

MentorMatch enables mentors and mentees to create, sign, and track mentorship agreements on-chain. The system provides transparency, accountability, and a permanent record of mentorship relationships and their associated goals.

## Features

- **Agreement Creation**: Mentors can create mentorship agreements with specific goals and duration
- **Digital Signatures**: Both parties must sign agreements to make them fully valid
- **Agreement Tracking**: Each user can track up to 10 agreements they're involved in
- **Endorsements**: Fully-signed agreements can receive up to 5 endorsements from others
- **Agreement Management**: Participants can deactivate agreements when mentorship concludes
- **Admin Controls**: Contract owner can pause/unpause the contract for maintenance

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `err-owner-only` | u100 | Only contract owner can perform this action |
| `err-not-authorized` | u101 | User not authorized for this action |
| `err-already-registered` | u102 | Agreement already exists |
| `err-not-found` | u103 | Agreement not found |
| `err-invalid-mentee` | u104 | Invalid mentee (cannot be same as mentor) |
| `err-already-signed` | u105 | Party has already signed |
| `err-not-signed` | u106 | Agreement not fully signed |

## Data Structures

### Agreement Structure
```clarity
{
    mentor: principal,
    mentee: principal,
    goals: (string-utf8 500),
    start-date: uint,
    duration: (string-utf8 100),
    signed-by-mentor: bool,
    signed-by-mentee: bool,
    active: bool
}
```

## Public Functions

### `create-agreement`
Creates a new mentorship agreement.

**Parameters:**
- `mentee` (principal): The mentee's wallet address
- `goals` (string-utf8 500): Description of mentorship goals
- `duration` (string-utf8 100): Expected duration of mentorship

**Returns:** Agreement ID (uint)

**Requirements:**
- Contract must not be paused
- Mentor and mentee must be different addresses
- Automatically signed by mentor upon creation

**Example:**
```clarity
(contract-call? .mentor-match create-agreement 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u"Learn Clarity development and blockchain concepts"
    u"6 months"
)
```

### `sign-agreement`
Allows a participant to sign an agreement.

**Parameters:**
- `agreement-id` (uint): The ID of the agreement to sign

**Returns:** `true` on success

**Requirements:**
- Contract must not be paused
- Caller must be either mentor or mentee
- Caller must not have already signed

**Example:**
```clarity
(contract-call? .mentor-match sign-agreement u1)
```

### `add-endorsement`
Adds an endorsement to a fully-signed agreement.

**Parameters:**
- `agreement-id` (uint): The agreement to endorse
- `endorser` (principal): The address of the endorser

**Returns:** `true` on success

**Requirements:**
- Contract must not be paused
- Caller must be a participant in the agreement
- Agreement must be fully signed by both parties
- Maximum 5 endorsements per agreement

**Example:**
```clarity
(contract-call? .mentor-match add-endorsement u1 'ST2ENDORSER...)
```

### `deactivate-agreement`
Marks an agreement as inactive (completed or cancelled).

**Parameters:**
- `agreement-id` (uint): The agreement to deactivate

**Returns:** `true` on success

**Requirements:**
- Caller must be a participant in the agreement
- Agreement must currently be active

**Example:**
```clarity
(contract-call? .mentor-match deactivate-agreement u1)
```

### `toggle-pause` (Admin Only)
Pauses or unpauses the contract.

**Returns:** Current pause state

**Requirements:**
- Caller must be contract owner

## Read-Only Functions

### `get-agreement`
Retrieves agreement details by ID.

**Parameters:**
- `agreement-id` (uint)

**Returns:** Agreement data or none

### `get-user-agreements`
Gets all agreement IDs for a user.

**Parameters:**
- `user` (principal)

**Returns:** List of agreement IDs (max 10)

### `get-agreement-endorsements`
Gets all endorsements for an agreement.

**Parameters:**
- `agreement-id` (uint)

**Returns:** List of endorser principals (max 5)

### `get-agreement-counter`
Returns the total number of agreements created.

**Returns:** Current counter value

### `is-contract-paused`
Checks if the contract is paused.

**Returns:** Boolean pause state

### `is-agreement-fully-signed`
Checks if both parties have signed an agreement.

**Parameters:**
- `agreement-id` (uint)

**Returns:** Boolean indicating if fully signed

## Usage Flow

### 1. Creating a Mentorship Agreement
```
Mentor → create-agreement(mentee, goals, duration)
    ↓
Agreement created with ID
    ↓
Mentor automatically signed
    ↓
Mentee receives notification (off-chain)
```

### 2. Completing the Agreement
```
Mentee → sign-agreement(agreement-id)
    ↓
Agreement becomes fully signed
    ↓
Both parties can now add endorsements
```

### 3. Adding Credibility
```
Participant → add-endorsement(agreement-id, endorser)
    ↓
Endorsement recorded on-chain
    ↓
Up to 5 endorsements possible
```

### 4. Concluding Mentorship
```
Either Party → deactivate-agreement(agreement-id)
    ↓
Agreement marked as inactive
    ↓
Historical record preserved
```

## Limitations

- Maximum 10 agreements per user
- Maximum 5 endorsements per agreement
- Goals limited to 500 UTF-8 characters
- Duration description limited to 100 UTF-8 characters
- Cannot delete agreements (only deactivate)

## Security Considerations

- **Authorization**: All functions verify caller permissions
- **Validation**: Input validation prevents invalid states
- **Immutability**: Agreement records are permanent (deactivation preserves history)
- **Pause Mechanism**: Owner can pause contract in emergencies
- **No Token Transfers**: Contract doesn't handle financial transactions

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract owner is set to deployer's address
3. Contract starts in unpaused state
4. Agreement counter initializes at 0

## Testing

Test the following scenarios:
- Create agreement with valid parameters
- Attempt to create agreement with mentor = mentee (should fail)
- Sign agreement as mentee
- Attempt to sign twice (should fail)
- Add endorsements to fully-signed agreement
- Attempt endorsement on unsigned agreement (should fail)
- Deactivate agreement as participant
- Attempt operations while paused (should fail)

## Future Enhancements

Potential improvements for future versions:
- Milestone tracking within agreements
- Progress updates and check-ins
- Reputation system based on completed mentorships
- Dispute resolution mechanism
- Automated notifications (via Oracle integration)
- Extended agreement limits (configurable)
- Multi-mentor or group mentorship support