;; SIP-009 NFT Trait (canonical minimal interface)
;; This trait is included inline so the contract is self-contained for deployment.
(define-trait nft-trait
  (
    ;; Return the owner of a token-id as an optional principal
    (get-owner (uint) (response (optional principal) uint))
    ;; Return an optional token URI (string-ascii 256 is a common choice)
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    ;; Return the last minted token id
    (get-last-token-id () (response uint uint))
    ;; Transfer should be a public function compatible with SIP-009 transfer semantics
    (transfer (uint principal principal) (response bool uint))
  ))

;; The trait is defined inline above; functions below implement the trait's behavior.

;; Error constants for better readability and frontend mapping
(define-constant ERR-DUPLICATE-ENTRY (err u100))
(define-constant ERR-INVALID-STEPS (err u101))
(define-constant ERR-INVALID-CALORIES (err u102))
(define-constant ERR-INVALID-ACTIVE-TIME (err u103))
(define-constant ERR-INVALID-PROTEIN (err u104))
(define-constant ERR-NFT-MINT-FAILED (err u105))
(define-constant ERR-INVALID-CHALLENGE (err u106))
(define-constant ERR-OWNER-ONLY (err u107))
(define-constant ERR-NOT-TOKEN-OWNER (err u108))
(define-constant ERR-INVALID-DATE (err u109))

;; Define a map for daily progress (steps, calories, active time)
(define-map user-daily-progress 
  { user: principal, date: uint } 
  { steps: uint, calories: uint, active-time: uint }
)

;; Define a map for nutrition intake
(define-map user-nutrition 
  { user: principal, date: uint } 
  { protein: uint, total-calories: uint }
)

(define-map user-last-date principal uint)

;; Define a map for tracking user streaks
(define-map user-streaks principal uint)

;; Define a map for challenge participation (e.g., "Monthly Challenge")
(define-map user-challenges principal bool)

;; Define an NFT for achievements
(define-non-fungible-token fitness-achievement-nft uint)

;; Track the last NFT ID
(define-data-var last-nft-id uint u0)

;; Helper function to get current date (simplified; in practice, use an oracle or block height approximation)
(define-private (get-current-date)
  u20251003 ;; Hardcoded numeric date YYYYMMDD for demo; replace with dynamic logic in production
)

;; SIP-009 Required Read-Only Functions

(define-read-only (get-last-token-id)
  (ok (var-get last-nft-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok none) ;; Return none if no metadata URI; can be updated to return a string if metadata exists
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? fitness-achievement-nft token-id))
)

;; SIP-009 Required Public Function

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    ;; tx-sender must match the sender parameter
    (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
    ;; ensure token has an owner and validate it before transfer
    (let ((maybe-owner (nft-get-owner? fitness-achievement-nft token-id)))
      (asserts! (is-some maybe-owner) ERR-NOT-TOKEN-OWNER)
      (let ((owner (unwrap! maybe-owner ERR-NOT-TOKEN-OWNER)))
        (asserts! (is-eq owner sender) ERR-NOT-TOKEN-OWNER)
  ;; nft-transfer? returns (ok true) or (err uX) - assert success
        (let ((transfer-res (nft-transfer? fitness-achievement-nft token-id sender recipient)))
          (asserts! (is-ok transfer-res) ERR-NOT-TOKEN-OWNER)
          transfer-res))))
)

;; Public function to record progress from dashboard data with error handling
(define-public (record-daily-progress (steps uint) (calories uint) (active-time uint) (protein uint) (challenge-opt (optional bool)) (date-opt (optional uint)))
  (let (
        (user tx-sender)
        ;; Use the provided numeric date (YYYYMMDD) when present, otherwise fall back to contract current-date
        (date (default-to (get-current-date) date-opt))
        (current-streak (default-to u0 (map-get? user-streaks user)))
       )

    ;; Basic validations
    (asserts! (>= steps u0) ERR-INVALID-STEPS)
    (asserts! (>= calories u0) ERR-INVALID-CALORIES)
    (asserts! (>= active-time u0) ERR-INVALID-ACTIVE-TIME)
    (asserts! (>= protein u0) ERR-INVALID-PROTEIN)
    (asserts! (>= date u1) ERR-INVALID-DATE)

  ;; Handle optional challenge flag if provided
  (if (is-some challenge-opt)
    (let ((challenge (unwrap! challenge-opt ERR-INVALID-CHALLENGE)))
      (begin
      (if challenge
        (map-set user-challenges user true)
        (map-delete user-challenges user))
      true))
    true)

    ;; Prevent duplicate entries for the same date
    (asserts! (is-none (map-get? user-daily-progress { user: user, date: date })) ERR-DUPLICATE-ENTRY)

    ;; Store progress and nutrition
    (map-set user-daily-progress { user: user, date: date } { steps: steps, calories: calories, active-time: active-time })
    (map-set user-nutrition { user: user, date: date } { protein: protein, total-calories: calories })

    ;; Update streak: only increment if date == prevDate + 1
    (let ((maybe-prev (map-get? user-last-date user)))
      (if (is-some maybe-prev)
          (let ((prev (unwrap! maybe-prev ERR-INVALID-DATE))
                (new-streak (if (is-eq (- date prev) u1) (+ current-streak u1) u1)))
            (map-set user-streaks user new-streak)
            (map-set user-last-date user date)
            (if (>= new-streak u7)
                (let ((nft-id (+ (var-get last-nft-id) u1)))
                  (let ((mint-res (nft-mint? fitness-achievement-nft nft-id user)))
                    (if (is-ok mint-res)
                        (begin (var-set last-nft-id nft-id) (ok true))
                        ERR-NFT-MINT-FAILED)))
                (ok true)))
          ;; No previous date recorded: start streak at 1
          (begin
            (map-set user-streaks user u1)
            (map-set user-last-date user date)
            (ok true)))))
)

;; Read-only function to get progress history for streak validation
;; Read-only function to get progress history for streak validation
(define-read-only (get-progress-history (user principal) (date uint))
  (map-get? user-daily-progress { user: user, date: date })
)