;; RecoverSTX - Account Recovery Mechanisms
;; Multi-method recovery with guardian system and time-locked restoration

(define-constant err-not-found (err u600))
(define-constant err-already-exists (err u601))
(define-constant err-unauthorized (err u602))
(define-constant err-cooldown-active (err u603))
(define-constant err-invalid-method (err u604))
(define-constant err-threshold-not-met (err u605))

;; Recovery method constants
(define-constant method-guardian u1)
(define-constant method-backup-key u2)
(define-constant method-social u3)

;; Time constants (in blocks, ~10 min per block)
(define-constant recovery-delay u144)        ;; ~24 hours
(define-constant guardian-cooldown u1008)    ;; ~7 days

;; Recovery profiles
(define-map recovery-profiles
    { user: principal }
    {
        created-at: uint,
        guardian-threshold: uint,
        guardian-count: uint,
        backup-key-hash: (optional (buff 32)),
        active-recovery: bool,
        last-recovery-at: uint
    }
)

;; Guardians
(define-map guardians
    { user: principal, guardian: principal }
    {
        added-at: uint,
        has-approved: bool
    }
)

;; Active recovery requests
(define-map recovery-requests
    { user: principal }
    {
        initiated-at: uint,
        method: uint,
        new-recovery-address: principal,
        approvals: uint,
        executed: bool
    }
)

;; Setup recovery profile
(define-public (setup-recovery
    (guardian-threshold uint)
    (backup-key-hash (optional (buff 32))))

    (let ((user tx-sender))
        (asserts! (is-none (map-get? recovery-profiles { user: user }))
            err-already-exists)
        (asserts! (and (>= guardian-threshold u1) (<= guardian-threshold u5))
            err-invalid-method)

        (map-set recovery-profiles
            { user: user }
            {
                created-at: stacks-block-height,
                guardian-threshold: guardian-threshold,
                guardian-count: u0,
                backup-key-hash: backup-key-hash,
                active-recovery: false,
                last-recovery-at: u0
            }
        )
        (ok true)
    )
)

;; Add a guardian
(define-public (add-guardian (guardian principal))
    (let (
        (user tx-sender)
        (profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found))
    )
        (asserts! (is-none (map-get? guardians { user: user, guardian: guardian }))
            err-already-exists)
        (asserts! (< (get guardian-count profile) u5)
            err-invalid-method)

        (map-set guardians
            { user: user, guardian: guardian }
            { added-at: stacks-block-height, has-approved: false }
        )
        (map-set recovery-profiles
            { user: user }
            (merge profile { guardian-count: (+ (get guardian-count profile) u1) })
        )
        (ok true)
    )
)

;; Remove a guardian
(define-public (remove-guardian (guardian principal))
    (let (
        (user tx-sender)
        (profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found))
    )
        (asserts! (is-some (map-get? guardians { user: user, guardian: guardian }))
            err-not-found)

        (map-delete guardians { user: user, guardian: guardian })
        (map-set recovery-profiles
            { user: user }
            (merge profile { guardian-count: (- (get guardian-count profile) u1) })
        )
        (ok true)
    )
)

;; Initiate recovery request
(define-public (initiate-recovery
    (user principal)
    (method uint)
    (new-recovery-address principal))

    (let ((profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found)))
        (asserts! (not (get active-recovery profile)) err-already-exists)
        (asserts! (or (is-eq method method-guardian) (is-eq method method-backup-key))
            err-invalid-method)
        (asserts! (>= (- stacks-block-height (get last-recovery-at profile)) guardian-cooldown)
            err-cooldown-active)

        (map-set recovery-requests
            { user: user }
            {
                initiated-at: stacks-block-height,
                method: method,
                new-recovery-address: new-recovery-address,
                approvals: u0,
                executed: false
            }
        )
        (map-set recovery-profiles
            { user: user }
            (merge profile { active-recovery: true })
        )
        (ok true)
    )
)

;; Guardian approves recovery
(define-public (approve-recovery (user principal))
    (let (
        (guardian tx-sender)
        (profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found))
        (request (unwrap! (map-get? recovery-requests { user: user }) err-not-found))
        (guardian-record (unwrap! (map-get? guardians { user: user, guardian: guardian }) err-unauthorized))
    )
        (asserts! (not (get has-approved guardian-record)) err-already-exists)
        (asserts! (not (get executed request)) err-already-exists)

        (map-set guardians
            { user: user, guardian: guardian }
            (merge guardian-record { has-approved: true })
        )

        (let ((new-approvals (+ (get approvals request) u1)))
            (map-set recovery-requests
                { user: user }
                (merge request { approvals: new-approvals })
            )
            (ok new-approvals)
        )
    )
)

;; Execute recovery once threshold is met and delay has passed
(define-public (execute-recovery (user principal))
    (let (
        (profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found))
        (request (unwrap! (map-get? recovery-requests { user: user }) err-not-found))
    )
        (asserts! (not (get executed request)) err-already-exists)
        (asserts! (>= (get approvals request) (get guardian-threshold profile))
            err-threshold-not-met)
        (asserts! (>= (- stacks-block-height (get initiated-at request)) recovery-delay)
            err-cooldown-active)

        (map-set recovery-requests { user: user } (merge request { executed: true }))
        (map-set recovery-profiles
            { user: user }
            (merge profile { active-recovery: false, last-recovery-at: stacks-block-height })
        )
        (ok (get new-recovery-address request))
    )
)

;; Cancel an active recovery (only the user themselves)
(define-public (cancel-recovery)
    (let (
        (user tx-sender)
        (profile (unwrap! (map-get? recovery-profiles { user: user }) err-not-found))
    )
        (asserts! (get active-recovery profile) err-not-found)

        (map-delete recovery-requests { user: user })
        (map-set recovery-profiles
            { user: user }
            (merge profile { active-recovery: false })
        )
        (ok true)
    )
)

;; Read-only helpers
(define-read-only (get-recovery-profile (user principal))
    (map-get? recovery-profiles { user: user })
)

(define-read-only (get-recovery-request (user principal))
    (map-get? recovery-requests { user: user })
)

(define-read-only (is-guardian (user principal) (guardian principal))
    (is-some (map-get? guardians { user: user, guardian: guardian }))
)

(define-read-only (get-approval-status (user principal) (guardian principal))
    (match (map-get? guardians { user: user, guardian: guardian })
        record (ok (get has-approved record))
        err-not-found
    )
)