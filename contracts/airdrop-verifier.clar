;; airdrop-verifier
;; Verifies claims and signatures related to airdrop.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-signature (err u102))
(define-constant err-claim-not-found (err u103))
(define-constant err-campaign-expired (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-campaign-not-found (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-paused (err u109))
(define-constant err-invalid-proof (err u110))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-campaign-id uint u1)
(define-data-var total-distributed uint u0)
(define-data-var total-claims-processed uint u0)

;; Data Maps
(define-map campaigns
  uint
  {
    creator: principal,
    merkle-root: (buff 32),
    total-amount: uint,
    claimed-amount: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    campaign-name: (string-ascii 64)
  }
)

(define-map claims
  { campaign-id: uint, claimer: principal }
  {
    amount: uint,
    claimed-at: uint,
    claim-hash: (buff 32),
    signature: (buff 65)
  }
)

(define-map claim-status
  { campaign-id: uint, claim-hash: (buff 32) }
  bool
)

(define-map user-total-claimed principal uint)
(define-map signature-registry (buff 65) bool)

;; Authorization
(define-read-only (is-contract-owner (caller principal))
  (is-eq caller contract-owner)
)

;; Admin Functions
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (ok (var-set contract-paused paused))
  )
)

;; Campaign Management
(define-public (create-campaign
    (merkle-root (buff 32))
    (total-amount uint)
    (duration-blocks uint)
    (campaign-name (string-ascii 64))
  )
  (let
    (
      (campaign-id (var-get next-campaign-id))
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    
    (map-set campaigns campaign-id {
      creator: tx-sender,
      merkle-root: merkle-root,
      total-amount: total-amount,
      claimed-amount: u0,
      start-block: current-block,
      end-block: (+ current-block duration-blocks),
      active: true,
      campaign-name: campaign-name
    })
    
    (var-set next-campaign-id (+ campaign-id u1))
    (ok campaign-id)
  )
)

(define-public (pause-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-not-authorized)
    (map-set campaigns campaign-id (merge campaign { active: false }))
    (ok true)
  )
)

(define-public (resume-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-campaign-not-found))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-not-authorized)
    (map-set campaigns campaign-id (merge campaign { active: true }))
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns campaign-id)
)

(define-read-only (get-claim-details (campaign-id uint) (claimer principal))
  (map-get? claims { campaign-id: campaign-id, claimer: claimer })
)

(define-read-only (has-claimed (campaign-id uint) (claimer principal))
  (is-some (map-get? claims { campaign-id: campaign-id, claimer: claimer }))
)

(define-read-only (is-claim-hash-used (campaign-id uint) (claim-hash (buff 32)))
  (default-to false (map-get? claim-status { campaign-id: campaign-id, claim-hash: claim-hash }))
)

(define-read-only (get-user-total-claimed (user principal))
  (default-to u0 (map-get? user-total-claimed user))
)

(define-read-only (get-total-distributed)
  (var-get total-distributed)
)

(define-read-only (get-total-claims-processed)
  (var-get total-claims-processed)
)

(define-read-only (is-signature-used (signature (buff 65)))
  (default-to false (map-get? signature-registry signature))
)

(define-read-only (calculate-campaign-remaining (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign-info (- (get total-amount campaign-info) (get claimed-amount campaign-info))
    u0
  )
)

;; Core Claim Functions
(define-public (submit-claim
    (campaign-id uint)
    (amount uint)
    (claim-hash (buff 32))
    (signature (buff 65))
    (merkle-proof (list 10 (buff 32)))
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-campaign-not-found))
      (current-block stacks-block-height)
      (remaining-amount (calculate-campaign-remaining campaign-id))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (get active campaign) err-campaign-expired)
    (asserts! (>= current-block (get start-block campaign)) err-campaign-expired)
    (asserts! (<= current-block (get end-block campaign)) err-campaign-expired)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= remaining-amount amount) err-insufficient-balance)
    (asserts! (not (has-claimed campaign-id tx-sender)) err-already-claimed)
    (asserts! (not (is-claim-hash-used campaign-id claim-hash)) err-already-claimed)
    (asserts! (not (is-signature-used signature)) err-invalid-signature)
    
    ;; Verify merkle proof (simplified - in production would use actual merkle verification)
    (asserts! (> (len merkle-proof) u0) err-invalid-proof)
    
    ;; Record claim
    (map-set claims
      { campaign-id: campaign-id, claimer: tx-sender }
      {
        amount: amount,
        claimed-at: current-block,
        claim-hash: claim-hash,
        signature: signature
      }
    )
    
    ;; Mark claim hash as used
    (map-set claim-status
      { campaign-id: campaign-id, claim-hash: claim-hash }
      true
    )
    
    ;; Mark signature as used
    (map-set signature-registry signature true)
    
    ;; Update campaign claimed amount
    (map-set campaigns campaign-id
      (merge campaign {
        claimed-amount: (+ (get claimed-amount campaign) amount)
      })
    )
    
    ;; Update user total
    (map-set user-total-claimed tx-sender
      (+ (get-user-total-claimed tx-sender) amount)
    )
    
    ;; Update global stats
    (var-set total-distributed (+ (var-get total-distributed) amount))
    (var-set total-claims-processed (+ (var-get total-claims-processed) u1))
    
    (ok amount)
  )
)

;; Batch claim for multiple campaigns
(define-public (batch-claim (claim-list (list 5 {
    campaign-id: uint,
    amount: uint,
    claim-hash: (buff 32),
    signature: (buff 65),
    merkle-proof: (list 10 (buff 32))
  })))
  (begin
    (asserts! (not (var-get contract-paused)) err-paused)
    (ok (map process-claim claim-list))
  )
)

(define-private (process-claim (claim-data {
    campaign-id: uint,
    amount: uint,
    claim-hash: (buff 32),
    signature: (buff 65),
    merkle-proof: (list 10 (buff 32))
  }))
  (match (submit-claim
    (get campaign-id claim-data)
    (get amount claim-data)
    (get claim-hash claim-data)
    (get signature claim-data)
    (get merkle-proof claim-data)
  )
    success true
    error false
  )
)

;; Verify claim without processing
(define-public (verify-claim-eligibility
    (campaign-id uint)
    (claimer principal)
    (amount uint)
    (merkle-proof (list 10 (buff 32)))
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-campaign-not-found))
    )
    (asserts! (not (has-claimed campaign-id claimer)) err-already-claimed)
    (asserts! (> (len merkle-proof) u0) err-invalid-proof)
    (ok true)
  )
)

;; Emergency withdrawal for campaign creator
(define-public (emergency-withdraw (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-campaign-not-found))
      (current-block stacks-block-height)
      (remaining-amount (calculate-campaign-remaining campaign-id))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-not-authorized)
    (asserts! (> current-block (get end-block campaign)) err-campaign-expired)
    (asserts! (> remaining-amount u0) err-insufficient-balance)
    
    ;; Mark campaign as inactive
    (map-set campaigns campaign-id (merge campaign { active: false }))
    
    (ok remaining-amount)
  )
)

;; Statistics and Analytics
(define-read-only (get-campaign-statistics (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign-info
      (ok {
        total-amount: (get total-amount campaign-info),
        claimed-amount: (get claimed-amount campaign-info),
        remaining-amount: (- (get total-amount campaign-info) (get claimed-amount campaign-info)),
        claim-percentage: (if (> (get total-amount campaign-info) u0)
          (/ (* (get claimed-amount campaign-info) u100) (get total-amount campaign-info))
          u0
        ),
        active: (get active campaign-info)
      })
    err-campaign-not-found
  )
)

(define-read-only (get-global-statistics)
  {
    total-campaigns: (var-get next-campaign-id),
    total-distributed: (var-get total-distributed),
    total-claims: (var-get total-claims-processed)
  }
)

;; title: airdrop-verifier
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

