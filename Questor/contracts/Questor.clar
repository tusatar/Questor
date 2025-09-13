;; Questor Smart Contract
;; A decentralized bounty reward platform for freelancers and project owners

;; Constants
(define-constant quest-master tx-sender)
(define-constant err-quest-master-only (err u400))
(define-constant err-invalid-reward-amount (err u401))
(define-constant err-insufficient-treasury (err u402))
(define-constant err-bounty-not-found (err u403))
(define-constant err-already-collected (err u404))
(define-constant err-permission-denied (err u405))

;; Data Variables
(define-data-var platform-cut-percentage uint u350) ;; 3.5% = 350 basis points
(define-data-var total-bounties-posted uint u0)
(define-data-var total-platform-cuts uint u0)
(define-data-var quest-board-active bool true)

;; Data Maps
(define-map bounty-quests
  { quest-id: uint }
  {
    client: principal,
    freelancer: principal,
    reward-amount: uint,
    quest-description: (string-ascii 280),
    posted-at: uint,
    collected: bool
  }
)

(define-map freelancer-quest-count principal uint)
(define-map freelancer-total-earnings principal uint)
(define-map client-total-posted principal uint)

;; Private Functions
(define-private (get-next-quest-id)
  (+ (var-get total-bounties-posted) u1)
)

(define-private (calculate-platform-cut (reward-amount uint))
  (/ (* reward-amount (var-get platform-cut-percentage)) u10000)
)

(define-private (calculate-freelancer-payout (reward-amount uint))
  (- reward-amount (calculate-platform-cut reward-amount))
)

;; Read-only Functions
(define-read-only (get-bounty-quest-info (quest-id uint))
  (map-get? bounty-quests { quest-id: quest-id })
)

(define-read-only (get-freelancer-quest-count (freelancer principal))
  (default-to u0 (map-get? freelancer-quest-count freelancer))
)

(define-read-only (get-freelancer-total-earnings (freelancer principal))
  (default-to u0 (map-get? freelancer-total-earnings freelancer))
)

(define-read-only (get-client-total-posted (client principal))
  (default-to u0 (map-get? client-total-posted client))
)

(define-read-only (get-platform-cut-percentage)
  (var-get platform-cut-percentage)
)

(define-read-only (get-total-bounties-posted)
  (var-get total-bounties-posted)
)

(define-read-only (get-total-platform-cuts)
  (var-get total-platform-cuts)
)

(define-read-only (is-quest-board-active)
  (var-get quest-board-active)
)

(define-read-only (get-treasury-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Public Functions
(define-public (post-bounty-quest (freelancer principal) (reward-amount uint) (quest-description (string-ascii 280)))
  (let
    (
      (quest-id (get-next-quest-id))
      (platform-cut (calculate-platform-cut reward-amount))
      (freelancer-payout (calculate-freelancer-payout reward-amount))
    )
    (asserts! (var-get quest-board-active) (err u406))
    (asserts! (> reward-amount u0) err-invalid-reward-amount)
    (asserts! (>= (stx-get-balance tx-sender) reward-amount) err-insufficient-treasury)
    (asserts! (not (is-eq tx-sender freelancer)) (err u407))
    
    ;; Transfer STX from client to contract
    (try! (stx-transfer? reward-amount tx-sender (as-contract tx-sender)))
    
    ;; Store bounty quest details
    (map-set bounty-quests
      { quest-id: quest-id }
      {
        client: tx-sender,
        freelancer: freelancer,
        reward-amount: reward-amount,
        quest-description: quest-description,
        posted-at: burn-block-height,
        collected: false
      }
    )
    
    ;; Update freelancer statistics
    (map-set freelancer-quest-count freelancer (+ (get-freelancer-quest-count freelancer) u1))
    (map-set freelancer-total-earnings freelancer (+ (get-freelancer-total-earnings freelancer) freelancer-payout))
    (map-set client-total-posted tx-sender (+ (get-client-total-posted tx-sender) reward-amount))
    
    ;; Update contract statistics
    (var-set total-bounties-posted quest-id)
    (var-set total-platform-cuts (+ (var-get total-platform-cuts) platform-cut))
    
    (print {
      event: "bounty-quest-posted",
      quest-id: quest-id,
      client: tx-sender,
      freelancer: freelancer,
      reward-amount: reward-amount,
      freelancer-payout: freelancer-payout,
      platform-cut: platform-cut,
      quest-description: quest-description
    })
    
    (ok quest-id)
  )
)

(define-public (collect-bounty-reward (quest-id uint))
  (let
    (
      (quest-info (unwrap! (get-bounty-quest-info quest-id) err-bounty-not-found))
      (freelancer (get freelancer quest-info))
      (reward-amount (get reward-amount quest-info))
      (collected (get collected quest-info))
      (platform-cut (calculate-platform-cut reward-amount))
      (freelancer-payout (calculate-freelancer-payout reward-amount))
    )
    (asserts! (is-eq tx-sender freelancer) err-permission-denied)
    (asserts! (not collected) err-already-collected)
    
    ;; Transfer payout to freelancer
    (try! (as-contract (stx-transfer? freelancer-payout tx-sender freelancer)))
    
    ;; Mark bounty as collected
    (map-set bounty-quests
      { quest-id: quest-id }
      (merge quest-info { collected: true })
    )
    
    (print {
      event: "bounty-reward-collected",
      quest-id: quest-id,
      freelancer: freelancer,
      payout: freelancer-payout
    })
    
    (ok freelancer-payout)
  )
)

(define-public (batch-collect-bounty-rewards (quest-ids (list 50 uint)))
  (let
    (
      (results (map collect-bounty-reward quest-ids))
    )
    (fold check-collection-result results (ok u0))
  )
)

(define-private (check-collection-result (result (response uint uint)) (acc (response uint uint)))
  (match result
    success (match acc
      acc-success (ok (+ success acc-success))
      acc-error (err acc-error)
    )
    error (err error)
  )
)

;; Admin Functions
(define-public (modify-platform-cut-percentage (new-cut uint))
  (begin
    (asserts! (is-eq tx-sender quest-master) err-quest-master-only)
    (asserts! (<= new-cut u1000) (err u408)) ;; Max 10%
    (var-set platform-cut-percentage new-cut)
    (print { event: "platform-cut-percentage-modified", new-cut: new-cut })
    (ok true)
  )
)

(define-public (disable-quest-board)
  (begin
    (asserts! (is-eq tx-sender quest-master) err-quest-master-only)
    (var-set quest-board-active false)
    (print { event: "quest-board-disabled" })
    (ok true)
  )
)

(define-public (enable-quest-board)
  (begin
    (asserts! (is-eq tx-sender quest-master) err-quest-master-only)
    (var-set quest-board-active true)
    (print { event: "quest-board-enabled" })
    (ok true)
  )
)

(define-public (harvest-platform-cuts)
  (let
    (
      (cuts-to-harvest (var-get total-platform-cuts))
    )
    (asserts! (is-eq tx-sender quest-master) err-quest-master-only)
    (asserts! (> cuts-to-harvest u0) (err u409))
    
    (try! (as-contract (stx-transfer? cuts-to-harvest tx-sender quest-master)))
    (var-set total-platform-cuts u0)
    
    (print {
      event: "platform-cuts-harvested",
      amount: cuts-to-harvest,
      recipient: quest-master
    })
    
    (ok cuts-to-harvest)
  )
)

;; Emergency function to withdraw all funds (only quest master)
(define-public (emergency-treasury-drain)
  (let
    (
      (treasury-balance (get-treasury-balance))
    )
    (asserts! (is-eq tx-sender quest-master) err-quest-master-only)
    (asserts! (> treasury-balance u0) (err u410))
    
    (try! (as-contract (stx-transfer? treasury-balance tx-sender quest-master)))
    
    (print {
      event: "emergency-treasury-drain",
      amount: treasury-balance,
      recipient: quest-master
    })
    
    (ok treasury-balance)
  )
)