;; School Fundraising Platform Smart Contract
;; A transparent system for tracking school donations and expenditures

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-campaign-inactive (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-campaign-exists (err u105))
(define-constant err-invalid-deadline (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-unauthorized (err u108))

;; Data Variables
(define-data-var campaign-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var expense-counter uint u0)
(define-data-var total-platform-donations uint u0)
(define-data-var total-platform-expenses uint u0)
(define-data-var total-campaigns-created uint u0)

;; Data Maps

;; Campaign storage: tracks fundraising campaigns
(define-map campaigns
  { campaign-id: uint }
  {
    school-name: (string-ascii 100),
    description: (string-utf8 500),
    target-amount: uint,
    deadline: uint,
    creator: principal,
    active: bool,
    created-at: uint,
    total-raised: uint,
    total-spent: uint
  }
)

;; Donation records: tracks all donations
(define-map donations
  { donation-id: uint }
  {
    campaign-id: uint,
    donor: principal,
    amount: uint,
    timestamp: uint
  }
)

;; Expense records: tracks all expenditures
(define-map expenses
  { expense-id: uint }
  {
    campaign-id: uint,
    amount: uint,
    description: (string-utf8 500),
    receipt: (string-utf8 500),
    authorized-by: principal,
    timestamp: uint
  }
)

;; Donor contributions per campaign
(define-map donor-campaign-totals
  { donor: principal, campaign-id: uint }
  { total-donated: uint, donation-count: uint }
)

;; Campaign balances
(define-map campaign-balances
  { campaign-id: uint }
  { available-balance: uint }
)

;; Top donor tracking
(define-map top-donors
  { donor: principal }
  { total-donated: uint, campaigns-supported: uint }
)

;; School authorization
(define-map authorized-schools
  { school-principal: principal }
  { authorized: bool, school-name: (string-ascii 100) }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if campaign exists
(define-private (campaign-exists (campaign-id uint))
  (is-some (map-get? campaigns { campaign-id: campaign-id }))
)

;; Get current block height for timestamp
(define-private (get-current-time)
  stacks-block-height
)

;; Update donor stats
(define-private (update-donor-stats (donor principal) (amount uint))
  (let
    (
      (current-stats (default-to 
        { total-donated: u0, campaigns-supported: u0 }
        (map-get? top-donors { donor: donor })
      ))
    )
    (map-set top-donors
      { donor: donor }
      {
        total-donated: (+ (get total-donated current-stats) amount),
        campaigns-supported: (get campaigns-supported current-stats)
      }
    )
  )
)

;; Update campaign raised amount
(define-private (update-campaign-raised (campaign-id uint) (amount uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
    (begin
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign { total-raised: (+ (get total-raised campaign) amount) })
      )
      (ok true)
    )
    (err false)
  )
)

;; Update campaign spent amount
(define-private (update-campaign-spent (campaign-id uint) (amount uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
    (begin
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign { total-spent: (+ (get total-spent campaign) amount) })
      )
      (ok true)
    )
    (err false)
  )
)

;; Check if campaign is active and not expired
(define-private (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign-data
      (and 
        (get active campaign-data)
        (< (get-current-time) (get deadline campaign-data))
      )
    false
  )
)

;; Public Functions

;; Authorize a school to create campaigns
(define-public (authorize-school (school principal) (school-name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-schools
      { school-principal: school }
      { authorized: true, school-name: school-name }
    ))
  )
)

;; Create a new fundraising campaign
(define-public (create-campaign 
    (school-name (string-ascii 100))
    (description (string-utf8 500))
    (target-amount uint)
    (deadline uint)
  )
  (let
    (
      (new-campaign-id (+ (var-get campaign-counter) u1))
      (current-time (get-current-time))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> target-amount u0) err-invalid-amount)
    (asserts! (> deadline current-time) err-invalid-deadline)
    (asserts! (> (len school-name) u0) err-invalid-params)
    (asserts! (> (len description) u0) err-invalid-params)
    
    (map-set campaigns
      { campaign-id: new-campaign-id }
      {
        school-name: school-name,
        description: description,
        target-amount: target-amount,
        deadline: deadline,
        creator: tx-sender,
        active: true,
        created-at: current-time,
        total-raised: u0,
        total-spent: u0
      }
    )
    
    (map-set campaign-balances
      { campaign-id: new-campaign-id }
      { available-balance: u0 }
    )
    
    (var-set campaign-counter new-campaign-id)
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    (ok new-campaign-id)
  )
)

;; Donate to a campaign
(define-public (donate-to-campaign (campaign-id uint) (amount uint))
  (let
    (
      (donation-id (+ (var-get donation-counter) u1))
      (current-time (get-current-time))
      (current-balance (default-to 
        { available-balance: u0 }
        (map-get? campaign-balances { campaign-id: campaign-id })
      ))
      (donor-stats (default-to
        { total-donated: u0, donation-count: u0 }
        (map-get? donor-campaign-totals { donor: tx-sender, campaign-id: campaign-id })
      ))
    )
    (asserts! (campaign-exists campaign-id) err-not-found)
    (asserts! (is-campaign-active campaign-id) err-campaign-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from donor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record donation
    (map-set donations
      { donation-id: donation-id }
      {
        campaign-id: campaign-id,
        donor: tx-sender,
        amount: amount,
        timestamp: current-time
      }
    )
    
    ;; Update campaign balance
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { available-balance: (+ (get available-balance current-balance) amount) }
    )
    
    ;; Update donor contribution tracking
    (map-set donor-campaign-totals
      { donor: tx-sender, campaign-id: campaign-id }
      {
        total-donated: (+ (get total-donated donor-stats) amount),
        donation-count: (+ (get donation-count donor-stats) u1)
      }
    )
    
    ;; Update campaign raised amount
    (unwrap! (update-campaign-raised campaign-id amount) err-not-found)
    
    ;; Update donor global stats
    (update-donor-stats tx-sender amount)
    
    ;; Update platform totals
    (var-set donation-counter donation-id)
    (var-set total-platform-donations (+ (var-get total-platform-donations) amount))
    
    (ok donation-id)
  )
)

;; Record an expense from campaign funds
(define-public (record-expense
    (campaign-id uint)
    (amount uint)
    (description (string-utf8 500))
    (receipt (string-utf8 500))
  )
  (let
    (
      (expense-id (+ (var-get expense-counter) u1))
      (current-time (get-current-time))
      (campaign-balance (unwrap! 
        (map-get? campaign-balances { campaign-id: campaign-id })
        err-not-found
      ))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (campaign-exists campaign-id) err-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get available-balance campaign-balance) amount) err-insufficient-balance)
    (asserts! (> (len description) u0) err-invalid-params)
    (asserts! (> (len receipt) u0) err-invalid-params)
    
    ;; Record expense
    (map-set expenses
      { expense-id: expense-id }
      {
        campaign-id: campaign-id,
        amount: amount,
        description: description,
        receipt: receipt,
        authorized-by: tx-sender,
        timestamp: current-time
      }
    )
    
    ;; Update campaign balance
    (map-set campaign-balances
      { campaign-id: campaign-id }
      { available-balance: (- (get available-balance campaign-balance) amount) }
    )
    
    ;; Update campaign spent amount
    (unwrap! (update-campaign-spent campaign-id amount) err-not-found)
    
    ;; Update platform totals
    (var-set expense-counter expense-id)
    (var-set total-platform-expenses (+ (var-get total-platform-expenses) amount))
    
    (ok expense-id)
  )
)

;; Close a campaign manually
(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (get active campaign) err-campaign-inactive)
    
    (ok (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { active: false })
    ))
  )
)

;; Read-only Functions

;; Get campaign details
(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get donation details
(define-read-only (get-donation-details (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get expense details
(define-read-only (get-expense-details (expense-id uint))
  (map-get? expenses { expense-id: expense-id })
)

;; Get campaign balance
(define-read-only (get-campaign-balance (campaign-id uint))
  (map-get? campaign-balances { campaign-id: campaign-id })
)

;; Get donor contribution to specific campaign
(define-read-only (get-donor-contribution (donor principal) (campaign-id uint))
  (map-get? donor-campaign-totals { donor: donor, campaign-id: campaign-id })
)

;; Get donor overall stats
(define-read-only (get-donor-stats (donor principal))
  (map-get? top-donors { donor: donor })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-campaigns: (var-get total-campaigns-created),
    total-donations: (var-get total-platform-donations),
    total-expenses: (var-get total-platform-expenses),
    total-donation-count: (var-get donation-counter),
    total-expense-count: (var-get expense-counter),
    net-balance: (- (var-get total-platform-donations) (var-get total-platform-expenses))
  })
)

;; Get current campaign counter
(define-read-only (get-campaign-count)
  (ok (var-get campaign-counter))
)

;; Get current donation counter
(define-read-only (get-donation-count)
  (ok (var-get donation-counter))
)

;; Get current expense counter
(define-read-only (get-expense-count)
  (ok (var-get expense-counter))
)

;; Check if school is authorized
(define-read-only (is-school-authorized (school principal))
  (default-to 
    { authorized: false, school-name: "" }
    (map-get? authorized-schools { school-principal: school })
  )
)

;; title: school-fundraiser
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

