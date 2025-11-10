;; MentorMatch - A Mentorship Agreement Registry and Tracking System
;; This contract allows mentors and mentees to register their mentorship agreements on the blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-mentee (err u104))
(define-constant err-already-signed (err u105))
(define-constant err-not-signed (err u106))

;; Data Variables
(define-data-var agreement-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map agreements
    uint
    {
        mentor: principal,
        mentee: principal,
        goals: (string-utf8 500),
        start-date: uint,
        duration: (string-utf8 100),
        signed-by-mentor: bool,
        signed-by-mentee: bool,
        active: bool
    }
)

(define-map user-agreements
    principal
    (list 10 uint)
)

(define-map agreement-endorsements
    uint
    (list 5 principal)
)

;; Read-only functions
(define-read-only (get-agreement (agreement-id uint))
    (map-get? agreements agreement-id)
)

(define-read-only (get-user-agreements (user principal))
    (default-to (list) (map-get? user-agreements user))
)

(define-read-only (get-agreement-endorsements (agreement-id uint))
    (default-to (list) (map-get? agreement-endorsements agreement-id))
)

(define-read-only (get-agreement-counter)
    (ok (var-get agreement-counter))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (is-agreement-fully-signed (agreement-id uint))
    (match (map-get? agreements agreement-id)
        agreement-data (ok (and (get signed-by-mentor agreement-data) 
                                (get signed-by-mentee agreement-data)))
        (err err-not-found)
    )
)

;; Private functions
(define-private (is-participant (agreement-id uint) (user principal))
    (match (map-get? agreements agreement-id)
        agreement-data (or (is-eq user (get mentor agreement-data))
                           (is-eq user (get mentee agreement-data)))
        false
    )
)

(define-private (add-agreement-to-user (user principal) (agreement-id uint))
    (let
        (
            (current-agreements (default-to (list) (map-get? user-agreements user)))
        )
        (map-set user-agreements user (unwrap-panic (as-max-len? (append current-agreements agreement-id) u10)))
    )
)

;; Public functions
(define-public (create-agreement 
    (mentee principal)
    (goals (string-utf8 500))
    (duration (string-utf8 100))
)
    (let
        (
            (new-agreement-id (+ (var-get agreement-counter) u1))
            (mentor tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (not (is-eq mentor mentee)) err-invalid-mentee)
        
        (map-set agreements new-agreement-id {
            mentor: mentor,
            mentee: mentee,
            goals: goals,
            start-date: stacks-block-height,
            duration: duration,
            signed-by-mentor: true,
            signed-by-mentee: false,
            active: true
        })
        
        (add-agreement-to-user mentor new-agreement-id)
        (add-agreement-to-user mentee new-agreement-id)
        
        (var-set agreement-counter new-agreement-id)
        (ok new-agreement-id)
    )
)

(define-public (sign-agreement (agreement-id uint))
    (let
        (
            (agreement-data (unwrap! (map-get? agreements agreement-id) err-not-found))
            (signer tx-sender)
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-participant agreement-id signer) err-not-authorized)
        
        (if (is-eq signer (get mentor agreement-data))
            (begin
                (asserts! (not (get signed-by-mentor agreement-data)) err-already-signed)
                (map-set agreements agreement-id (merge agreement-data { signed-by-mentor: true }))
                (ok true)
            )
            (begin
                (asserts! (not (get signed-by-mentee agreement-data)) err-already-signed)
                (map-set agreements agreement-id (merge agreement-data { signed-by-mentee: true }))
                (ok true)
            )
        )
    )
)

(define-public (add-endorsement (agreement-id uint) (endorser principal))
    (let
        (
            (agreement-data (unwrap! (map-get? agreements agreement-id) err-not-found))
            (current-endorsements (default-to (list) (map-get? agreement-endorsements agreement-id)))
        )
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-participant agreement-id tx-sender) err-not-authorized)
        (asserts! (and (get signed-by-mentor agreement-data) 
                      (get signed-by-mentee agreement-data)) err-not-signed)
        
        (map-set agreement-endorsements agreement-id 
            (unwrap-panic (as-max-len? (append current-endorsements endorser) u5)))
        (ok true)
    )
)

(define-public (deactivate-agreement (agreement-id uint))
    (let
        (
            (agreement-data (unwrap! (map-get? agreements agreement-id) err-not-found))
        )
        (asserts! (is-participant agreement-id tx-sender) err-not-authorized)
        (asserts! (get active agreement-data) err-not-found)
        
        (map-set agreements agreement-id (merge agreement-data { active: false }))
        (ok true)
    )
)

;; Admin functions
(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)