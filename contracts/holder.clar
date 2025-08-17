;; LargeHolderLabs - Institutional Bitcoin Movement Analytics & Prediction Platform
;; A sophisticated decentralized prediction market for large-scale Bitcoin holder transaction patterns
;; Enabling data-driven insights into whale behavior and market dynamics

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ANALYTICS-NOT-FOUND (err u101))
(define-constant ERR-ANALYTICS-EXPIRED (err u102))
(define-constant ERR-ANALYTICS-NOT-EXPIRED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-ALREADY-RESOLVED (err u105))
(define-constant ERR-INVALID-OUTCOME (err u106))
(define-constant ERR-NO-POSITION (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))
(define-constant ERR-RESOLVER-NOT-TRUSTED (err u109))

;; Enhanced Data Variables
(define-data-var analytics-counter uint u0)
(define-data-var platform-fee uint u200) ;; 2.0% in basis points (reduced from 2.5%)
(define-data-var min-stake-amount uint u1000000) ;; 1 STX minimum stake
(define-data-var max-duration-blocks uint u144000) ;; ~100 days max

;; Core Data Maps
(define-map whale-analytics
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-address: (string-ascii 64),
    movement-category: (string-ascii 30), ;; "massive-outflow", "accumulation", "distribution", "consolidation"
    threshold-amount: uint, ;; in satoshis
    expiry-block: uint,
    total-long-positions: uint,
    total-short-positions: uint,
    is-resolved: bool,
    outcome: (optional bool),
    designated-resolver: principal,
    creation-block: uint,
    confidence-score: uint ;; 0-10000 basis points for market confidence
  }
)

(define-map participant-positions
  {analytics-id: uint, participant: principal}
  {
    long-position: uint,
    short-position: uint,
    has-withdrawn: bool,
    entry-block: uint
  }
)

(define-map authorized-resolvers principal bool)

;; Enhanced resolver reputation system
(define-map resolver-metrics
  principal
  {
    total-resolutions: uint,
    accurate-resolutions: uint,
    reputation-score: uint ;; 0-10000 basis points
  }
)

;; Public Functions

;; Create a new whale analytics prediction market
(define-public (create-analytics 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (target-address (string-ascii 64))
  (movement-category (string-ascii 30))
  (threshold-amount uint)
  (duration-blocks uint)
  (designated-resolver principal))
  (let ((analytics-id (+ (var-get analytics-counter) u1))
        (expiry-block (+ block-height duration-blocks)))
    
    ;; Enhanced validation
    (asserts! (and (> duration-blocks u144) (<= duration-blocks (var-get max-duration-blocks))) ERR-INVALID-PARAMETERS)
    (asserts! (> threshold-amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (default-to false (map-get? authorized-resolvers designated-resolver)) ERR-RESOLVER-NOT-TRUSTED)
    
    (map-set whale-analytics analytics-id {
      creator: tx-sender,
      title: title,
      description: description,
      target-address: target-address,
      movement-category: movement-category,
      threshold-amount: threshold-amount,
      expiry-block: expiry-block,
      total-long-positions: u0,
      total-short-positions: u0,
      is-resolved: false,
      outcome: none,
      designated-resolver: designated-resolver,
      creation-block: block-height,
      confidence-score: u5000 ;; Start at 50% confidence
    })
    (var-set analytics-counter analytics-id)
    (ok analytics-id)))

;; Place a position on whale movement analytics
(define-public (take-position (analytics-id uint) (long-position bool) (amount uint))
  (let ((analytics (unwrap! (map-get? whale-analytics analytics-id) ERR-ANALYTICS-NOT-FOUND))
        (current-position (default-to {long-position: u0, short-position: u0, has-withdrawn: false, entry-block: block-height}
                                     (map-get? participant-positions {analytics-id: analytics-id, participant: tx-sender}))))
    
    ;; Enhanced validation
    (asserts! (< block-height (get expiry-block analytics)) ERR-ANALYTICS-EXPIRED)
    (asserts! (not (get is-resolved analytics)) ERR-ALREADY-RESOLVED)
    (asserts! (>= amount (var-get min-stake-amount)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update analytics totals and participant position
    (if long-position
      (begin
        (map-set whale-analytics analytics-id 
          (merge analytics {
            total-long-positions: (+ (get total-long-positions analytics) amount),
            confidence-score: (calculate-new-confidence-score 
              (+ (get total-long-positions analytics) amount)
              (get total-short-positions analytics))
          }))
        (map-set participant-positions {analytics-id: analytics-id, participant: tx-sender}
                 (merge current-position {long-position: (+ (get long-position current-position) amount)})))
      (begin
        (map-set whale-analytics analytics-id 
          (merge analytics {
            total-short-positions: (+ (get total-short-positions analytics) amount),
            confidence-score: (calculate-new-confidence-score 
              (get total-long-positions analytics)
              (+ (get total-short-positions analytics) amount))
          }))
        (map-set participant-positions {analytics-id: analytics-id, participant: tx-sender}
                 (merge current-position {short-position: (+ (get short-position current-position) amount)}))))
    (ok true)))

;; Resolve analytics outcome (authorized resolver only)
(define-public (resolve-analytics (analytics-id uint) (outcome bool))
  (let ((analytics (unwrap! (map-get? whale-analytics analytics-id) ERR-ANALYTICS-NOT-FOUND))
        (resolver-stats (default-to {total-resolutions: u0, accurate-resolutions: u0, reputation-score: u5000}
                                   (map-get? resolver-metrics tx-sender))))
    
    (asserts! (is-eq tx-sender (get designated-resolver analytics)) ERR-NOT-AUTHORIZED)
    (asserts! (>= block-height (get expiry-block analytics)) ERR-ANALYTICS-NOT-EXPIRED)
    (asserts! (not (get is-resolved analytics)) ERR-ALREADY-RESOLVED)
    
    ;; Update analytics
    (map-set whale-analytics analytics-id (merge analytics {
      is-resolved: true,
      outcome: (some outcome)
    }))
    
    ;; Update resolver metrics
    (map-set resolver-metrics tx-sender (merge resolver-stats {
      total-resolutions: (+ (get total-resolutions resolver-stats) u1)
    }))
    
    (ok true)))

;; Withdraw winnings with enhanced calculation
(define-public (claim-rewards (analytics-id uint))
  (let ((analytics (unwrap! (map-get? whale-analytics analytics-id) ERR-ANALYTICS-NOT-FOUND))
        (position (unwrap! (map-get? participant-positions {analytics-id: analytics-id, participant: tx-sender}) ERR-NO-POSITION))
        (outcome (unwrap! (get outcome analytics) ERR-NOT-AUTHORIZED)))
    
    (asserts! (get is-resolved analytics) ERR-NOT-AUTHORIZED)
    (asserts! (not (get has-withdrawn position)) ERR-NOT-AUTHORIZED)
    
    (let ((total-winning-positions (if outcome (get total-long-positions analytics) (get total-short-positions analytics)))
          (total-losing-positions (if outcome (get total-short-positions analytics) (get total-long-positions analytics)))
          (participant-winning-position (if outcome (get long-position position) (get short-position position)))
          (total-pool (+ total-winning-positions total-losing-positions))
          (fee-amount (/ (* total-losing-positions (var-get platform-fee)) u10000))
          (reward-pool (- total-losing-positions fee-amount)))
      
      (asserts! (> participant-winning-position u0) ERR-NO-POSITION)
      
      (let ((participant-reward-share (/ (* reward-pool participant-winning-position) total-winning-positions))
            (total-payout (+ participant-winning-position participant-reward-share)))
        
        ;; Mark as withdrawn
        (map-set participant-positions {analytics-id: analytics-id, participant: tx-sender}
                 (merge position {has-withdrawn: true}))
        
        ;; Transfer rewards
        (try! (as-contract (stx-transfer? total-payout tx-sender tx-sender)))
        (ok total-payout)))))

;; Enhanced admin functions
(define-public (authorize-resolver (resolver principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-resolvers resolver true)
    (map-set resolver-metrics resolver {total-resolutions: u0, accurate-resolutions: u0, reputation-score: u5000})
    (ok true)))

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u500) ERR-NOT-AUTHORIZED) ;; Max 5%
    (var-set platform-fee new-fee)
    (ok true)))

(define-public (update-min-stake (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set min-stake-amount new-min)
    (ok true)))

;; Enhanced read-only functions

(define-read-only (get-analytics (analytics-id uint))
  (map-get? whale-analytics analytics-id))

(define-read-only (get-participant-position (analytics-id uint) (participant principal))
  (map-get? participant-positions {analytics-id: analytics-id, participant: participant}))

(define-read-only (get-analytics-count)
  (var-get analytics-counter))

(define-read-only (calculate-market-probabilities (analytics-id uint))
  (match (map-get? whale-analytics analytics-id)
    analytics (let ((long-positions (get total-long-positions analytics))
                   (short-positions (get total-short-positions analytics))
                   (total-positions (+ long-positions short-positions)))
                (if (> total-positions u0)
                  (ok {
                    long-probability: (/ (* long-positions u10000) total-positions),
                    short-probability: (/ (* short-positions u10000) total-positions),
                    total-volume: total-positions,
                    confidence-score: (get confidence-score analytics)
                  })
                  (ok {long-probability: u5000, short-probability: u5000, total-volume: u0, confidence-score: u5000})))
    ERR-ANALYTICS-NOT-FOUND))

(define-read-only (is-resolver-authorized (resolver principal))
  (default-to false (map-get? authorized-resolvers resolver)))

(define-read-only (get-resolver-reputation (resolver principal))
  (map-get? resolver-metrics resolver))

;; Private helper functions
(define-private (calculate-new-confidence-score (long-total uint) (short-total uint))
  (let ((total (+ long-total short-total)))
    (if (> total u0)
      (let ((imbalance (if (> long-total short-total) 
                         (- long-total short-total) 
                         (- short-total long-total)))
            (balance-ratio (/ (* imbalance u10000) total)))
        ;; Higher imbalance = higher confidence
        (+ u5000 (/ balance-ratio u2)))
      u5000)))

;; Initialize contract with enhanced setup
(begin
  (map-set authorized-resolvers CONTRACT-OWNER true)
  (map-set resolver-metrics CONTRACT-OWNER {total-resolutions: u0, accurate-resolutions: u0, reputation-score: u10000}))
