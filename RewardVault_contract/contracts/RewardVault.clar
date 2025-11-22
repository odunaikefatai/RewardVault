;; title: RewardVault
;; version: 1.0.0
;; summary: Decentralized profit-sharing platform with tokenized reward claims
;; description: Enables profit-sharing decisions and investor payout approvals
;; through tokenized reward claims and automated distribution mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-already-claimed (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-proposal-not-found (err u105))
(define-constant err-proposal-not-approved (err u106))
(define-constant err-proposal-expired (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-invalid-investor (err u109))

;; data vars
(define-data-var total-vault-balance uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var minimum-approval-threshold uint u60) ;; 60% approval required

;; data maps
;; Track investor stakes/shares
(define-map investors
    principal
    {
        stake: uint,
        total-claimed: uint,
        is-active: bool
    }
)

;; Track reward distribution proposals
(define-map distribution-proposals
    uint ;; proposal-id
    {
        proposer: principal,
        total-amount: uint,
        created-at: uint,
        expires-at: uint,
        approved: bool,
        executed: bool,
        yes-votes: uint,
        no-votes: uint
    }
)

;; Track votes on proposals
(define-map proposal-votes
    {proposal-id: uint, voter: principal}
    bool ;; true = yes, false = no
)

;; Track individual reward claims
(define-map reward-claims
    {investor: principal, proposal-id: uint}
    {
        amount: uint,
        claimed: bool
    }
)

;; Track total stakes for calculating proportions
(define-data-var total-stakes uint u0)

;; public functions

;; Register as an investor with an initial stake
(define-public (register-investor (stake uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (> stake u0) err-invalid-amount)
        (asserts! (is-none (map-get? investors caller)) err-not-authorized)

        (map-set investors caller {
            stake: stake,
            total-claimed: u0,
            is-active: true
        })

        (var-set total-stakes (+ (var-get total-stakes) stake))
        (ok true)
    )
)

;; Update investor stake
(define-public (update-stake (new-stake uint))
    (let
        (
            (caller tx-sender)
            (investor-data (unwrap! (map-get? investors caller) err-invalid-investor))
            (old-stake (get stake investor-data))
        )
        (asserts! (> new-stake u0) err-invalid-amount)

        (map-set investors caller (merge investor-data {stake: new-stake}))

        ;; Update total stakes
        (var-set total-stakes (+ (- (var-get total-stakes) old-stake) new-stake))
        (ok true)
    )
)

;; Deposit funds into the vault (only owner)
(define-public (deposit-to-vault (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update vault balance
        (var-set total-vault-balance (+ (var-get total-vault-balance) amount))
        (ok true)
    )
)

;; Create a distribution proposal
(define-public (create-distribution-proposal (total-amount uint) (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
            (caller tx-sender)
        )
        (asserts! (is-some (map-get? investors caller)) err-not-authorized)
        (asserts! (> total-amount u0) err-invalid-amount)
        (asserts! (<= total-amount (var-get total-vault-balance)) err-insufficient-balance)

        (map-set distribution-proposals proposal-id {
            proposer: caller,
            total-amount: total-amount,
            created-at: stacks-block-height,
            expires-at: (+ stacks-block-height duration),
            approved: false,
            executed: false,
            yes-votes: u0,
            no-votes: u0
        })

        (var-set proposal-nonce proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a distribution proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? distribution-proposals proposal-id) err-proposal-not-found))
            (investor-data (unwrap! (map-get? investors caller) err-not-authorized))
            (stake (get stake investor-data))
        )
        ;; Check if proposal is still active
        (asserts! (< stacks-block-height (get expires-at proposal)) err-proposal-expired)
        (asserts! (not (get executed proposal)) err-not-authorized)

        ;; Check if already voted
        (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: caller}))
                  err-already-voted)

        ;; Record vote
        (map-set proposal-votes {proposal-id: proposal-id, voter: caller} vote)

        ;; Update vote counts based on stake
        (if vote
            (map-set distribution-proposals proposal-id
                (merge proposal {yes-votes: (+ (get yes-votes proposal) stake)}))
            (map-set distribution-proposals proposal-id
                (merge proposal {no-votes: (+ (get no-votes proposal) stake)}))
        )

        (ok true)
    )
)

;; Finalize proposal (approve if threshold met)
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? distribution-proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (approval-percentage (if (> total-votes u0)
                                    (/ (* (get yes-votes proposal) u100) total-votes)
                                    u0))
        )
        ;; Check if voting period has ended
        (asserts! (>= stacks-block-height (get expires-at proposal)) err-not-authorized)
        (asserts! (not (get executed proposal)) err-not-authorized)

        ;; Check if approval threshold is met
        (if (>= approval-percentage (var-get minimum-approval-threshold))
            (begin
                (map-set distribution-proposals proposal-id
                    (merge proposal {approved: true}))
                (ok true))
            (ok false))
    )
)

;; Claim rewards from an approved proposal
(define-public (claim-rewards (proposal-id uint))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? distribution-proposals proposal-id) err-proposal-not-found))
            (investor-data (unwrap! (map-get? investors caller) err-invalid-investor))
            (investor-stake (get stake investor-data))
            (total-amount (get total-amount proposal))
            (reward-amount (/ (* total-amount investor-stake) (var-get total-stakes)))
        )
        ;; Check if proposal is approved
        (asserts! (get approved proposal) err-proposal-not-approved)

        ;; Check if already claimed
        (asserts! (is-none (map-get? reward-claims {investor: caller, proposal-id: proposal-id}))
                  err-already-claimed)

        ;; Check vault has sufficient balance
        (asserts! (<= reward-amount (var-get total-vault-balance)) err-insufficient-balance)

        ;; Record claim
        (map-set reward-claims {investor: caller, proposal-id: proposal-id} {
            amount: reward-amount,
            claimed: true
        })

        ;; Transfer rewards
        (try! (as-contract (stx-transfer? reward-amount tx-sender caller)))

        ;; Update vault balance and investor total claimed
        (var-set total-vault-balance (- (var-get total-vault-balance) reward-amount))
        (map-set investors caller
            (merge investor-data {total-claimed: (+ (get total-claimed investor-data) reward-amount)}))

        (ok reward-amount)
    )
)

;; Update minimum approval threshold (only owner)
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-amount)
        (var-set minimum-approval-threshold new-threshold)
        (ok true)
    )
)

;; read only functions

;; Get vault balance
(define-read-only (get-vault-balance)
    (ok (var-get total-vault-balance))
)

;; Get investor details
(define-read-only (get-investor (investor principal))
    (ok (map-get? investors investor))
)

;; Get total stakes
(define-read-only (get-total-stakes)
    (ok (var-get total-stakes))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? distribution-proposals proposal-id))
)

;; Get vote status for a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? proposal-votes {proposal-id: proposal-id, voter: voter}))
)

;; Get claim status
(define-read-only (get-claim-status (investor principal) (proposal-id uint))
    (ok (map-get? reward-claims {investor: investor, proposal-id: proposal-id}))
)

;; Calculate potential reward for an investor
(define-read-only (calculate-reward (investor principal) (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? distribution-proposals proposal-id) err-proposal-not-found))
            (investor-data (unwrap! (map-get? investors investor) err-invalid-investor))
            (investor-stake (get stake investor-data))
            (total-amount (get total-amount proposal))
            (total-current-stakes (var-get total-stakes))
        )
        (if (> total-current-stakes u0)
            (ok (/ (* total-amount investor-stake) total-current-stakes))
            (ok u0))
    )
)

;; Get current approval threshold
(define-read-only (get-approval-threshold)
    (ok (var-get minimum-approval-threshold))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)
