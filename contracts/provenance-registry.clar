;; Provenance Registry Contract
;; Immutable provenance tracking for goods from origin to consumer

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-data (err u103))
(define-constant err-already-exists (err u104))

;; Data Variables
(define-data-var product-counter uint u0)
(define-data-var event-counter uint u0)
(define-data-var total-products uint u0)

;; Data Maps
(define-map products
  uint
  {
    creator: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    origin: (string-ascii 200),
    category: (string-ascii 50),
    current-handler: principal,
    status: (string-ascii 50),
    created-at: uint
  }
)

(define-map product-handlers
  { product-id: uint, handler: principal }
  { authorized: bool }
)

(define-map provenance-events
  uint
  {
    product-id: uint,
    event-type: (string-ascii 50),
    handler: principal,
    location: (string-ascii 200),
    description: (string-ascii 500),
    timestamp: uint
  }
)

(define-map product-event-count
  uint
  { count: uint }
)

(define-map custody-transfers
  { product-id: uint, transfer-id: uint }
  {
    from-handler: principal,
    to-handler: principal,
    location: (string-ascii 200),
    timestamp: uint
  }
)

(define-map product-certifications
  { product-id: uint, cert-type: (string-ascii 50) }
  {
    issued-by: principal,
    valid-until: uint,
    active: bool
  }
)

;; Read-only functions
(define-read-only (get-product (product-id uint))
  (map-get? products product-id)
)

(define-read-only (get-provenance-event (event-id uint))
  (map-get? provenance-events event-id)
)

(define-read-only (get-product-event-count (product-id uint))
  (default-to
    { count: u0 }
    (map-get? product-event-count product-id)
  )
)

(define-read-only (is-authorized-handler (product-id uint) (handler principal))
  (default-to
    false
    (get authorized (map-get? product-handlers { product-id: product-id, handler: handler }))
  )
)

(define-read-only (get-custody-transfer (product-id uint) (transfer-id uint))
  (map-get? custody-transfers { product-id: product-id, transfer-id: transfer-id })
)

(define-read-only (get-certification (product-id uint) (cert-type (string-ascii 50)))
  (map-get? product-certifications { product-id: product-id, cert-type: cert-type })
)

(define-read-only (get-product-counter)
  (var-get product-counter)
)

(define-read-only (get-event-counter)
  (var-get event-counter)
)

(define-read-only (get-total-products)
  (var-get total-products)
)

;; Private functions
(define-private (increment-event-count (product-id uint))
  (let
    (
      (current-count (get count (get-product-event-count product-id)))
    )
    (map-set product-event-count
      product-id
      { count: (+ current-count u1) }
    )
    (ok true)
  )
)

;; Public functions
(define-public (register-product
  (name (string-ascii 100))
  (description (string-ascii 500))
  (origin (string-ascii 200))
  (category (string-ascii 50))
)
  (let
    (
      (new-product-id (+ (var-get product-counter) u1))
    )
    (map-set products
      new-product-id
      {
        creator: tx-sender,
        name: name,
        description: description,
        origin: origin,
        category: category,
        current-handler: tx-sender,
        status: "registered",
        created-at: stacks-block-height
      }
    )
    
    (map-set product-handlers
      { product-id: new-product-id, handler: tx-sender }
      { authorized: true }
    )
    
    (var-set product-counter new-product-id)
    (var-set total-products (+ (var-get total-products) u1))
    
    (ok new-product-id)
  )
)

(define-public (add-provenance-event
  (product-id uint)
  (event-type (string-ascii 50))
  (location (string-ascii 200))
  (description (string-ascii 500))
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
      (new-event-id (+ (var-get event-counter) u1))
    )
    (asserts! (is-authorized-handler product-id tx-sender) err-unauthorized)
    
    (map-set provenance-events
      new-event-id
      {
        product-id: product-id,
        event-type: event-type,
        handler: tx-sender,
        location: location,
        description: description,
        timestamp: stacks-block-height
      }
    )
    
    (unwrap! (increment-event-count product-id) err-invalid-data)
    (var-set event-counter new-event-id)
    
    (ok new-event-id)
  )
)

(define-public (transfer-custody
  (product-id uint)
  (new-handler principal)
  (location (string-ascii 200))
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
      (current-handler (get current-handler product-info))
      (transfer-count (get count (get-product-event-count product-id)))
    )
    (asserts! (is-eq tx-sender current-handler) err-unauthorized)
    
    (map-set custody-transfers
      { product-id: product-id, transfer-id: transfer-count }
      {
        from-handler: tx-sender,
        to-handler: new-handler,
        location: location,
        timestamp: stacks-block-height
      }
    )
    
    (map-set products
      product-id
      (merge product-info { current-handler: new-handler })
    )
    
    (map-set product-handlers
      { product-id: product-id, handler: new-handler }
      { authorized: true }
    )
    
    (ok true)
  )
)

(define-public (update-product-status
  (product-id uint)
  (new-status (string-ascii 50))
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
    )
    (asserts! (is-authorized-handler product-id tx-sender) err-unauthorized)
    
    (map-set products
      product-id
      (merge product-info { status: new-status })
    )
    
    (ok new-status)
  )
)

(define-public (add-certification
  (product-id uint)
  (cert-type (string-ascii 50))
  (valid-until uint)
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
    )
    (asserts! (is-authorized-handler product-id tx-sender) err-unauthorized)
    
    (map-set product-certifications
      { product-id: product-id, cert-type: cert-type }
      {
        issued-by: tx-sender,
        valid-until: valid-until,
        active: true
      }
    )
    
    (ok true)
  )
)

(define-public (revoke-certification
  (product-id uint)
  (cert-type (string-ascii 50))
)
  (let
    (
      (cert-info (unwrap! (get-certification product-id cert-type) err-not-found))
    )
    (asserts! (is-eq tx-sender (get issued-by cert-info)) err-unauthorized)
    
    (map-set product-certifications
      { product-id: product-id, cert-type: cert-type }
      (merge cert-info { active: false })
    )
    
    (ok true)
  )
)

(define-public (add-checkpoint
  (product-id uint)
  (location (string-ascii 200))
  (notes (string-ascii 500))
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
      (new-event-id (+ (var-get event-counter) u1))
    )
    (asserts! (is-authorized-handler product-id tx-sender) err-unauthorized)
    
    (map-set provenance-events
      new-event-id
      {
        product-id: product-id,
        event-type: "checkpoint",
        handler: tx-sender,
        location: location,
        description: notes,
        timestamp: stacks-block-height
      }
    )
    
    (unwrap! (increment-event-count product-id) err-invalid-data)
    (var-set event-counter new-event-id)
    
    (ok new-event-id)
  )
)

(define-public (authorize-handler
  (product-id uint)
  (handler principal)
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator product-info)) err-unauthorized)
    
    (map-set product-handlers
      { product-id: product-id, handler: handler }
      { authorized: true }
    )
    
    (ok true)
  )
)

(define-public (revoke-handler
  (product-id uint)
  (handler principal)
)
  (let
    (
      (product-info (unwrap! (get-product product-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator product-info)) err-unauthorized)
    
    (map-set product-handlers
      { product-id: product-id, handler: handler }
      { authorized: false }
    )
    
    (ok true)
  )
)

;; title: provenance-registry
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

