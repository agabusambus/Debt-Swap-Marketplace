(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-NOT-OWNER (err u105))
(define-constant ERR-DEBT-NOT-FOR-SALE (err u106))

(define-data-var debt-counter uint u0)
(define-data-var platform-fee-rate uint u25)

(define-map debts uint {
    creditor: principal,
    debtor: principal,
    amount: uint,
    description: (string-ascii 256),
    created-at: uint,
    due-date: uint,
    is-for-sale: bool,
    sale-price: uint,
    is-settled: bool
})

(define-map debt-ownership uint principal)
(define-map user-debts principal (list 100 uint))
(define-map marketplace-listings uint {
    seller: principal,
    price: uint,
    listed-at: uint
})

(define-public (create-debt (debtor principal) (amount uint) (description (string-ascii 256)) (due-date uint))
    (let ((debt-id (+ (var-get debt-counter) u1)))
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> due-date (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))) ERR-INVALID-AMOUNT)
        
        (map-set debts debt-id {
            creditor: tx-sender,
            debtor: debtor,
            amount: amount,
            description: description,
            created-at: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))),
            due-date: due-date,
            is-for-sale: false,
            sale-price: u0,
            is-settled: false
        })
        
        (map-set debt-ownership debt-id tx-sender)
        (var-set debt-counter debt-id)
        
        (match (map-get? user-debts tx-sender)
            existing-list (map-set user-debts tx-sender (unwrap-panic (as-max-len? (append existing-list debt-id) u100)))
            (map-set user-debts tx-sender (list debt-id))
        )
        
        (ok debt-id)
    )
)

(define-public (list-debt-for-sale (debt-id uint) (sale-price uint))
    (let ((debt (unwrap! (map-get? debts debt-id) ERR-NOT-FOUND))
          (current-owner (unwrap! (map-get? debt-ownership debt-id) ERR-NOT-FOUND)))
        
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
        (asserts! (not (get is-settled debt)) ERR-NOT-FOUND)
        (asserts! (> sale-price u0) ERR-INVALID-AMOUNT)
        
        (map-set debts debt-id (merge debt {
            is-for-sale: true,
            sale-price: sale-price
        }))
        
        (map-set marketplace-listings debt-id {
            seller: tx-sender,
            price: sale-price,
            listed-at: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))
        })
        
        (ok true)
    )
)

(define-public (remove-debt-from-sale (debt-id uint))
    (let ((debt (unwrap! (map-get? debts debt-id) ERR-NOT-FOUND))
          (current-owner (unwrap! (map-get? debt-ownership debt-id) ERR-NOT-FOUND)))
        
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
        (asserts! (get is-for-sale debt) ERR-DEBT-NOT-FOR-SALE)
        
        (map-set debts debt-id (merge debt {
            is-for-sale: false,
            sale-price: u0
        }))
        
        (map-delete marketplace-listings debt-id)
        (ok true)
    )
)

(define-public (buy-debt (debt-id uint))
    (let ((debt (unwrap! (map-get? debts debt-id) ERR-NOT-FOUND))
          (listing (unwrap! (map-get? marketplace-listings debt-id) ERR-NOT-FOUND))
          (seller (get seller listing))
          (sale-price (get price listing))
          (platform-fee (/ (* sale-price (var-get platform-fee-rate)) u1000)))
        
        (asserts! (get is-for-sale debt) ERR-DEBT-NOT-FOR-SALE)
        (asserts! (not (is-eq tx-sender seller)) ERR-UNAUTHORIZED)
        (asserts! (not (get is-settled debt)) ERR-NOT-FOUND)
        
        (try! (stx-transfer? sale-price tx-sender seller))
        
        (if (> platform-fee u0)
            (try! (stx-transfer? platform-fee tx-sender CONTRACT-OWNER))
            true
        )
        
        (map-set debt-ownership debt-id tx-sender)
        
        (map-set debts debt-id (merge debt {
            creditor: tx-sender,
            is-for-sale: false,
            sale-price: u0
        }))
        
        (map-delete marketplace-listings debt-id)
        
        (match (map-get? user-debts seller)
            seller-list (map-set user-debts seller 
                (filter remove-debt-from-list seller-list))
            true
        )
        
        (match (map-get? user-debts tx-sender)
            buyer-list (map-set user-debts tx-sender 
                (unwrap-panic (as-max-len? (append buyer-list debt-id) u100)))
            (map-set user-debts tx-sender (list debt-id))
        )
        
        (ok true)
    )
)

(define-public (settle-debt (debt-id uint))
    (let ((debt (unwrap! (map-get? debts debt-id) ERR-NOT-FOUND))
          (current-owner (unwrap! (map-get? debt-ownership debt-id) ERR-NOT-FOUND)))
        
        (asserts! (is-eq tx-sender (get debtor debt)) ERR-UNAUTHORIZED)
        (asserts! (not (get is-settled debt)) ERR-NOT-FOUND)
        
        (try! (stx-transfer? (get amount debt) tx-sender current-owner))
        
        (map-set debts debt-id (merge debt {
            is-settled: true,
            is-for-sale: false,
            sale-price: u0
        }))
        
        (if (get is-for-sale debt)
            (map-delete marketplace-listings debt-id)
            true
        )
        
        (ok true)
    )
)

(define-public (update-platform-fee (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (<= new-rate u100) ERR-INVALID-AMOUNT)
        (var-set platform-fee-rate new-rate)
        (ok true)
    )
)

(define-private (remove-debt-from-list (debt-id uint))
    (not (is-eq debt-id debt-id))
)

(define-read-only (get-debt (debt-id uint))
    (map-get? debts debt-id)
)

(define-read-only (get-debt-owner (debt-id uint))
    (map-get? debt-ownership debt-id)
)

(define-read-only (get-user-debts (user principal))
    (default-to (list) (map-get? user-debts user))
)

(define-read-only (get-marketplace-listing (debt-id uint))
    (map-get? marketplace-listings debt-id)
)

(define-read-only (get-platform-fee-rate)
    (var-get platform-fee-rate)
)

(define-read-only (get-debt-counter)
    (var-get debt-counter)
)
