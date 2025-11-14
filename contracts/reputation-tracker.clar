(define-constant ERR-UNAUTHORIZED (err u300))
(define-constant ERR-NOT-FOUND (err u301))
(define-constant ERR-INVALID-INPUT (err u302))

(define-constant MAX-SCORE  u1000)
(define-constant DEFAULT-SCORE  u500)
(define-constant SETTLEMENT-BONUS  u10)
(define-constant DEFAULT-PENALTY  u50)
(define-constant TRADE-BONUS  u2)

(define-map user-reputation principal {
    total-settlements: uint,
    total-defaults: uint,
    total-trades: uint,
    trust-score: uint,
    last-updated: uint
})

(define-map debt-settlement-status uint {
    debtor: principal,
    settled: bool,
    settled-at: uint,
    was-on-time: bool
})

(define-public (record-settlement (debt-id uint) (debtor principal) (due-date uint) (on-time bool))
    (let ((current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
          (reputation (default-to 
            {total-settlements: u0, total-defaults: u0, total-trades: u0, trust-score: DEFAULT-SCORE, last-updated: current-time}
            (map-get? user-reputation debtor)))
          (new-score (if on-time
                        (if (> (+ (get trust-score reputation) SETTLEMENT-BONUS) MAX-SCORE) MAX-SCORE (+ (get trust-score reputation) SETTLEMENT-BONUS))
                        (get trust-score reputation))))
        
        (map-set debt-settlement-status debt-id {
            debtor: debtor,
            settled: true,
            settled-at: current-time,
            was-on-time: on-time
        })
        
        (map-set user-reputation debtor (merge reputation {
            total-settlements: (+ (get total-settlements reputation) u1),
            trust-score: (if (> new-score MAX-SCORE) MAX-SCORE new-score),
            last-updated: current-time
        }))
        
        (ok new-score)
    )
)

(define-public (record-default (debt-id uint) (debtor principal))
    (let ((current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
          (reputation (default-to 
            {total-settlements: u0, total-defaults: u0, total-trades: u0, trust-score: DEFAULT-SCORE, last-updated: current-time}
            (map-get? user-reputation debtor)))
          (new-score (if (>= (get trust-score reputation) DEFAULT-PENALTY)
                        (- (get trust-score reputation) DEFAULT-PENALTY)
                        u0)))
        
        (map-set user-reputation debtor (merge reputation {
            total-defaults: (+ (get total-defaults reputation) u1),
            trust-score: new-score,
            last-updated: current-time
        }))
        
        (ok new-score)
    )
)

(define-public (record-trade (trader principal))
    (let ((current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
          (reputation (default-to 
            {total-settlements: u0, total-defaults: u0, total-trades: u0, trust-score: DEFAULT-SCORE, last-updated: current-time}
            (map-get? user-reputation trader)))
          (new-score (if (> (+ (get trust-score reputation) TRADE-BONUS) MAX-SCORE) MAX-SCORE (+ (get trust-score reputation) TRADE-BONUS))))
        
        (map-set user-reputation trader (merge reputation {
            total-trades: (+ (get total-trades reputation) u1),
            trust-score: new-score,
            last-updated: current-time
        }))
        
        (ok new-score)
    )
)

(define-read-only (get-reputation (user principal))
    (map-get? user-reputation user)
)

(define-read-only (get-trust-score (user principal))
    (match (map-get? user-reputation user)
        reputation (ok (get trust-score reputation))
        (ok DEFAULT-SCORE)
    )
)

(define-read-only (get-settlement-status (debt-id uint))
    (map-get? debt-settlement-status debt-id)
)
