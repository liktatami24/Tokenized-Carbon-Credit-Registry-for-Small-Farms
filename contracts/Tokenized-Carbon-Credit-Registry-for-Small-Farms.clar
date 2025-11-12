(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_ALREADY_CERTIFIED (err u103))
(define-constant ERR_NOT_CERTIFIED (err u104))
(define-constant ERR_INSUFFICIENT_CREDITS (err u105))
(define-constant ERR_INVALID_FARM (err u106))

(define-constant ERR_EMPTY_BATCH (err u107))
(define-constant ERR_BATCH_TOO_LARGE (err u108))
(define-constant MAX_BATCH_SIZE u50)

(define-constant ERR_LISTING_NOT_FOUND (err u109))
(define-constant ERR_INVALID_PRICE (err u110))
(define-constant ERR_ALREADY_LISTED (err u111))
(define-constant ERR_NOT_SELLER (err u112))

(define-map farms
  principal
  {
    name: (string-ascii 64),
    location: (string-ascii 128),
    size-hectares: uint,
    certified: bool,
    certification-date: uint,
    total-credits-minted: uint
  }
)

(define-map carbon-credits
  uint
  {
    farm: principal,
    amount: uint,
    vintage: uint,
    methodology: (string-ascii 64),
    verified: bool,
    owner: principal,
    retired: bool
  }
)

(define-map farm-practices
  {farm: principal, practice-id: uint}
  {
    practice-type: (string-ascii 32),
    implementation-date: uint,
    co2-reduction: uint,
    verification-status: bool
  }
)

(define-data-var next-credit-id uint u1)
(define-data-var next-practice-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var total-credits-retired uint u0)

(define-public (register-farm (name (string-ascii 64)) (location (string-ascii 128)) (size-hectares uint))
  (let ((caller tx-sender))
    (asserts! (> size-hectares u0) ERR_INVALID_AMOUNT)
    (map-set farms
      caller
      {
        name: name,
        location: location,
        size-hectares: size-hectares,
        certified: false,
        certification-date: u0,
        total-credits-minted: u0
      }
    )
    (ok true)
  )
)

(define-public (certify-farm (farm principal))
  (let ((farm-data (unwrap! (map-get? farms farm) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (get certified farm-data)) ERR_ALREADY_CERTIFIED)
    (map-set farms
      farm
      (merge farm-data {
        certified: true,
        certification-date: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (add-farm-practice (practice-type (string-ascii 32)) (co2-reduction uint))
  (let (
    (caller tx-sender)
    (practice-id (var-get next-practice-id))
    (farm-data (unwrap! (map-get? farms caller) ERR_INVALID_FARM))
  )
    (asserts! (get certified farm-data) ERR_NOT_CERTIFIED)
    (asserts! (> co2-reduction u0) ERR_INVALID_AMOUNT)
    
    (map-set farm-practices
      {farm: caller, practice-id: practice-id}
      {
        practice-type: practice-type,
        implementation-date: stacks-block-height,
        co2-reduction: co2-reduction,
        verification-status: false
      }
    )
    (var-set next-practice-id (+ practice-id u1))
    (ok practice-id)
  )
)

(define-public (verify-practice (farm principal) (practice-id uint))
  (let ((practice-key {farm: farm, practice-id: practice-id}))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((practice-data (unwrap! (map-get? farm-practices practice-key) ERR_NOT_FOUND)))
      (map-set farm-practices
        practice-key
        (merge practice-data {verification-status: true})
      )
      (ok true)
    )
  )
)

(define-public (mint-credits (amount uint) (methodology (string-ascii 64)))
  (let (
    (caller tx-sender)
    (credit-id (var-get next-credit-id))
    (farm-data (unwrap! (map-get? farms caller) ERR_INVALID_FARM))
  )
    (asserts! (get certified farm-data) ERR_NOT_CERTIFIED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    (map-set carbon-credits
      credit-id
      {
        farm: caller,
        amount: amount,
        vintage: stacks-block-height,
        methodology: methodology,
        verified: true,
        owner: caller,
        retired: false
      }
    )
    
    (map-set farms
      caller
      (merge farm-data {
        total-credits-minted: (+ (get total-credits-minted farm-data) amount)
      })
    )
    
    (var-set next-credit-id (+ credit-id u1))
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
    (ok credit-id)
  )
)

(define-public (transfer-credits (credit-id uint) (recipient principal))
  (let ((credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get owner credit-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get retired credit-data)) ERR_INVALID_AMOUNT)
    
    (map-set carbon-credits
      credit-id
      (merge credit-data {owner: recipient})
    )
    (ok true)
  )
)

(define-public (retire-credits (credit-id uint))
  (let ((credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get owner credit-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get retired credit-data)) ERR_INVALID_AMOUNT)
    
    (map-set carbon-credits
      credit-id
      (merge credit-data {retired: true})
    )
    (var-set total-credits-retired (+ (var-get total-credits-retired) (get amount credit-data)))
    (ok true)
  )
)

(define-read-only (get-farm (farm principal))
  (map-get? farms farm)
)

(define-read-only (get-credit (credit-id uint))
  (map-get? carbon-credits credit-id)
)

(define-read-only (get-farm-practice (farm principal) (practice-id uint))
  (map-get? farm-practices {farm: farm, practice-id: practice-id})
)

(define-read-only (get-registry-stats)
  {
    total-credits-issued: (var-get total-credits-issued),
    total-credits-retired: (var-get total-credits-retired),
    next-credit-id: (var-get next-credit-id)
  }
)


(define-private (batch-transfer-single (credit-id uint) (recipient principal))
  (let ((credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get owner credit-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get retired credit-data)) ERR_INVALID_AMOUNT)
    (map-set carbon-credits
      credit-id
      (merge credit-data {owner: recipient})
    )
    (ok credit-id)
  )
)

(define-private (batch-retire-single (credit-id uint))
  (let ((credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get owner credit-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get retired credit-data)) ERR_INVALID_AMOUNT)
    (map-set carbon-credits
      credit-id
      (merge credit-data {retired: true})
    )
    (var-set total-credits-retired (+ (var-get total-credits-retired) (get amount credit-data)))
    (ok credit-id)
  )
)

(define-public (batch-transfer-credits (credit-ids (list 50 uint)) (recipient principal))
  (let ((batch-length (len credit-ids)))
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length MAX_BATCH_SIZE) ERR_BATCH_TOO_LARGE)
    (ok (map batch-transfer-single credit-ids (list recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient recipient)))
  )
)

(define-public (batch-retire-credits (credit-ids (list 50 uint)))
  (let ((batch-length (len credit-ids)))
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length MAX_BATCH_SIZE) ERR_BATCH_TOO_LARGE)
    (ok (map batch-retire-single credit-ids))
  )
)

(define-read-only (get-batch-credits (credit-ids (list 50 uint)))
  (map get-credit credit-ids)
)

(define-read-only (calculate-batch-value (credit-ids (list 50 uint)))
  (let ((credits-data (map get-credit credit-ids)))
    (fold calculate-total-amount credits-data u0)
  )
)

(define-private (calculate-total-amount (credit-opt (optional {farm: principal, amount: uint, vintage: uint, methodology: (string-ascii 64), verified: bool, owner: principal, retired: bool})) (accumulator uint))
  (match credit-opt
    credit-data (+ accumulator (get amount credit-data))
    accumulator
  )
)

(define-map marketplace-listings
  uint
  {
    credit-id: uint,
    seller: principal,
    price: uint,
    listed-at: uint
  }
)

(define-map credit-to-listing
  uint
  uint
)

(define-data-var next-listing-id uint u1)

(define-public (list-credit (credit-id uint) (price uint))
  (let (
    (credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
    (listing-id (var-get next-listing-id))
  )
    (asserts! (is-eq (get owner credit-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get retired credit-data)) ERR_INVALID_AMOUNT)
    (asserts! (> price u0) ERR_INVALID_PRICE)
    (asserts! (is-none (map-get? credit-to-listing credit-id)) ERR_ALREADY_LISTED)
    
    (map-set marketplace-listings
      listing-id
      {
        credit-id: credit-id,
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height
      }
    )
    (map-set credit-to-listing credit-id listing-id)
    (var-set next-listing-id (+ listing-id u1))
    (ok listing-id)
  )
)

(define-public (purchase-credit (listing-id uint))
  (let (
    (listing-data (unwrap! (map-get? marketplace-listings listing-id) ERR_LISTING_NOT_FOUND))
    (credit-id (get credit-id listing-data))
    (credit-data (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
  )
    (try! (stx-transfer? (get price listing-data) tx-sender (get seller listing-data)))
    
    (map-set carbon-credits
      credit-id
      (merge credit-data {owner: tx-sender})
    )
    
    (map-delete marketplace-listings listing-id)
    (map-delete credit-to-listing credit-id)
    (ok credit-id)
  )
)

(define-public (cancel-listing (listing-id uint))
  (let ((listing-data (unwrap! (map-get? marketplace-listings listing-id) ERR_LISTING_NOT_FOUND)))
    (asserts! (is-eq (get seller listing-data) tx-sender) ERR_NOT_SELLER)
    
    (map-delete marketplace-listings listing-id)
    (map-delete credit-to-listing (get credit-id listing-data))
    (ok true)
  )
)

(define-read-only (get-listing (listing-id uint))
  (map-get? marketplace-listings listing-id)
)

(define-read-only (get-credit-listing (credit-id uint))
  (match (map-get? credit-to-listing credit-id)
    listing-id (map-get? marketplace-listings listing-id)
    none
  )
)