;; liquor-licensor
;; Manages alcohol licenses with compliance monitoring and violation tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-expired (err u105))
(define-constant err-suspended (err u106))

;; License status constants
(define-constant status-pending "pending")
(define-constant status-active "active")
(define-constant status-suspended "suspended")
(define-constant status-revoked "revoked")
(define-constant status-expired "expired")

;; Violation severity levels
(define-constant severity-minor "minor")
(define-constant severity-moderate "moderate")
(define-constant severity-serious "serious")
(define-constant severity-critical "critical")

;; Data Variables
(define-data-var next-license-id uint u1)
(define-data-var next-application-id uint u1)
(define-data-var next-violation-id uint u1)
(define-data-var next-inspection-id uint u1)

;; Data Maps

;; License applications
(define-map applications
  { application-id: uint }
  {
    applicant: principal,
    business-name: (string-utf8 100),
    business-address: (string-utf8 200),
    license-type: (string-ascii 50),
    applied-at: uint,
    approved: bool,
    approved-by: (optional principal),
    denied-reason: (optional (string-utf8 256))
  }
)

;; Issued licenses
(define-map licenses
  { license-id: uint }
  {
    licensee: principal,
    business-name: (string-utf8 100),
    business-address: (string-utf8 200),
    license-type: (string-ascii 50),
    license-number: (string-ascii 50),
    issued-at: uint,
    expires-at: uint,
    status: (string-ascii 20),
    violation-count: uint,
    last-inspection: uint
  }
)

;; License holder to license ID mapping
(define-map licensee-to-license
  { licensee: principal }
  { license-id: uint }
)

;; License number to license ID mapping
(define-map license-number-to-id
  { license-number: (string-ascii 50) }
  { license-id: uint }
)

;; Violations
(define-map violations
  { violation-id: uint }
  {
    license-id: uint,
    violation-type: (string-ascii 50),
    description: (string-utf8 500),
    severity: (string-ascii 20),
    fine-amount: uint,
    recorded-at: uint,
    recorded-by: principal,
    resolved: bool,
    resolved-at: (optional uint)
  }
)

;; Inspections
(define-map inspections
  { inspection-id: uint }
  {
    license-id: uint,
    inspector: principal,
    inspection-date: uint,
    passed: bool,
    notes: (string-utf8 500),
    violations-found: uint
  }
)

;; Authorized inspectors
(define-map inspectors
  { inspector: principal }
  { authorized: bool }
)

;; License suspension records
(define-map suspensions
  { license-id: uint, suspension-id: uint }
  {
    reason: (string-utf8 256),
    suspended-at: uint,
    suspended-until: uint,
    lifted: bool
  }
)

;; Suspension counter per license
(define-map license-suspension-count
  { license-id: uint }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id })
)

(define-read-only (get-license-by-number (license-number (string-ascii 50)))
  (match (map-get? license-number-to-id { license-number: license-number })
    entry (map-get? licenses { license-id: (get license-id entry) })
    none)
)

(define-read-only (get-licensee-license (licensee principal))
  (match (map-get? licensee-to-license { licensee: licensee })
    entry (map-get? licenses { license-id: (get license-id entry) })
    none)
)

(define-read-only (get-violation (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (is-inspector-authorized (inspector principal))
  (default-to false
    (get authorized (map-get? inspectors { inspector: inspector })))
)

(define-read-only (is-license-valid (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license
      (and
        (is-eq (get status license) status-active)
        (> (get expires-at license) stacks-block-height))
    false)
)

(define-read-only (get-license-status (license-id uint))
  (match (map-get? licenses { license-id: license-id })
    license
      (if (> stacks-block-height (get expires-at license))
        status-expired
        (get status license))
    "not-found")
)

(define-read-only (get-next-license-id)
  (var-get next-license-id)
)

(define-read-only (get-next-application-id)
  (var-get next-application-id)
)

(define-read-only (get-next-violation-id)
  (var-get next-violation-id)
)

;; Private functions

(define-private (generate-license-number (license-id uint) (license-type (string-ascii 50)))
  (unwrap-panic (as-max-len? (concat (concat license-type "-") (unwrap-panic (as-max-len? (int-to-ascii license-id) u50))) u50))
)

(define-private (calculate-expiration (duration-days uint))
  (+ stacks-block-height (* duration-days u144))
)

;; Public functions

;; Authorize an inspector (admin only)
(define-public (authorize-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set inspectors
      { inspector: inspector }
      { authorized: true })
    (ok true))
)

;; Revoke inspector authorization (admin only)
(define-public (revoke-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set inspectors
      { inspector: inspector }
      { authorized: false })
    (ok true))
)

;; Submit license application
(define-public (apply-for-license
    (business-name (string-utf8 100))
    (business-address (string-utf8 200))
    (license-type (string-ascii 50))
  )
  (let
    (
      (application-id (var-get next-application-id))
    )
    (asserts! (is-none (map-get? licensee-to-license { licensee: tx-sender })) err-already-exists)
    
    (map-set applications
      { application-id: application-id }
      {
        applicant: tx-sender,
        business-name: business-name,
        business-address: business-address,
        license-type: license-type,
        applied-at: stacks-block-height,
        approved: false,
        approved-by: none,
        denied-reason: none
      })
    
    (var-set next-application-id (+ application-id u1))
    (ok application-id))
)

;; Approve application and issue license (admin only)
(define-public (approve-application (application-id uint) (duration-days uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (license-id (var-get next-license-id))
      (license-number (generate-license-number license-id (get license-type application)))
      (expiration (calculate-expiration duration-days))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get approved application)) err-invalid-status)
    
    (map-set applications
      { application-id: application-id }
      (merge application { approved: true, approved-by: (some tx-sender) }))
    
    (map-set licenses
      { license-id: license-id }
      {
        licensee: (get applicant application),
        business-name: (get business-name application),
        business-address: (get business-address application),
        license-type: (get license-type application),
        license-number: license-number,
        issued-at: stacks-block-height,
        expires-at: expiration,
        status: status-active,
        violation-count: u0,
        last-inspection: u0
      })
    
    (map-set licensee-to-license
      { licensee: (get applicant application) }
      { license-id: license-id })
    
    (map-set license-number-to-id
      { license-number: license-number }
      { license-id: license-id })
    
    (var-set next-license-id (+ license-id u1))
    (ok license-id))
)

;; Deny application (admin only)
(define-public (deny-application (application-id uint) (reason (string-utf8 256)))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get approved application)) err-invalid-status)
    
    (map-set applications
      { application-id: application-id }
      (merge application { denied-reason: (some reason) }))
    (ok true))
)

;; Record violation (inspector or admin)
(define-public (record-violation
    (license-id uint)
    (violation-type (string-ascii 50))
    (description (string-utf8 500))
    (severity (string-ascii 20))
    (fine-amount uint)
  )
  (let
    (
      (violation-id (var-get next-violation-id))
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
      (current-violations (get violation-count license))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-inspector-authorized tx-sender))
              err-unauthorized)
    
    (map-set violations
      { violation-id: violation-id }
      {
        license-id: license-id,
        violation-type: violation-type,
        description: description,
        severity: severity,
        fine-amount: fine-amount,
        recorded-at: stacks-block-height,
        recorded-by: tx-sender,
        resolved: false,
        resolved-at: none
      })
    
    (map-set licenses
      { license-id: license-id }
      (merge license { violation-count: (+ current-violations u1) }))
    
    (var-set next-violation-id (+ violation-id u1))
    (ok violation-id))
)

;; Resolve violation (admin only)
(define-public (resolve-violation (violation-id uint))
  (let
    (
      (violation (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get resolved violation)) err-invalid-status)
    
    (map-set violations
      { violation-id: violation-id }
      (merge violation { resolved: true, resolved-at: (some stacks-block-height) }))
    (ok true))
)

;; Record inspection (inspector or admin)
(define-public (record-inspection
    (license-id uint)
    (passed bool)
    (notes (string-utf8 500))
    (violations-found uint)
  )
  (let
    (
      (inspection-id (var-get next-inspection-id))
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-inspector-authorized tx-sender))
              err-unauthorized)
    
    (map-set inspections
      { inspection-id: inspection-id }
      {
        license-id: license-id,
        inspector: tx-sender,
        inspection-date: stacks-block-height,
        passed: passed,
        notes: notes,
        violations-found: violations-found
      })
    
    (map-set licenses
      { license-id: license-id }
      (merge license { last-inspection: stacks-block-height }))
    
    (var-set next-inspection-id (+ inspection-id u1))
    (ok inspection-id))
)

;; Suspend license (admin only)
(define-public (suspend-license (license-id uint) (reason (string-utf8 256)) (duration-days uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
      (suspension-count (default-to u0 (get count (map-get? license-suspension-count { license-id: license-id }))))
      (suspension-until (+ stacks-block-height (* duration-days u144)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status license) status-active) err-invalid-status)
    
    (map-set licenses
      { license-id: license-id }
      (merge license { status: status-suspended }))
    
    (map-set suspensions
      { license-id: license-id, suspension-id: suspension-count }
      {
        reason: reason,
        suspended-at: stacks-block-height,
        suspended-until: suspension-until,
        lifted: false
      })
    
    (map-set license-suspension-count
      { license-id: license-id }
      { count: (+ suspension-count u1) })
    
    (ok true))
)

;; Lift suspension (admin only)
(define-public (lift-suspension (license-id uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
      (suspension-count (default-to u0 (get count (map-get? license-suspension-count { license-id: license-id }))))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status license) status-suspended) err-invalid-status)
    
    (map-set licenses
      { license-id: license-id }
      (merge license { status: status-active }))
    
    (if (> suspension-count u0)
      (map-set suspensions
        { license-id: license-id, suspension-id: (- suspension-count u1) }
        (merge (unwrap-panic (map-get? suspensions { license-id: license-id, suspension-id: (- suspension-count u1) }))
               { lifted: true }))
      true)
    
    (ok true))
)

;; Revoke license (admin only)
(define-public (revoke-license (license-id uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set licenses
      { license-id: license-id }
      (merge license { status: status-revoked }))
    (ok true))
)

;; Renew license
(define-public (renew-license (license-id uint) (duration-days uint))
  (let
    (
      (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
      (new-expiration (calculate-expiration duration-days))
    )
    (asserts! (is-eq tx-sender (get licensee license)) err-unauthorized)
    (asserts! (is-eq (get status license) status-active) err-invalid-status)
    
    (map-set licenses
      { license-id: license-id }
      (merge license { expires-at: new-expiration }))
    (ok true))
)

