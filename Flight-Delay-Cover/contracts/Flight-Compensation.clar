;; Decentralized Travel Protection Protocol Smart Contract
;; Blockchain-based travel insurance system providing automated policy management,
;; instant claim verification, and cryptocurrency payouts for travel disruptions
;; including trip cancellations, flight delays, baggage loss, medical emergencies,
;; and journey interruptions with transparent smart contract execution.

;; Operation error codes for access control and validation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-POLICY-PARAMETERS (err u101))
(define-constant ERR-POLICY-EXPIRED (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-DUPLICATE-CLAIM (err u104))
(define-constant ERR-INVALID-CLAIM-PARAMETERS (err u105))
(define-constant ERR-CLAIM-WINDOW-CLOSED (err u106))
(define-constant ERR-ALREADY-PROCESSED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-INACTIVE-POLICY (err u109))
(define-constant ERR-INVALID-DATE-RANGE (err u110))
(define-constant ERR-POLICY-LIMIT-REACHED (err u111))
(define-constant ERR-CLAIM-LIMIT-REACHED (err u112))
(define-constant ERR-INVALID-PARAMETER (err u113))
(define-constant ERR-INVALID-STRING (err u114))

;; Financial boundary constraints and temporal parameters
(define-constant minimum-premium-amount u100000)
(define-constant maximum-coverage-limit u100000000000)
(define-constant minimum-trip-duration u1)
(define-constant maximum-trip-duration u365)
(define-constant claim-submission-window u4320)
(define-constant maximum-policy-identifier u1000000)
(define-constant maximum-claim-identifier u1000000)
(define-constant blockchain-blocks-per-day u144)

;; Policy state lifecycle indicators
(define-constant policy-state-active u1)
(define-constant policy-state-expired u2)
(define-constant policy-state-cancelled u3)
(define-constant policy-state-claimed u4)

;; Claim evaluation status indicators
(define-constant claim-status-pending u1)
(define-constant claim-status-approved u2)
(define-constant claim-status-rejected u3)
(define-constant claim-status-paid u4)

;; Travel incident category identifiers
(define-constant incident-type-cancellation u1)
(define-constant incident-type-flight-delay u2)
(define-constant incident-type-baggage-loss u3)
(define-constant incident-type-medical u4)
(define-constant incident-type-interruption u5)

;; Insurance coverage tier classifications
(define-constant coverage-tier-basic u1)
(define-constant coverage-tier-standard u2)
(define-constant coverage-tier-premium u3)

;; Protocol-wide state tracking variables
(define-data-var next-policy-identifier uint u0)
(define-data-var next-claim-identifier uint u0)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-claims-disbursed uint u0)
(define-data-var contract-treasury-balance uint u0)
(define-data-var contract-administrator principal tx-sender)

;; Comprehensive policy data structure with trip and coverage details
(define-map travel-insurance-policies
  { policy-identifier: uint }
  {
    policyholder-address: principal,
    premium-paid: uint,
    coverage-amount: uint,
    trip-departure-block: uint,
    trip-return-block: uint,
    travel-destination: (string-ascii 100),
    policy-status: uint,
    creation-block-height: uint,
    coverage-tier: uint
  }
)

;; Detailed claim records with incident documentation and processing metadata
(define-map insurance-claims
  { claim-identifier: uint }
  {
    associated-policy-id: uint,
    claimant-address: principal,
    incident-category: uint,
    claim-amount: uint,
    incident-description: (string-ascii 500),
    supporting-evidence-hash: (string-ascii 64),
    claim-status: uint,
    submission-block-height: uint,
    processing-block-height: (optional uint),
    processing-authority: (optional principal)
  }
)

;; Mapping of user addresses to their owned policy collection
(define-map policyholder-policy-registry
  { policyholder-address: principal }
  { owned-policy-identifiers: (list 50 uint) }
)

;; Mapping of policies to associated claims for tracking
(define-map policy-claim-registry
  { policy-identifier: uint }
  { associated-claim-identifiers: (list 10 uint) }
)

;; Coverage payout percentages by tier and incident (basis points out of 10000)
(define-map tier-coverage-percentages
  { coverage-tier: uint }
  { 
    cancellation-coverage-rate: uint,
    delay-coverage-rate: uint,
    baggage-coverage-rate: uint,
    medical-coverage-rate: uint,
    interruption-coverage-rate: uint
  }
)

;; Registry of authorized claim processing authorities
(define-map claim-processor-authorization
  { processor-address: principal }
  { is-authorized: bool }
)

;; Initialize basic tier coverage percentages (50% cancellation, 10% delay, 20% baggage, 80% medical, 40% interruption)
(map-set tier-coverage-percentages { coverage-tier: coverage-tier-basic }
  {
    cancellation-coverage-rate: u5000,
    delay-coverage-rate: u1000,
    baggage-coverage-rate: u2000,
    medical-coverage-rate: u8000,
    interruption-coverage-rate: u4000
  }
)

;; Initialize standard tier coverage percentages (75% cancellation, 20% delay, 30% baggage, 100% medical, 60% interruption)
(map-set tier-coverage-percentages { coverage-tier: coverage-tier-standard }
  {
    cancellation-coverage-rate: u7500,
    delay-coverage-rate: u2000,
    baggage-coverage-rate: u3000,
    medical-coverage-rate: u10000,
    interruption-coverage-rate: u6000
  }
)

;; Initialize premium tier coverage percentages (100% cancellation, 30% delay, 50% baggage, 100% medical, 80% interruption)
(map-set tier-coverage-percentages { coverage-tier: coverage-tier-premium }
  {
    cancellation-coverage-rate: u10000,
    delay-coverage-rate: u3000,
    baggage-coverage-rate: u5000,
    medical-coverage-rate: u10000,
    interruption-coverage-rate: u8000
  }
)

;; Validates that coverage amount falls within acceptable boundaries
(define-private (is-valid-coverage-amount (coverage-value uint))
  (and (>= coverage-value minimum-premium-amount) (<= coverage-value maximum-coverage-limit))
)

;; Validates that tier selection is within defined tier options
(define-private (is-valid-tier-selection (tier-value uint))
  (and (>= tier-value coverage-tier-basic) (<= tier-value coverage-tier-premium))
)

;; Validates that incident type is recognized by the protocol
(define-private (is-valid-incident-type (incident-value uint))
  (and (>= incident-value incident-type-cancellation) (<= incident-value incident-type-interruption))
)

;; Validates that policy identifier is within acceptable range
(define-private (is-valid-policy-identifier (identifier uint))
  (and (> identifier u0) (<= identifier maximum-policy-identifier))
)

;; Validates that claim identifier is within acceptable range
(define-private (is-valid-claim-identifier (identifier uint))
  (and (> identifier u0) (<= identifier maximum-claim-identifier))
)

;; Validates that amount is a positive non-zero value
(define-private (is-positive-amount (amount-value uint))
  (> amount-value u0)
)

;; Validates that destination string contains text
(define-private (is-valid-destination-string (destination-text (string-ascii 100)))
  (> (len destination-text) u0)
)

;; Validates that description text is not empty
(define-private (is-valid-description-text (description-text (string-ascii 500)))
  (> (len description-text) u0)
)

;; Validates evidence hash format and length
(define-private (is-valid-evidence-hash (hash-value (string-ascii 64)))
  (and (> (len hash-value) u0) (<= (len hash-value) u64))
)

;; Validates that processor address is not the contract itself
(define-private (is-valid-processor-address (processor-principal principal))
  (not (is-eq processor-principal (as-contract tx-sender)))
)

;; Computes premium cost based on coverage amount, trip duration, and tier selection
(define-private (compute-premium-cost (coverage-value uint) (trip-days uint) (tier-value uint))
  (let
    (
      (tier-base-rate (if (is-eq tier-value coverage-tier-basic) u50
                       (if (is-eq tier-value coverage-tier-standard) u75 u100)))
      (duration-multiplier (if (<= trip-days u7) u100
                           (if (<= trip-days u30) u150 u200)))
    )
    (/ (* (* coverage-value tier-base-rate) duration-multiplier) u1000000)
  )
)

;; Validates that trip dates are logical and within protocol limits
(define-private (are-valid-trip-dates (departure-block uint) (return-block uint))
  (let
    (
      (current-block block-height)
      (trip-duration (- return-block departure-block))
    )
    (and
      (> departure-block current-block)
      (> return-block departure-block)
      (>= trip-duration (* minimum-trip-duration blockchain-blocks-per-day))
      (<= trip-duration (* maximum-trip-duration blockchain-blocks-per-day))
    )
  )
)

;; Calculates maximum allowable claim amount based on policy coverage and incident type
(define-private (calculate-maximum-claim-payout (policy-id uint) (incident-category uint))
  (match (map-get? travel-insurance-policies { policy-identifier: policy-id })
    policy-data
      (match (map-get? tier-coverage-percentages { coverage-tier: (get coverage-tier policy-data) })
        coverage-rates
          (let
            (
              (base-coverage (get coverage-amount policy-data))
              (applicable-rate (if (is-eq incident-category incident-type-cancellation) (get cancellation-coverage-rate coverage-rates)
                               (if (is-eq incident-category incident-type-flight-delay) (get delay-coverage-rate coverage-rates)
                               (if (is-eq incident-category incident-type-baggage-loss) (get baggage-coverage-rate coverage-rates)
                               (if (is-eq incident-category incident-type-medical) (get medical-coverage-rate coverage-rates)
                                   (get interruption-coverage-rate coverage-rates))))))
            )
            (some (/ (* base-coverage applicable-rate) u10000))
          )
        none
      )
    none
  )
)

;; Appends new policy identifier to user's policy collection
(define-private (register-policy-to-user (user-address principal) (policy-id uint))
  (let
    (
      (existing-policies (default-to (list) 
                          (get owned-policy-identifiers (map-get? policyholder-policy-registry { policyholder-address: user-address }))))
    )
    (match (as-max-len? (append existing-policies policy-id) u50)
      updated-list (begin
        (map-set policyholder-policy-registry { policyholder-address: user-address } { owned-policy-identifiers: updated-list })
        (ok true)
      )
      ERR-POLICY-LIMIT-REACHED
    )
  )
)

;; Appends new claim identifier to policy's claim collection
(define-private (register-claim-to-policy (policy-id uint) (claim-id uint))
  (let
    (
      (existing-claims (default-to (list) 
                        (get associated-claim-identifiers (map-get? policy-claim-registry { policy-identifier: policy-id }))))
    )
    (match (as-max-len? (append existing-claims claim-id) u10)
      updated-list (begin
        (map-set policy-claim-registry { policy-identifier: policy-id } { associated-claim-identifiers: updated-list })
        (ok true)
      )
      ERR-CLAIM-LIMIT-REACHED
    )
  )
)

;; Creates new travel insurance policy with premium payment processing
(define-public (purchase-travel-policy 
  (desired-coverage uint)
  (departure-block uint) 
  (return-block uint)
  (destination-location (string-ascii 100))
  (selected-tier uint))
  (let
    (
      (new-policy-id (+ (var-get next-policy-identifier) u1))
      (current-block block-height)
      (trip-duration-days (/ (- return-block departure-block) blockchain-blocks-per-day))
    )
    (asserts! (is-valid-coverage-amount desired-coverage) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-tier-selection selected-tier) ERR-INVALID-POLICY-PARAMETERS)
    (asserts! (is-valid-destination-string destination-location) ERR-INVALID-STRING)
    (asserts! (are-valid-trip-dates departure-block return-block) ERR-INVALID-DATE-RANGE)
    
    (let
      (
        (calculated-premium (compute-premium-cost desired-coverage trip-duration-days selected-tier))
      )
      (asserts! (>= calculated-premium minimum-premium-amount) ERR-INVALID-AMOUNT)
      (try! (stx-transfer? calculated-premium tx-sender (as-contract tx-sender)))
      
      (map-set travel-insurance-policies
        { policy-identifier: new-policy-id }
        {
          policyholder-address: tx-sender,
          premium-paid: calculated-premium,
          coverage-amount: desired-coverage,
          trip-departure-block: departure-block,
          trip-return-block: return-block,
          travel-destination: destination-location,
          policy-status: policy-state-active,
          creation-block-height: current-block,
          coverage-tier: selected-tier
        }
      )
      
      (var-set next-policy-identifier new-policy-id)
      (var-set total-premiums-collected (+ (var-get total-premiums-collected) calculated-premium))
      (var-set contract-treasury-balance (+ (var-get contract-treasury-balance) calculated-premium))
      (try! (register-policy-to-user tx-sender new-policy-id))
      
      (ok new-policy-id)
    )
  )
)

;; Submits insurance claim for covered travel incident
(define-public (submit-insurance-claim
  (policy-id uint)
  (incident-type uint)
  (requested-amount uint)
  (incident-details (string-ascii 500))
  (supporting-evidence (string-ascii 64)))
  (let
    (
      (new-claim-id (+ (var-get next-claim-identifier) u1))
      (current-block block-height)
    )
    (asserts! (is-valid-policy-identifier policy-id) ERR-INVALID-POLICY-PARAMETERS)
    (asserts! (is-valid-incident-type incident-type) ERR-INVALID-CLAIM-PARAMETERS)
    (asserts! (is-positive-amount requested-amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-description-text incident-details) ERR-INVALID-STRING)
    (asserts! (is-valid-evidence-hash supporting-evidence) ERR-INVALID-STRING)
    
    (let
      (
        (policy-data (unwrap! (map-get? travel-insurance-policies { policy-identifier: policy-id }) ERR-INVALID-POLICY-PARAMETERS))
        (maximum-payout (unwrap! (calculate-maximum-claim-payout policy-id incident-type) ERR-INVALID-CLAIM-PARAMETERS))
      )
      (asserts! (is-eq tx-sender (get policyholder-address policy-data)) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get policy-status policy-data) policy-state-active) ERR-INACTIVE-POLICY)
      (asserts! (<= requested-amount maximum-payout) ERR-INVALID-AMOUNT)
      (asserts! (<= current-block (+ (get trip-return-block policy-data) claim-submission-window)) ERR-CLAIM-WINDOW-CLOSED)
      
      (map-set insurance-claims
        { claim-identifier: new-claim-id }
        {
          associated-policy-id: policy-id,
          claimant-address: tx-sender,
          incident-category: incident-type,
          claim-amount: requested-amount,
          incident-description: incident-details,
          supporting-evidence-hash: supporting-evidence,
          claim-status: claim-status-pending,
          submission-block-height: current-block,
          processing-block-height: none,
          processing-authority: none
        }
      )
      
      (var-set next-claim-identifier new-claim-id)
      (try! (register-claim-to-policy policy-id new-claim-id))
      
      (ok new-claim-id)
    )
  )
)

;; Evaluates and processes pending claim with approval or rejection
(define-public (evaluate-claim (claim-id uint) (approve-claim bool))
  (let
    (
      (current-block block-height)
      (updated-status (if approve-claim claim-status-approved claim-status-rejected))
    )
    (asserts! (is-valid-claim-identifier claim-id) ERR-INVALID-CLAIM-PARAMETERS)
    (asserts! (or 
      (is-eq tx-sender (var-get contract-administrator))
      (default-to false (get is-authorized (map-get? claim-processor-authorization { processor-address: tx-sender }))))
      ERR-UNAUTHORIZED-ACCESS)
    
    (let
      (
        (claim-data (unwrap! (map-get? insurance-claims { claim-identifier: claim-id }) ERR-INVALID-CLAIM-PARAMETERS))
      )
      (asserts! (is-eq (get claim-status claim-data) claim-status-pending) ERR-ALREADY-PROCESSED)
      
      (map-set insurance-claims
        { claim-identifier: claim-id }
        (merge claim-data {
          claim-status: updated-status,
          processing-block-height: (some current-block),
          processing-authority: (some tx-sender)
        })
      )
      
      (ok approve-claim)
    )
  )
)

;; Disburses approved claim payment to policyholder
(define-public (disburse-claim-payment (claim-id uint))
  (begin
    (asserts! (is-valid-claim-identifier claim-id) ERR-INVALID-CLAIM-PARAMETERS)
    
    (let
      (
        (claim-data (unwrap! (map-get? insurance-claims { claim-identifier: claim-id }) ERR-INVALID-CLAIM-PARAMETERS))
        (payout-amount (get claim-amount claim-data))
      )
      (asserts! (is-eq (get claim-status claim-data) claim-status-approved) ERR-INVALID-CLAIM-PARAMETERS)
      (asserts! (>= (var-get contract-treasury-balance) payout-amount) ERR-INSUFFICIENT-FUNDS)
      
      (try! (as-contract (stx-transfer? payout-amount tx-sender (get claimant-address claim-data))))
      
      (map-set insurance-claims
        { claim-identifier: claim-id }
        (merge claim-data { claim-status: claim-status-paid })
      )
      
      (var-set contract-treasury-balance (- (var-get contract-treasury-balance) payout-amount))
      (var-set total-claims-disbursed (+ (var-get total-claims-disbursed) payout-amount))
      
      (ok payout-amount)
    )
  )
)

;; Processes automated instant payout for verified flight delay incidents
(define-public (process-automatic-delay-payout (claim-id uint))
  (begin
    (asserts! (is-valid-claim-identifier claim-id) ERR-INVALID-CLAIM-PARAMETERS)
    
    (let
      (
        (claim-data (unwrap! (map-get? insurance-claims { claim-identifier: claim-id }) ERR-INVALID-CLAIM-PARAMETERS))
        (payout-amount (get claim-amount claim-data))
      )
      (asserts! (is-eq (get incident-category claim-data) incident-type-flight-delay) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get claim-status claim-data) claim-status-pending) ERR-ALREADY-PROCESSED)
      (asserts! (>= (var-get contract-treasury-balance) payout-amount) ERR-INSUFFICIENT-FUNDS)
      
      (map-set insurance-claims
        { claim-identifier: claim-id }
        (merge claim-data {
          claim-status: claim-status-paid,
          processing-block-height: (some block-height),
          processing-authority: (some (as-contract tx-sender))
        })
      )
      
      (try! (as-contract (stx-transfer? payout-amount tx-sender (get claimant-address claim-data))))
      (var-set contract-treasury-balance (- (var-get contract-treasury-balance) payout-amount))
      (var-set total-claims-disbursed (+ (var-get total-claims-disbursed) payout-amount))
      
      (ok payout-amount)
    )
  )
)

;; Cancels active policy before trip departure with partial premium refund
(define-public (cancel-active-policy (policy-id uint))
  (begin
    (asserts! (is-valid-policy-identifier policy-id) ERR-INVALID-POLICY-PARAMETERS)
    
    (let
      (
        (policy-data (unwrap! (map-get? travel-insurance-policies { policy-identifier: policy-id }) ERR-INVALID-POLICY-PARAMETERS))
        (current-block block-height)
        (refund-amount (/ (get premium-paid policy-data) u2))
      )
      (asserts! (is-eq tx-sender (get policyholder-address policy-data)) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get policy-status policy-data) policy-state-active) ERR-INACTIVE-POLICY)
      (asserts! (> (get trip-departure-block policy-data) current-block) ERR-POLICY-EXPIRED)
      
      (map-set travel-insurance-policies
        { policy-identifier: policy-id }
        (merge policy-data { policy-status: policy-state-cancelled })
      )
      
      (try! (as-contract (stx-transfer? refund-amount tx-sender (get policyholder-address policy-data))))
      (var-set contract-treasury-balance (- (var-get contract-treasury-balance) refund-amount))
      
      (ok refund-amount)
    )
  )
)

;; Deposits additional funds into contract treasury reserve
(define-public (deposit-treasury-funds (deposit-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-positive-amount deposit-amount) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
    (var-set contract-treasury-balance (+ (var-get contract-treasury-balance) deposit-amount))
    (ok deposit-amount)
  )
)

;; Grants claim processing authority to specified address
(define-public (grant-processor-authorization (processor-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-processor-address processor-address) ERR-INVALID-PARAMETER)
    (map-set claim-processor-authorization { processor-address: processor-address } { is-authorized: true })
    (ok true)
  )
)

;; Revokes claim processing authority from specified address
(define-public (revoke-processor-authorization (processor-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-processor-address processor-address) ERR-INVALID-PARAMETER)
    (map-set claim-processor-authorization { processor-address: processor-address } { is-authorized: false })
    (ok true)
  )
)

;; Retrieves complete policy information for specified identifier
(define-read-only (fetch-policy-details (policy-id uint))
  (if (is-valid-policy-identifier policy-id)
    (map-get? travel-insurance-policies { policy-identifier: policy-id })
    none
  )
)

;; Retrieves complete claim information for specified identifier
(define-read-only (fetch-claim-details (claim-id uint))
  (if (is-valid-claim-identifier claim-id)
    (map-get? insurance-claims { claim-identifier: claim-id })
    none
  )
)

;; Retrieves all policy identifiers owned by specified user address
(define-read-only (fetch-user-policy-list (user-address principal))
  (map-get? policyholder-policy-registry { policyholder-address: user-address })
)

;; Retrieves all claim identifiers associated with specified policy
(define-read-only (fetch-policy-claim-list (policy-id uint))
  (if (is-valid-policy-identifier policy-id)
    (map-get? policy-claim-registry { policy-identifier: policy-id })
    none
  )
)

;; Retrieves comprehensive protocol statistics and financial metrics
(define-read-only (fetch-protocol-statistics)
  {
    total-policies-issued: (var-get next-policy-identifier),
    total-claims-submitted: (var-get next-claim-identifier),
    total-premiums-collected: (var-get total-premiums-collected),
    total-claims-paid: (var-get total-claims-disbursed),
    current-treasury-balance: (var-get contract-treasury-balance)
  }
)

;; Retrieves coverage percentage rates for specified tier
(define-read-only (fetch-tier-coverage-rates (tier-value uint))
  (if (is-valid-tier-selection tier-value)
    (map-get? tier-coverage-percentages { coverage-tier: tier-value })
    none
  )
)

;; Calculates premium quote estimate for specified policy parameters
(define-read-only (calculate-premium-quote (coverage-value uint) (departure-block uint) (return-block uint) (tier-value uint))
  (if (and 
        (is-valid-coverage-amount coverage-value)
        (is-valid-tier-selection tier-value)
        (are-valid-trip-dates departure-block return-block))
    (let
      (
        (trip-duration-days (/ (- return-block departure-block) blockchain-blocks-per-day))
      )
      (ok (compute-premium-cost coverage-value trip-duration-days tier-value))
    )
    ERR-INVALID-POLICY-PARAMETERS
  )
)

;; Verifies if specified address has active claim processing authorization
(define-read-only (check-processor-authorization (processor-address principal))
  (default-to false (get is-authorized (map-get? claim-processor-authorization { processor-address: processor-address })))
)