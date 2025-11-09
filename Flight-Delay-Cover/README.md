# Decentralized Travel Protection Protocol Contract

## Overview

The Decentralized Travel Protection Protocol is a blockchain-based smart contract system that provides automated travel insurance management with instant claim verification and cryptocurrency payouts. The protocol handles various travel disruptions including trip cancellations, flight delays, baggage loss, medical emergencies, and journey interruptions through transparent smart contract execution.

## Features

### Core Functionality

- **Automated Policy Management**: Purchase travel insurance policies with customizable coverage amounts and trip durations
- **Multi-Tier Coverage**: Three coverage tiers (Basic, Standard, Premium) with different payout percentages
- **Instant Claim Processing**: Automated claim submission and evaluation system
- **Cryptocurrency Payouts**: Direct STX token payments to policyholders
- **Transparent Execution**: All transactions recorded on-chain for full transparency

### Supported Incident Types

1. Trip Cancellation
2. Flight Delay
3. Baggage Loss
4. Medical Emergency
5. Journey Interruption

## Coverage Tiers

### Basic Tier
- Cancellation: 50% coverage
- Flight Delay: 10% coverage
- Baggage Loss: 20% coverage
- Medical Emergency: 80% coverage
- Journey Interruption: 40% coverage

### Standard Tier
- Cancellation: 75% coverage
- Flight Delay: 20% coverage
- Baggage Loss: 30% coverage
- Medical Emergency: 100% coverage
- Journey Interruption: 60% coverage

### Premium Tier
- Cancellation: 100% coverage
- Flight Delay: 30% coverage
- Baggage Loss: 50% coverage
- Medical Emergency: 100% coverage
- Journey Interruption: 80% coverage

## Technical Specifications

### Constants and Limits

- Minimum Premium Amount: 100,000 micro-STX
- Maximum Coverage Limit: 100,000,000,000 micro-STX
- Minimum Trip Duration: 1 day
- Maximum Trip Duration: 365 days
- Claim Submission Window: 4,320 blocks (approximately 30 days)
- Maximum Policies per User: 50
- Maximum Claims per Policy: 10

### Policy States

- Active (1): Policy is currently valid
- Expired (2): Policy has passed its return date
- Cancelled (3): Policy has been cancelled by policyholder
- Claimed (4): Policy has associated claims

### Claim Status

- Pending (1): Claim awaiting evaluation
- Approved (2): Claim approved for payment
- Rejected (3): Claim denied
- Paid (4): Claim payment disbursed

## Public Functions

### Policy Management

#### purchase-travel-policy
Creates a new travel insurance policy with premium payment processing.

**Parameters:**
- `desired-coverage` (uint): Coverage amount in micro-STX
- `departure-block` (uint): Block height of trip departure
- `return-block` (uint): Block height of trip return
- `destination-location` (string-ascii 100): Travel destination
- `selected-tier` (uint): Coverage tier (1=Basic, 2=Standard, 3=Premium)

**Returns:** Policy identifier (uint)

#### cancel-active-policy
Cancels an active policy before trip departure with 50% premium refund.

**Parameters:**
- `policy-id` (uint): Policy identifier

**Returns:** Refund amount (uint)

### Claim Management

#### submit-insurance-claim
Submits an insurance claim for a covered travel incident.

**Parameters:**
- `policy-id` (uint): Associated policy identifier
- `incident-type` (uint): Type of incident (1-5)
- `requested-amount` (uint): Claim amount in micro-STX
- `incident-details` (string-ascii 500): Description of incident
- `supporting-evidence` (string-ascii 64): Evidence hash

**Returns:** Claim identifier (uint)

#### evaluate-claim
Evaluates and processes a pending claim (authorized processors only).

**Parameters:**
- `claim-id` (uint): Claim identifier
- `approve-claim` (bool): Approval decision

**Returns:** Approval status (bool)

#### disburse-claim-payment
Disburses approved claim payment to policyholder.

**Parameters:**
- `claim-id` (uint): Claim identifier

**Returns:** Payout amount (uint)

#### process-automatic-delay-payout
Processes automated instant payout for verified flight delay incidents.

**Parameters:**
- `claim-id` (uint): Claim identifier

**Returns:** Payout amount (uint)

### Administrative Functions

#### deposit-treasury-funds
Deposits additional funds into contract treasury reserve (admin only).

**Parameters:**
- `deposit-amount` (uint): Amount to deposit in micro-STX

**Returns:** Deposited amount (uint)

#### grant-processor-authorization
Grants claim processing authority to specified address (admin only).

**Parameters:**
- `processor-address` (principal): Address to authorize

**Returns:** Success status (bool)

#### revoke-processor-authorization
Revokes claim processing authority from specified address (admin only).

**Parameters:**
- `processor-address` (principal): Address to revoke

**Returns:** Success status (bool)

## Read-Only Functions

### fetch-policy-details
Retrieves complete policy information for specified identifier.

**Parameters:**
- `policy-id` (uint): Policy identifier

**Returns:** Policy details (optional map)

### fetch-claim-details
Retrieves complete claim information for specified identifier.

**Parameters:**
- `claim-id` (uint): Claim identifier

**Returns:** Claim details (optional map)

### fetch-user-policy-list
Retrieves all policy identifiers owned by specified user address.

**Parameters:**
- `user-address` (principal): User address

**Returns:** List of policy identifiers (optional map)

### fetch-policy-claim-list
Retrieves all claim identifiers associated with specified policy.

**Parameters:**
- `policy-id` (uint): Policy identifier

**Returns:** List of claim identifiers (optional map)

### fetch-protocol-statistics
Retrieves comprehensive protocol statistics and financial metrics.

**Returns:** Statistics map containing:
- Total policies issued
- Total claims submitted
- Total premiums collected
- Total claims paid
- Current treasury balance

### fetch-tier-coverage-rates
Retrieves coverage percentage rates for specified tier.

**Parameters:**
- `tier-value` (uint): Coverage tier (1-3)

**Returns:** Coverage rates map (optional)

### calculate-premium-quote
Calculates premium quote estimate for specified policy parameters.

**Parameters:**
- `coverage-value` (uint): Desired coverage amount
- `departure-block` (uint): Trip departure block
- `return-block` (uint): Trip return block
- `tier-value` (uint): Coverage tier

**Returns:** Premium estimate (response uint)

### check-processor-authorization
Verifies if specified address has active claim processing authorization.

**Parameters:**
- `processor-address` (principal): Address to check

**Returns:** Authorization status (bool)

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (100): Access control violation
- ERR-INVALID-POLICY-PARAMETERS (101): Invalid policy parameters
- ERR-POLICY-EXPIRED (102): Policy has expired
- ERR-INSUFFICIENT-FUNDS (103): Insufficient treasury funds
- ERR-DUPLICATE-CLAIM (104): Duplicate claim detected
- ERR-INVALID-CLAIM-PARAMETERS (105): Invalid claim parameters
- ERR-CLAIM-WINDOW-CLOSED (106): Claim submission window expired
- ERR-ALREADY-PROCESSED (107): Claim already processed
- ERR-INVALID-AMOUNT (108): Invalid amount specified
- ERR-INACTIVE-POLICY (109): Policy is not active
- ERR-INVALID-DATE-RANGE (110): Invalid date range
- ERR-POLICY-LIMIT-REACHED (111): Maximum policies reached
- ERR-CLAIM-LIMIT-REACHED (112): Maximum claims reached
- ERR-INVALID-PARAMETER (113): Invalid parameter value
- ERR-INVALID-STRING (114): Invalid string input

## Premium Calculation

Premium costs are calculated based on:
- Coverage amount
- Trip duration
- Coverage tier

**Formula:**
```
premium = (coverage * tier_rate * duration_multiplier) / 1,000,000
```

**Tier Rates:**
- Basic: 50
- Standard: 75
- Premium: 100

**Duration Multipliers:**
- 1-7 days: 100
- 8-30 days: 150
- 31+ days: 200

## Security Considerations

- All administrative functions restricted to contract administrator
- Claim processing requires authorization
- Policy cancellation only allowed before trip departure
- Claim submission window enforced (30 days post-return)
- Treasury balance validation before payouts
- Input validation on all parameters
- Protection against duplicate claims

## Usage Example

### Purchasing a Policy

```clarity
(contract-call? .travel-insurance purchase-travel-policy
  u10000000      ;; 10 STX coverage
  u1000          ;; Departure block
  u1200          ;; Return block
  "Paris"        ;; Destination
  u2)            ;; Standard tier
```

### Submitting a Claim

```clarity
(contract-call? .travel-insurance submit-insurance-claim
  u1                                    ;; Policy ID
  u2                                    ;; Flight delay incident
  u500000                               ;; 0.5 STX claim
  "Flight delayed 6 hours"              ;; Description
  "abc123...hash")                      ;; Evidence hash
```

### Evaluating a Claim

```clarity
(contract-call? .travel-insurance evaluate-claim
  u1     ;; Claim ID
  true)  ;; Approve
```