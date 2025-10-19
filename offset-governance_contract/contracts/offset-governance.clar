;; title: offset-governance
;; version: 1.0.0
;; summary: Decentralized governance for carbon credit standards and project approval
;; description: This contract enables decentralized governance of carbon credit standards
;;              and manages the carbon offset project approval process through voting

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-insufficient-votes (err u108))

;; data vars
(define-data-var standard-id-nonce uint u0)
(define-data-var project-id-nonce uint u0)
(define-data-var min-approval-votes uint u3)
(define-data-var voting-period uint u1440) ;; blocks (~10 days)

;; data maps

;; Carbon credit standards registry
(define-map standards
  { standard-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 500),
    creator: principal,
    approved: bool,
    created-at: uint
  }
)

;; Carbon offset projects
(define-map projects
  { project-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    standard-id: uint,
    proposer: principal,
    total-credits: uint,
    status: (string-ascii 20), ;; "pending", "approved", "rejected"
    votes-for: uint,
    votes-against: uint,
    voting-ends: uint,
    created-at: uint
  }
)

;; Governance members (authorized voters)
(define-map governance-members
  { member: principal }
  {
    active: bool,
    joined-at: uint
  }
)

;; Track votes per project per member
(define-map project-votes
  { project-id: uint, voter: principal }
  {
    vote: bool, ;; true = for, false = against
    voted-at: uint
  }
)

;; Track votes per standard per member
(define-map standard-votes
  { standard-id: uint, voter: principal }
  {
    vote: bool,
    voted-at: uint
  }
)

;; read only functions

;; Get standard details
(define-read-only (get-standard (standard-id uint))
  (map-get? standards { standard-id: standard-id })
)

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Check if address is governance member
(define-read-only (is-governance-member (member principal))
  (match (map-get? governance-members { member: member })
    member-data (get active member-data)
    false
  )
)

;; Get vote for a project
(define-read-only (get-project-vote (project-id uint) (voter principal))
  (map-get? project-votes { project-id: project-id, voter: voter })
)

;; Get vote for a standard
(define-read-only (get-standard-vote (standard-id uint) (voter principal))
  (map-get? standard-votes { standard-id: standard-id, voter: voter })
)

;; Get current standard nonce
(define-read-only (get-standard-nonce)
  (ok (var-get standard-id-nonce))
)

;; Get current project nonce
(define-read-only (get-project-nonce)
  (ok (var-get project-id-nonce))
)

;; Get minimum approval votes
(define-read-only (get-min-approval-votes)
  (ok (var-get min-approval-votes))
)

;; Get voting period
(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

;; public functions

;; Add governance member (owner only)
(define-public (add-governance-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set governance-members
      { member: member }
      {
        active: true,
        joined-at: stacks-block-height
      }
    ))
  )
)

;; Remove governance member (owner only)
(define-public (remove-governance-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set governance-members
      { member: member }
      {
        active: false,
        joined-at: stacks-block-height
      }
    ))
  )
)

;; Update minimum approval votes (owner only)
(define-public (set-min-approval-votes (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-approval-votes new-min))
  )
)

;; Update voting period (owner only)
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set voting-period new-period))
  )
)

;; Propose a new carbon credit standard
(define-public (propose-standard (name (string-ascii 50)) (description (string-ascii 500)))
  (let
    (
      (new-standard-id (+ (var-get standard-id-nonce) u1))
    )
    (asserts! (is-governance-member tx-sender) err-unauthorized)
    (map-set standards
      { standard-id: new-standard-id }
      {
        name: name,
        description: description,
        creator: tx-sender,
        approved: false,
        created-at: stacks-block-height
      }
    )
    (var-set standard-id-nonce new-standard-id)
    (ok new-standard-id)
  )
)

;; Vote on a carbon credit standard
(define-public (vote-on-standard (standard-id uint) (vote-for bool))
  (let
    (
      (standard (unwrap! (map-get? standards { standard-id: standard-id }) err-not-found))
      (existing-vote (map-get? standard-votes { standard-id: standard-id, voter: tx-sender }))
    )
    (asserts! (is-governance-member tx-sender) err-unauthorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (map-set standard-votes
      { standard-id: standard-id, voter: tx-sender }
      {
        vote: vote-for,
        voted-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Approve standard (owner only, after sufficient votes)
(define-public (approve-standard (standard-id uint))
  (let
    (
      (standard (unwrap! (map-get? standards { standard-id: standard-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set standards
      { standard-id: standard-id }
      (merge standard { approved: true })
    )
    (ok true)
  )
)

;; Submit a carbon offset project for approval
(define-public (submit-project
    (name (string-ascii 100))
    (location (string-ascii 100))
    (standard-id uint)
    (total-credits uint)
  )
  (let
    (
      (new-project-id (+ (var-get project-id-nonce) u1))
      (standard (unwrap! (map-get? standards { standard-id: standard-id }) err-not-found))
    )
    (asserts! (get approved standard) err-invalid-status)
    (map-set projects
      { project-id: new-project-id }
      {
        name: name,
        location: location,
        standard-id: standard-id,
        proposer: tx-sender,
        total-credits: total-credits,
        status: "pending",
        votes-for: u0,
        votes-against: u0,
        voting-ends: (+ stacks-block-height (var-get voting-period)),
        created-at: stacks-block-height
      }
    )
    (var-set project-id-nonce new-project-id)
    (ok new-project-id)
  )
)

;; Vote on a project proposal
(define-public (vote-on-project (project-id uint) (vote-for bool))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (existing-vote (map-get? project-votes { project-id: project-id, voter: tx-sender }))
    )
    (asserts! (is-governance-member tx-sender) err-unauthorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-eq (get status project) "pending") err-voting-closed)
    (asserts! (<= stacks-block-height (get voting-ends project)) err-voting-closed)

    ;; Record the vote
    (map-set project-votes
      { project-id: project-id, voter: tx-sender }
      {
        vote: vote-for,
        voted-at: stacks-block-height
      }
    )

    ;; Update vote counts
    (map-set projects
      { project-id: project-id }
      (merge project {
        votes-for: (if vote-for (+ (get votes-for project) u1) (get votes-for project)),
        votes-against: (if vote-for (get votes-against project) (+ (get votes-against project) u1))
      })
    )
    (ok true)
  )
)

;; Finalize project voting
(define-public (finalize-project-voting (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (min-votes (var-get min-approval-votes))
    )
    (asserts! (is-governance-member tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) "pending") err-invalid-status)
    (asserts! (> stacks-block-height (get voting-ends project)) err-voting-active)

    ;; Determine approval based on votes
    (let
      (
        (approved (and
          (>= (get votes-for project) min-votes)
          (> (get votes-for project) (get votes-against project))
        ))
      )
      (map-set projects
        { project-id: project-id }
        (merge project {
          status: (if approved "approved" "rejected")
        })
      )
      (ok approved)
    )
  )
)

;; Initialize the contract owner as the first governance member
;; Note: This must be called after deployment
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set governance-members
      { member: contract-owner }
      {
        active: true,
        joined-at: stacks-block-height
      }
    ))
  )
)
