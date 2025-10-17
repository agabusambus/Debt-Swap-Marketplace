(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-INVALID-AMOUNT (err u202))
(define-constant ERR-OFFER-EXISTS (err u203))
(define-constant ERR-INSUFFICIENT-FUNDS (err u204))
(define-constant ERR-DEBT-SETTLED (err u205))

(define-data-var offer-counter uint u0)
(define-data-var platform-fee-rate uint u25)

(define-map offers uint {
    debt-id: uint,
    offeror: principal,
    offer-amount: uint,
    created-at: uint,
    expires-at: uint,
    is-active: bool
})

(define-map debt-offers uint (list 50 uint))
(define-map user-offers principal (list 50 uint))

(define-public (make-offer (debt-id uint) (offer-amount uint) (expires-at uint))
    (let ((offer-id (+ (var-get offer-counter) u1))
          (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
        
        (asserts! (> offer-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> expires-at current-time) ERR-INVALID-AMOUNT)
        
        (map-set offers offer-id {
            debt-id: debt-id,
            offeror: tx-sender,
            offer-amount: offer-amount,
            created-at: current-time,
            expires-at: expires-at,
            is-active: true
        })
        
        (var-set offer-counter offer-id)
        
        (match (map-get? debt-offers debt-id)
            existing-list (map-set debt-offers debt-id 
                (unwrap-panic (as-max-len? (append existing-list offer-id) u50)))
            (map-set debt-offers debt-id (list offer-id))
        )
        
        (match (map-get? user-offers tx-sender)
            existing-list (map-set user-offers tx-sender 
                (unwrap-panic (as-max-len? (append existing-list offer-id) u50)))
            (map-set user-offers tx-sender (list offer-id))
        )
        
        (ok offer-id)
    )
)

(define-public (accept-offer (offer-id uint) (debt-contract principal))
    (let ((offer (unwrap! (map-get? offers offer-id) ERR-NOT-FOUND))
          (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
          (offer-amount (get offer-amount offer))
          (offeror (get offeror offer))
          (platform-fee (/ (* offer-amount (var-get platform-fee-rate)) u1000)))
        
        (asserts! (get is-active offer) ERR-NOT-FOUND)
        (asserts! (< current-time (get expires-at offer)) ERR-NOT-FOUND)
        
        (try! (stx-transfer? offer-amount offeror tx-sender))
        
        (if (> platform-fee u0)
            (try! (stx-transfer? platform-fee offeror CONTRACT-OWNER))
            true
        )
        
        (map-set offers offer-id (merge offer { is-active: false }))
        
        (ok true)
    )
)

(define-public (cancel-offer (offer-id uint))
    (let ((offer (unwrap! (map-get? offers offer-id) ERR-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get offeror offer)) ERR-UNAUTHORIZED)
        (asserts! (get is-active offer) ERR-NOT-FOUND)
        
        (map-set offers offer-id (merge offer { is-active: false }))
        (ok true)
    )
)

(define-read-only (get-offer (offer-id uint))
    (map-get? offers offer-id)
)

(define-read-only (get-debt-offers (debt-id uint))
    (default-to (list) (map-get? debt-offers debt-id))
)

(define-read-only (get-user-offers (user principal))
    (default-to (list) (map-get? user-offers user))
)

(define-read-only (get-offer-counter)
    (var-get offer-counter)
)
