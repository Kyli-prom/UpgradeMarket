;; title: UpgradeMarket
;; version: 1.0.0
;; summary: A protocol for funding bounties on smart contract upgrade proposals
;; description: Users can create bounties for contract upgrades, contribute funds to existing bounties,
;;              submit proposals, and claim rewards when proposals are accepted.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_BOUNTY_NOT_FOUND (err u101))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_BOUNTY_CLOSED (err u104))
(define-constant ERR_PROPOSAL_ALREADY_EXISTS (err u105))
(define-constant ERR_INSUFFICIENT_FUNDS (err u106))
(define-constant ERR_ALREADY_CLAIMED (err u107))
(define-constant ERR_INVALID_STATUS (err u108))

;; Data Variables
(define-data-var bounty-nonce uint u0)
(define-data-var proposal-nonce uint u0)

;; Data Maps

;; Bounty structure: stores information about each bounty
(define-map bounties
    uint
    {
        creator: principal,
        contract-name: (string-ascii 128),
        description: (string-utf8 500),
        total-funds: uint,
        status: (string-ascii 20), ;; "open", "closed", "completed"
        accepted-proposal: (optional uint),
        created-at: uint
    }
)

;; Proposal structure: stores upgrade proposals submitted for bounties
(define-map proposals
    uint
    {
        bounty-id: uint,
        proposer: principal,
        description: (string-utf8 500),
        implementation-details: (string-utf8 1000),
        status: (string-ascii 20), ;; "pending", "accepted", "rejected"
        submitted-at: uint
    }
)

;; Track contributions by user to each bounty
(define-map contributions
    {bounty-id: uint, contributor: principal}
    {amount: uint}
)

;; Track total contributions per user across all bounties
(define-map user-total-contributions
    principal
    {total: uint}
)

;; Public Functions

;; Create a new bounty for a contract upgrade
(define-public (create-bounty (contract-name (string-ascii 128))
                              (description (string-utf8 500))
                              (initial-funding uint))
    (let
        (
            (bounty-id (var-get bounty-nonce))
        )
        ;; Validate initial funding
        (asserts! (> initial-funding u0) ERR_INVALID_AMOUNT)

        ;; Transfer initial funding from creator to contract
        (try! (stx-transfer? initial-funding tx-sender (as-contract tx-sender)))

        ;; Create the bounty
        (map-set bounties bounty-id
            {
                creator: tx-sender,
                contract-name: contract-name,
                description: description,
                total-funds: initial-funding,
                status: "open",
                accepted-proposal: none,
                created-at: stacks-block-height
            }
        )

        ;; Record the creator's contribution
        (map-set contributions
            {bounty-id: bounty-id, contributor: tx-sender}
            {amount: initial-funding}
        )

        ;; Update user's total contributions
        (update-user-contributions tx-sender initial-funding)

        ;; Increment bounty nonce
        (var-set bounty-nonce (+ bounty-id u1))

        (ok bounty-id)
    )
)

;; Contribute funds to an existing bounty
(define-public (contribute-to-bounty (bounty-id uint) (amount uint))
    (let
        (
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
            (current-contribution (default-to {amount: u0}
                (map-get? contributions {bounty-id: bounty-id, contributor: tx-sender})))
        )
        ;; Validate amount
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        ;; Check bounty is open
        (asserts! (is-eq (get status bounty) "open") ERR_BOUNTY_CLOSED)

        ;; Transfer funds from contributor to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update bounty total funds
        (map-set bounties bounty-id
            (merge bounty {total-funds: (+ (get total-funds bounty) amount)})
        )

        ;; Update contributor's contribution to this bounty
        (map-set contributions
            {bounty-id: bounty-id, contributor: tx-sender}
            {amount: (+ (get amount current-contribution) amount)}
        )

        ;; Update user's total contributions
        (update-user-contributions tx-sender amount)

        (ok true)
    )
)

;; Submit a proposal for a bounty
(define-public (submit-proposal (bounty-id uint)
                                (description (string-utf8 500))
                                (implementation-details (string-utf8 1000)))
    (let
        (
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
            (proposal-id (var-get proposal-nonce))
        )
        ;; Check bounty is open
        (asserts! (is-eq (get status bounty) "open") ERR_BOUNTY_CLOSED)

        ;; Create the proposal
        (map-set proposals proposal-id
            {
                bounty-id: bounty-id,
                proposer: tx-sender,
                description: description,
                implementation-details: implementation-details,
                status: "pending",
                submitted-at: stacks-block-height
            }
        )

        ;; Increment proposal nonce
        (var-set proposal-nonce (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Accept a proposal (only bounty creator can do this)
(define-public (accept-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (bounty-id (get bounty-id proposal))
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
        )
        ;; Only bounty creator can accept proposals
        (asserts! (is-eq tx-sender (get creator bounty)) ERR_UNAUTHORIZED)

        ;; Check bounty is open
        (asserts! (is-eq (get status bounty) "open") ERR_BOUNTY_CLOSED)

        ;; Check proposal is pending
        (asserts! (is-eq (get status proposal) "pending") ERR_INVALID_STATUS)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal {status: "accepted"})
        )

        ;; Update bounty status and link accepted proposal
        (map-set bounties bounty-id
            (merge bounty
                {
                    status: "completed",
                    accepted-proposal: (some proposal-id)
                }
            )
        )

        (ok true)
    )
)

;; Claim reward for accepted proposal
(define-public (claim-reward (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (bounty-id (get bounty-id proposal))
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
        )
        ;; Only proposer can claim
        (asserts! (is-eq tx-sender (get proposer proposal)) ERR_UNAUTHORIZED)

        ;; Check proposal is accepted
        (asserts! (is-eq (get status proposal) "accepted") ERR_INVALID_STATUS)

        ;; Check bounty is completed
        (asserts! (is-eq (get status bounty) "completed") ERR_INVALID_STATUS)

        ;; Transfer funds from contract to proposer
        (try! (as-contract (stx-transfer? (get total-funds bounty) tx-sender (get proposer proposal))))

        ;; Update bounty to mark funds as claimed (set to 0)
        (map-set bounties bounty-id
            (merge bounty {total-funds: u0})
        )

        (ok true)
    )
)

;; Close a bounty (only creator can do this if no proposal accepted)
(define-public (close-bounty (bounty-id uint))
    (let
        (
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
        )
        ;; Only bounty creator can close
        (asserts! (is-eq tx-sender (get creator bounty)) ERR_UNAUTHORIZED)

        ;; Check bounty is open
        (asserts! (is-eq (get status bounty) "open") ERR_BOUNTY_CLOSED)

        ;; Update bounty status
        (map-set bounties bounty-id
            (merge bounty {status: "closed"})
        )

        (ok true)
    )
)

;; Reject a proposal (only bounty creator can do this)
(define-public (reject-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (bounty-id (get bounty-id proposal))
            (bounty (unwrap! (map-get? bounties bounty-id) ERR_BOUNTY_NOT_FOUND))
        )
        ;; Only bounty creator can reject proposals
        (asserts! (is-eq tx-sender (get creator bounty)) ERR_UNAUTHORIZED)

        ;; Check proposal is pending
        (asserts! (is-eq (get status proposal) "pending") ERR_INVALID_STATUS)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal {status: "rejected"})
        )

        (ok true)
    )
)

;; Read-only Functions

;; Get bounty details
(define-read-only (get-bounty (bounty-id uint))
    (ok (map-get? bounties bounty-id))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get user's contribution to a specific bounty
(define-read-only (get-contribution (bounty-id uint) (contributor principal))
    (ok (map-get? contributions {bounty-id: bounty-id, contributor: contributor}))
)

;; Get user's total contributions across all bounties
(define-read-only (get-user-total-contributions (user principal))
    (ok (map-get? user-total-contributions user))
)

;; Get current bounty nonce (total number of bounties created)
(define-read-only (get-bounty-count)
    (ok (var-get bounty-nonce))
)

;; Get current proposal nonce (total number of proposals submitted)
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Private Functions

;; Update user's total contributions
(define-private (update-user-contributions (user principal) (amount uint))
    (let
        (
            (current-total (default-to {total: u0} (map-get? user-total-contributions user)))
        )
        (map-set user-total-contributions user
            {total: (+ (get total current-total) amount)}
        )
        true
    )
)
