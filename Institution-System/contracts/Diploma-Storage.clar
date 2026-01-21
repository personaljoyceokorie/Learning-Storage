;; Academic Credentials Registry - Blockchain Certification Platform Contract
;; This smart contract provides a decentralized system for educational institutions to issue,
;; manage, and verify academic credentials on the blockchain. It enables tamper-proof recording
;; of educational achievements while maintaining institutional control and student privacy.

;; Authorization errors - returned when caller lacks required permissions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u101))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u115))

;; Entity lookup errors - returned when referenced entities don't exist
(define-constant ERR-INSTITUTION-NOT-FOUND (err u102))
(define-constant ERR-COURSE-NOT-FOUND (err u103))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u107))
(define-constant ERR-STUDENT-NOT-ENROLLED (err u109))

;; Duplicate prevention errors - returned when attempting to create existing records
(define-constant ERR-COURSE-ALREADY-EXISTS (err u104))
(define-constant ERR-CERTIFICATE-ALREADY-EXISTS (err u108))

;; Validation errors - returned when input parameters fail validation checks
(define-constant ERR-INVALID-DURATION (err u105))
(define-constant ERR-INVALID-CREDITS (err u106))
(define-constant ERR-INVALID-GRADE (err u111))
(define-constant ERR-INVALID-INPUT-LENGTH (err u113))
(define-constant ERR-INVALID-PRINCIPAL (err u116))
(define-constant ERR-INVALID-ID (err u117))
(define-constant ERR-INVALID-HASH (err u118))

;; Approval status errors - returned when entities lack required approval
(define-constant ERR-COURSE-NOT-APPROVED (err u110))
(define-constant ERR-INSTITUTION-NOT-APPROVED (err u112))
(define-constant ERR-CERTIFICATE-EXPIRED (err u114))

;; Course duration constraints - minimum 1 week, maximum 52 weeks (1 year)
(define-constant min-course-weeks u1)
(define-constant max-course-weeks u52)

;; Credit hour constraints - academic courses typically range from 1-10 credit hours
(define-constant min-credit-hours u1)
(define-constant max-credit-hours u10)

;; Grade percentage constraints - standard 0-100 scale for academic grading
(define-constant min-grade-value u0)
(define-constant max-grade-value u100)

;; String length limits - prevents excessive storage usage and ensures reasonable data sizes
(define-constant max-name-chars u256)
(define-constant max-description-chars u512)

;; Certificate validity period - 520 weeks equals approximately 10 years
(define-constant certificate-validity-weeks u520)

;; Hash length requirement - SHA256 produces 32-byte hashes for verification
(define-constant expected-hash-bytes u32)

;; Contract deployer receives administrative privileges for system oversight
(define-constant system-admin tx-sender)

;; Institution registry - stores all registered educational institutions with their accreditation status
(define-map institution-registry
  { institution-id: uint }
  {
    name: (string-ascii 256),
    wallet: principal,
    accredited: bool,
    tier: uint,
    registered-at: uint
  }
)

;; Course catalog - contains all academic courses with their metadata and approval status
(define-map course-catalog
  { course-id: uint }
  {
    title: (string-ascii 256),
    institution-id: uint,
    description: (string-ascii 512),
    duration-weeks: uint,
    credits: uint,
    accredited: bool,
    created-at: uint,
    instructor: principal
  }
)

;; Enrollment records - tracks student participation in courses including completion status
(define-map enrollment-records
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    completed: bool,
    grade: (optional uint),
    completed-at: (optional uint)
  }
)

;; Certificate registry - immutable records of issued academic certificates with verification data
(define-map certificate-registry
  { certificate-id: uint }
  {
    recipient: principal,
    course-id: uint,
    institution-id: uint,
    issued-at: uint,
    expires-at: uint,
    grade: uint,
    verification-hash: (buff 32),
    valid: bool
  }
)

;; Institution ID tracker - monotonically increasing counter for unique institution identifiers
(define-data-var next-institution-id uint u0)

;; Course ID tracker - monotonically increasing counter for unique course identifiers
(define-data-var next-course-id uint u0)

;; Certificate ID tracker - monotonically increasing counter for unique certificate identifiers
(define-data-var next-certificate-id uint u0)

;; Quick lookup map for checking if an institution wallet has accreditation approval
(define-map accredited-institutions principal bool)

;; Course prerequisites - stores list of required prerequisite courses for advanced courses
(define-map course-prerequisites
  { course-id: uint }
  { required-courses: (list 10 uint) }
)

;; Validates text fields have content and don't exceed maximum name length
(define-private (is-valid-name (text (string-ascii 256)))
  (and (> (len text) u0) (<= (len text) max-name-chars))
)

;; Validates description fields have content and don't exceed maximum description length
(define-private (is-valid-description (text (string-ascii 512)))
  (and (> (len text) u0) (<= (len text) max-description-chars))
)

;; Validates course duration falls within acceptable weekly range
(define-private (is-valid-duration (weeks uint))
  (and (>= weeks min-course-weeks) (<= weeks max-course-weeks))
)

;; Validates credit hours fall within standard academic range
(define-private (is-valid-credits (credits uint))
  (and (>= credits min-credit-hours) (<= credits max-credit-hours))
)

;; Validates grade is within standard 0-100 percentage scale
(define-private (is-valid-grade (grade uint))
  (and (>= grade min-grade-value) (<= grade max-grade-value))
)

;; Validates principal is legitimate and not the burn address
(define-private (is-valid-principal (addr principal))
  (not (is-eq addr 'SP000000000000000000002Q6VF78))
)

;; Validates numeric identifier is positive (greater than zero)
(define-private (is-valid-id (id uint))
  (> id u0)
)

;; Validates hash buffer is exactly 32 bytes as required for SHA256
(define-private (is-valid-hash (hash (buff 32)))
  (is-eq (len hash) expected-hash-bytes)
)

;; Validates accreditation tier is within 1-5 range
(define-private (is-valid-tier (tier uint))
  (and (> tier u0) (<= tier u5))
)

;; Registers new educational institution in the system with basic information
;; Only system administrator can register institutions to prevent unauthorized registrations
;; Returns the newly assigned institution identifier for reference
(define-public (register-institution (institution-name (string-ascii 256)) (institution-wallet principal))
  (let ((institution-id (+ (var-get next-institution-id) u1)))
    (asserts! (is-eq tx-sender system-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-name institution-name) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-principal institution-wallet) ERR-INVALID-PRINCIPAL)
    (map-set institution-registry
      { institution-id: institution-id }
      {
        name: institution-name,
        wallet: institution-wallet,
        accredited: false,
        tier: u1,
        registered-at: block-height
      }
    )
    (var-set next-institution-id institution-id)
    (ok institution-id)
  )
)

;; Approves institution accreditation with specified quality tier level
;; Administrator validates institution meets standards before granting accreditation
;; Updates both main registry and quick-lookup map for efficient queries
(define-public (approve-institution (institution-id uint) (accreditation-tier uint))
  (let ((institution (unwrap! (map-get? institution-registry { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-eq tx-sender system-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (asserts! (is-valid-tier accreditation-tier) ERR-INVALID-INPUT-LENGTH)
    (map-set institution-registry
      { institution-id: institution-id }
      (merge institution { accredited: true, tier: accreditation-tier })
    )
    (map-set accredited-institutions (get wallet institution) true)
    (ok true)
  )
)

;; Creates new academic course under accredited institution
;; Institution or admin can create courses to build educational offerings
;; Returns newly generated course identifier for tracking
(define-public (create-course 
  (course-title (string-ascii 256))
  (institution-id uint)
  (course-description (string-ascii 512))
  (weeks uint)
  (credit-hours uint)
  (instructor-wallet principal))
  (let ((course-id (+ (var-get next-course-id) u1))
        (institution (unwrap! (map-get? institution-registry { institution-id: institution-id }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (get accredited institution) ERR-INSTITUTION-NOT-APPROVED)
    (asserts! (or (is-eq tx-sender (get wallet institution)) (is-eq tx-sender system-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-name course-title) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (asserts! (is-valid-description course-description) ERR-INVALID-INPUT-LENGTH)
    (asserts! (is-valid-duration weeks) ERR-INVALID-DURATION)
    (asserts! (is-valid-credits credit-hours) ERR-INVALID-CREDITS)
    (asserts! (is-valid-principal instructor-wallet) ERR-INVALID-PRINCIPAL)
    (map-set course-catalog
      { course-id: course-id }
      {
        title: course-title,
        institution-id: institution-id,
        description: course-description,
        duration-weeks: weeks,
        credits: credit-hours,
        accredited: false,
        created-at: block-height,
        instructor: instructor-wallet
      }
    )
    (var-set next-course-id course-id)
    (ok course-id)
  )
)

;; Approves course for official accreditation after quality review
;; Admin or parent institution can approve courses meeting standards
;; Only courses from accredited institutions can receive accreditation
(define-public (approve-course (course-id uint))
  (let ((course (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id course) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender system-admin) (is-eq tx-sender (get wallet institution))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (get accredited institution) ERR-INSTITUTION-NOT-APPROVED)
    (map-set course-catalog
      { course-id: course-id }
      (merge course { accredited: true })
    )
    (ok true)
  )
)

;; Enrolls student in accredited course to begin academic work
;; Student, institution, or instructor can initiate enrollment
;; Prevents duplicate enrollments for same student-course combination
(define-public (enroll-student (student-wallet principal) (course-id uint))
  (let ((course (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id course) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (get accredited course) ERR-COURSE-NOT-APPROVED)
    (asserts! (is-valid-principal student-wallet) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (or (is-eq tx-sender student-wallet) 
                  (is-eq tx-sender (get wallet institution))
                  (is-eq tx-sender (get instructor course))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? enrollment-records { student: student-wallet, course-id: course-id })) ERR-CERTIFICATE-ALREADY-EXISTS)
    (map-set enrollment-records
      { student: student-wallet, course-id: course-id }
      {
        enrolled-at: block-height,
        completed: false,
        grade: none,
        completed-at: none
      }
    )
    (ok true)
  )
)

;; Records student course completion with final grade assignment
;; Instructor or institution records completion after coursework verification
;; Stores completion timestamp and final grade for certificate issuance
(define-public (complete-course (student-wallet principal) (course-id uint) (final-grade uint))
  (let ((course (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (enrollment (unwrap! (map-get? enrollment-records { student: student-wallet, course-id: course-id }) ERR-STUDENT-NOT-ENROLLED))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id course) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get instructor course))
                  (is-eq tx-sender (get wallet institution))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal student-wallet) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-grade final-grade) ERR-INVALID-GRADE)
    (map-set enrollment-records
      { student: student-wallet, course-id: course-id }
      (merge enrollment {
        completed: true,
        grade: (some final-grade),
        completed-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; Issues blockchain certificate for completed coursework
;; Creates immutable credential record with verification hash
;; Only authorized institution or instructor can issue certificates
(define-public (issue-certificate (student-wallet principal) (course-id uint) (hash-data (buff 32)))
  (let ((certificate-id (+ (var-get next-certificate-id) u1))
        (course (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (enrollment (unwrap! (map-get? enrollment-records { student: student-wallet, course-id: course-id }) ERR-STUDENT-NOT-ENROLLED))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id course) }) ERR-INSTITUTION-NOT-FOUND))
        (student-grade (unwrap! (get grade enrollment) ERR-INVALID-GRADE)))
    (asserts! (get completed enrollment) ERR-STUDENT-NOT-ENROLLED)
    (asserts! (is-valid-principal student-wallet) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-hash hash-data) ERR-INVALID-HASH)
    (asserts! (or (is-eq tx-sender (get wallet institution))
                  (is-eq tx-sender (get instructor course))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? certificate-registry { certificate-id: certificate-id })) ERR-CERTIFICATE-ALREADY-EXISTS)
    (map-set certificate-registry
      { certificate-id: certificate-id }
      {
        recipient: student-wallet,
        course-id: course-id,
        institution-id: (get institution-id course),
        issued-at: block-height,
        expires-at: (+ block-height certificate-validity-weeks),
        grade: student-grade,
        verification-hash: hash-data,
        valid: true
      }
    )
    (var-set next-certificate-id certificate-id)
    (ok certificate-id)
  )
)

;; Verifies certificate authenticity and current validity status
;; Checks certificate exists, remains valid, and has not expired
;; Returns complete certificate details for verification purposes
(define-read-only (verify-certificate (certificate-id uint))
  (let ((cert (unwrap! (map-get? certificate-registry { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND)))
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (asserts! (get valid cert) ERR-CERTIFICATE-NOT-FOUND)
    (asserts! (> (get expires-at cert) block-height) ERR-CERTIFICATE-EXPIRED)
    (ok cert)
  )
)

;; Retrieves complete institution record by identifier
;; Returns optional result - none if institution doesn't exist
(define-read-only (get-institution (institution-id uint))
  (begin
    (asserts! (is-valid-id institution-id) ERR-INVALID-ID)
    (ok (map-get? institution-registry { institution-id: institution-id }))
  )
)

;; Retrieves complete course record by identifier
;; Returns optional result - none if course doesn't exist
(define-read-only (get-course (course-id uint))
  (begin
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (ok (map-get? course-catalog { course-id: course-id }))
  )
)

;; Retrieves student enrollment record for specific course
;; Returns optional result - none if enrollment doesn't exist
(define-read-only (get-enrollment (student-wallet principal) (course-id uint))
  (begin
    (asserts! (is-valid-principal student-wallet) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (ok (map-get? enrollment-records { student: student-wallet, course-id: course-id }))
  )
)

;; Retrieves complete certificate record by identifier
;; Returns optional result - none if certificate doesn't exist
(define-read-only (get-certificate (certificate-id uint))
  (begin
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (ok (map-get? certificate-registry { certificate-id: certificate-id }))
  )
)

;; Checks if institution wallet has accreditation approval
;; Returns false if institution not found or not accredited
(define-read-only (is-institution-accredited (institution-wallet principal))
  (begin
    (asserts! (is-valid-principal institution-wallet) ERR-INVALID-PRINCIPAL)
    (ok (default-to false (map-get? accredited-institutions institution-wallet)))
  )
)

;; Returns total count of registered institutions in system
(define-read-only (get-institution-count)
  (ok (var-get next-institution-id))
)

;; Returns total count of created courses in system
(define-read-only (get-course-count)
  (ok (var-get next-course-id))
)

;; Returns total count of issued certificates in system
(define-read-only (get-certificate-count)
  (ok (var-get next-certificate-id))
)

;; Revokes previously issued certificate by marking invalid
;; Admin or issuing institution can revoke for fraud or errors
;; Certificate remains in registry but marked as no longer valid
(define-public (revoke-certificate (certificate-id uint))
  (let ((cert (unwrap! (map-get? certificate-registry { certificate-id: certificate-id }) ERR-CERTIFICATE-NOT-FOUND))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id cert) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-valid-id certificate-id) ERR-INVALID-ID)
    (asserts! (or (is-eq tx-sender system-admin)
                  (is-eq tx-sender (get wallet institution))) ERR-UNAUTHORIZED-ACCESS)
    (map-set certificate-registry
      { certificate-id: certificate-id }
      (merge cert { valid: false })
    )
    (ok true)
  )
)

;; Transfers course to new instructor while maintaining course integrity
;; Current instructor or institution can reassign instructorship
;; Useful for instructor changes or administrative adjustments
(define-public (transfer-instructor (course-id uint) (new-instructor principal))
  (let ((course (unwrap! (map-get? course-catalog { course-id: course-id }) ERR-COURSE-NOT-FOUND))
        (institution (unwrap! (map-get? institution-registry { institution-id: (get institution-id course) }) ERR-INSTITUTION-NOT-FOUND)))
    (asserts! (is-valid-id course-id) ERR-INVALID-ID)
    (asserts! (is-valid-principal new-instructor) ERR-INVALID-PRINCIPAL)
    (asserts! (or (is-eq tx-sender (get instructor course))
                  (is-eq tx-sender (get wallet institution))) ERR-UNAUTHORIZED-ACCESS)
    (map-set course-catalog
      { course-id: course-id }
      (merge course { instructor: new-instructor })
    )
    (ok true)
  )
)