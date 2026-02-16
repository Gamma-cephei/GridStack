;; title: GridStack
;; version: 1.0.0
;; summary: Energy grid modernization and battery storage infrastructure exposure
;; description: A decentralized platform for managing energy grid infrastructure,
;;              battery storage allocation, renewable energy credits, and peer-to-peer energy trading

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-insufficient-capacity (err u106))
(define-constant err-battery-offline (err u107))
(define-constant err-invalid-status (err u108))

;; data vars
(define-data-var total-energy-credits uint u0)
(define-data-var total-battery-capacity uint u0)
(define-data-var total-grid-investments uint u0)
(define-data-var energy-price-per-kwh uint u100) ;; in micro-STX

;; data maps

;; User energy credit balances (in kWh)
(define-map energy-balances principal uint)

;; Battery storage units
(define-map battery-storage
  uint
  {
    owner: principal,
    capacity: uint, ;; in kWh
    available-capacity: uint,
    location: (string-ascii 100),
    status: (string-ascii 20), ;; "online", "offline", "maintenance"
    installation-date: uint
  }
)

(define-data-var next-battery-id uint u1)

;; Grid infrastructure investments
(define-map grid-investments
  uint
  {
    investor: principal,
    amount: uint, ;; in micro-STX
    infrastructure-type: (string-ascii 50), ;; "solar", "wind", "transmission", "storage"
    location: (string-ascii 100),
    timestamp: uint,
    active: bool
  }
)

(define-data-var next-investment-id uint u1)

;; Energy allocation records (who stores energy where)
(define-map energy-allocations
  {user: principal, battery-id: uint}
  {
    allocated-energy: uint, ;; in kWh
    allocation-date: uint
  }
)

;; Energy trading orders
(define-map trade-orders
  uint
  {
    seller: principal,
    energy-amount: uint, ;; in kWh
    price-per-kwh: uint, ;; in micro-STX
    status: (string-ascii 20), ;; "open", "filled", "cancelled"
    created-at: uint
  }
)

(define-data-var next-trade-id uint u1)

;; public functions

;; Mint energy credits (for renewable energy producers)
(define-public (mint-energy-credits (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (default-to u0 (map-get? energy-balances tx-sender)))
      )
      (map-set energy-balances tx-sender (+ current-balance amount))
      (var-set total-energy-credits (+ (var-get total-energy-credits) amount))
      (ok amount)
    )
  )
)

;; Transfer energy credits
(define-public (transfer-energy (recipient principal) (amount uint))
  (let
    (
      (sender-balance (default-to u0 (map-get? energy-balances tx-sender)))
      (recipient-balance (default-to u0 (map-get? energy-balances recipient)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (map-set energy-balances tx-sender (- sender-balance amount))
    (map-set energy-balances recipient (+ recipient-balance amount))
    (ok amount)
  )
)

;; Register a new battery storage unit
(define-public (register-battery (capacity uint) (location (string-ascii 100)))
  (let
    (
      (battery-id (var-get next-battery-id))
    )
    (asserts! (> capacity u0) err-invalid-amount)
    (map-set battery-storage battery-id
      {
        owner: tx-sender,
        capacity: capacity,
        available-capacity: capacity,
        location: location,
        status: "online",
        installation-date: stacks-block-height
      }
    )
    (var-set next-battery-id (+ battery-id u1))
    (var-set total-battery-capacity (+ (var-get total-battery-capacity) capacity))
    (ok battery-id)
  )
)

;; Allocate energy to a battery storage unit
(define-public (allocate-energy-to-battery (battery-id uint) (amount uint))
  (let
    (
      (battery (unwrap! (map-get? battery-storage battery-id) err-not-found))
      (user-balance (default-to u0 (map-get? energy-balances tx-sender)))
      (current-allocation (default-to {allocated-energy: u0, allocation-date: u0}
        (map-get? energy-allocations {user: tx-sender, battery-id: battery-id})))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= user-balance amount) err-insufficient-balance)
    (asserts! (>= (get available-capacity battery) amount) err-insufficient-capacity)
    (asserts! (is-eq (get status battery) "online") err-battery-offline)

    ;; Deduct energy from user balance
    (map-set energy-balances tx-sender (- user-balance amount))

    ;; Update battery available capacity
    (map-set battery-storage battery-id
      (merge battery {available-capacity: (- (get available-capacity battery) amount)})
    )

    ;; Record allocation
    (map-set energy-allocations {user: tx-sender, battery-id: battery-id}
      {
        allocated-energy: (+ (get allocated-energy current-allocation) amount),
        allocation-date: stacks-block-height
      }
    )
    (ok amount)
  )
)

;; Withdraw energy from battery storage
(define-public (withdraw-energy-from-battery (battery-id uint) (amount uint))
  (let
    (
      (battery (unwrap! (map-get? battery-storage battery-id) err-not-found))
      (allocation (unwrap! (map-get? energy-allocations {user: tx-sender, battery-id: battery-id}) err-not-found))
      (user-balance (default-to u0 (map-get? energy-balances tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get allocated-energy allocation) amount) err-insufficient-balance)

    ;; Update allocation
    (map-set energy-allocations {user: tx-sender, battery-id: battery-id}
      (merge allocation {allocated-energy: (- (get allocated-energy allocation) amount)})
    )

    ;; Update battery available capacity
    (map-set battery-storage battery-id
      (merge battery {available-capacity: (+ (get available-capacity battery) amount)})
    )

    ;; Credit energy back to user
    (map-set energy-balances tx-sender (+ user-balance amount))
    (ok amount)
  )
)

;; Make a grid infrastructure investment
(define-public (invest-in-grid (amount uint) (infrastructure-type (string-ascii 50)) (location (string-ascii 100)))
  (let
    (
      (investment-id (var-get next-investment-id))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender contract-owner))

    (map-set grid-investments investment-id
      {
        investor: tx-sender,
        amount: amount,
        infrastructure-type: infrastructure-type,
        location: location,
        timestamp: stacks-block-height,
        active: true
      }
    )
    (var-set next-investment-id (+ investment-id u1))
    (var-set total-grid-investments (+ (var-get total-grid-investments) amount))
    (ok investment-id)
  )
)

;; Create energy trade order
(define-public (create-trade-order (energy-amount uint) (price-per-kwh uint))
  (let
    (
      (trade-id (var-get next-trade-id))
      (seller-balance (default-to u0 (map-get? energy-balances tx-sender)))
    )
    (asserts! (> energy-amount u0) err-invalid-amount)
    (asserts! (> price-per-kwh u0) err-invalid-amount)
    (asserts! (>= seller-balance energy-amount) err-insufficient-balance)

    ;; Lock seller's energy
    (map-set energy-balances tx-sender (- seller-balance energy-amount))

    (map-set trade-orders trade-id
      {
        seller: tx-sender,
        energy-amount: energy-amount,
        price-per-kwh: price-per-kwh,
        status: "open",
        created-at: stacks-block-height
      }
    )
    (var-set next-trade-id (+ trade-id u1))
    (ok trade-id)
  )
)

;; Fill a trade order
(define-public (fill-trade-order (trade-id uint))
  (let
    (
      (trade (unwrap! (map-get? trade-orders trade-id) err-not-found))
      (total-cost (* (get energy-amount trade) (get price-per-kwh trade)))
      (buyer-balance (default-to u0 (map-get? energy-balances tx-sender)))
    )
    (asserts! (is-eq (get status trade) "open") err-invalid-status)
    (try! (stx-transfer? total-cost tx-sender (get seller trade)))

    ;; Transfer energy to buyer
    (map-set energy-balances tx-sender (+ buyer-balance (get energy-amount trade)))

    ;; Mark trade as filled
    (map-set trade-orders trade-id
      (merge trade {status: "filled"})
    )
    (ok total-cost)
  )
)

;; Cancel trade order
(define-public (cancel-trade-order (trade-id uint))
  (let
    (
      (trade (unwrap! (map-get? trade-orders trade-id) err-not-found))
      (seller-balance (default-to u0 (map-get? energy-balances (get seller trade))))
    )
    (asserts! (is-eq tx-sender (get seller trade)) err-unauthorized)
    (asserts! (is-eq (get status trade) "open") err-invalid-status)

    ;; Return energy to seller
    (map-set energy-balances (get seller trade) (+ seller-balance (get energy-amount trade)))

    ;; Mark trade as cancelled
    (map-set trade-orders trade-id
      (merge trade {status: "cancelled"})
    )
    (ok true)
  )
)

;; Update battery status (owner only)
(define-public (update-battery-status (battery-id uint) (new-status (string-ascii 20)))
  (let
    (
      (battery (unwrap! (map-get? battery-storage battery-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner battery)) err-unauthorized)
    (map-set battery-storage battery-id
      (merge battery {status: new-status})
    )
    (ok true)
  )
)

;; Set energy price (contract owner only)
(define-public (set-energy-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-amount)
    (var-set energy-price-per-kwh new-price)
    (ok new-price)
  )
)

;; read only functions

;; Get energy balance
(define-read-only (get-energy-balance (account principal))
  (ok (default-to u0 (map-get? energy-balances account)))
)

;; Get battery storage info
(define-read-only (get-battery-info (battery-id uint))
  (ok (map-get? battery-storage battery-id))
)

;; Get energy allocation
(define-read-only (get-energy-allocation (user principal) (battery-id uint))
  (ok (map-get? energy-allocations {user: user, battery-id: battery-id}))
)

;; Get investment info
(define-read-only (get-investment-info (investment-id uint))
  (ok (map-get? grid-investments investment-id))
)

;; Get trade order info
(define-read-only (get-trade-order (trade-id uint))
  (ok (map-get? trade-orders trade-id))
)

;; Get total energy credits
(define-read-only (get-total-energy-credits)
  (ok (var-get total-energy-credits))
)

;; Get total battery capacity
(define-read-only (get-total-battery-capacity)
  (ok (var-get total-battery-capacity))
)

;; Get total grid investments
(define-read-only (get-total-grid-investments)
  (ok (var-get total-grid-investments))
)

;; Get current energy price
(define-read-only (get-energy-price)
  (ok (var-get energy-price-per-kwh))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
