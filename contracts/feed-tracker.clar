;; School Feeding Program Tracker - FeedTrack
;; A comprehensive smart contract for managing food distribution in schools
;; Ensures transparency and integrity in feeding programs

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_STUDENT_NOT_FOUND (err u101))
(define-constant ERR_STUDENT_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_FOOD (err u103))
(define-constant ERR_INVALID_QUANTITY (err u104))
(define-constant ERR_FOOD_NOT_FOUND (err u105))
(define-constant ERR_DISTRIBUTION_NOT_FOUND (err u106))
(define-constant ERR_INVALID_GRADE (err u107))
(define-constant ERR_EMPTY_NAME (err u108))

;; Data Variables
(define-data-var next-student-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var total-students uint u0)
(define-data-var total-distributions uint u0)
(define-data-var contract-admin principal CONTRACT_OWNER)

;; Data Maps

;; Student registry - maps student ID to student details
(define-map students
  { student-id: uint }
  {
    name: (string-ascii 50),
    grade: uint,
    registration-date: uint,
    is-active: bool,
    total-meals-received: uint
  }
)

;; Food inventory - maps food type to quantity and details
(define-map food-inventory
  { food-type: (string-ascii 20) }
  {
    quantity: uint,
    unit: (string-ascii 10),
    last-updated: uint,
    total-added: uint,
    total-distributed: uint
  }
)

;; Distribution records - maps distribution ID to distribution details
(define-map distributions
  { distribution-id: uint }
  {
    student-id: uint,
    food-type: (string-ascii 20),
    meal-type: (string-ascii 15),
    quantity: uint,
    timestamp: uint,
    distributed-by: principal
  }
)

;; Student-specific distribution history
(define-map student-distributions
  { student-id: uint, date: uint }
  {
    breakfast: bool,
    lunch: bool,
    snack: bool,
    total-quantity: uint
  }
)

;; Daily distribution summary
(define-map daily-summary
  { date: uint }
  {
    total-students-fed: uint,
    total-meals-distributed: uint,
    food-types-distributed: (list 10 (string-ascii 20))
  }
)

;; Authorized staff members
(define-map authorized-staff
  { staff-member: principal }
  { is-authorized: bool, role: (string-ascii 20) }
)

;; Helper Functions

;; Check if caller is authorized
(define-private (is-authorized (caller principal))
  (or
    (is-eq caller (var-get contract-admin))
    (default-to false (get is-authorized (map-get? authorized-staff { staff-member: caller })))
  )
)

;; Validate student name
(define-private (is-valid-name (name (string-ascii 50)))
  (> (len name) u0)
)

;; Validate grade level (1-12)
(define-private (is-valid-grade (grade uint))
  (and (>= grade u1) (<= grade u12))
)

;; Validate quantity
(define-private (is-valid-quantity (quantity uint))
  (> quantity u0)
)

;; Get current block height as date
(define-private (get-current-date)
  stacks-block-height
)

;; Public Functions

;; Register a new student
(define-public (register-student (name (string-ascii 50)) (grade uint))
  (let
    (
      (student-id (var-get next-student-id))
      (current-date (get-current-date))
    )
    (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-valid-name name) ERR_EMPTY_NAME)
    (asserts! (is-valid-grade grade) ERR_INVALID_GRADE)
    (asserts! (is-none (map-get? students { student-id: student-id })) ERR_STUDENT_ALREADY_EXISTS)
    
    (map-set students
      { student-id: student-id }
      {
        name: name,
        grade: grade,
        registration-date: current-date,
        is-active: true,
        total-meals-received: u0
      }
    )
    
    (var-set next-student-id (+ student-id u1))
    (var-set total-students (+ (var-get total-students) u1))
    
    (ok student-id)
  )
)

;; Add food to inventory
(define-public (add-food-supply (food-type (string-ascii 20)) (quantity uint) (unit (string-ascii 10)))
  (let
    (
      (current-date (get-current-date))
      (existing-food (map-get? food-inventory { food-type: food-type }))
    )
    (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-valid-quantity quantity) ERR_INVALID_QUANTITY)
    
    (match existing-food
      existing-record
      (map-set food-inventory
        { food-type: food-type }
        {
          quantity: (+ (get quantity existing-record) quantity),
          unit: unit,
          last-updated: current-date,
          total-added: (+ (get total-added existing-record) quantity),
          total-distributed: (get total-distributed existing-record)
        }
      )
      (map-set food-inventory
        { food-type: food-type }
        {
          quantity: quantity,
          unit: unit,
          last-updated: current-date,
          total-added: quantity,
          total-distributed: u0
        }
      )
    )
    
    (ok true)
  )
)

;; Distribute meal to student
(define-public (distribute-meal (student-id uint) (food-type (string-ascii 20)) (meal-type (string-ascii 15)) (quantity uint))
  (let
    (
      (distribution-id (var-get next-distribution-id))
      (current-date (get-current-date))
      (student (map-get? students { student-id: student-id }))
      (food (map-get? food-inventory { food-type: food-type }))
      (daily-key { student-id: student-id, date: current-date })
      (existing-daily (map-get? student-distributions daily-key))
    )
    (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-some student) ERR_STUDENT_NOT_FOUND)
    (asserts! (is-some food) ERR_FOOD_NOT_FOUND)
    (asserts! (is-valid-quantity quantity) ERR_INVALID_QUANTITY)
    
    (let ((food-record (unwrap-panic food)))
      (asserts! (>= (get quantity food-record) quantity) ERR_INSUFFICIENT_FOOD)
      
      ;; Update food inventory
      (map-set food-inventory
        { food-type: food-type }
        {
          quantity: (- (get quantity food-record) quantity),
          unit: (get unit food-record),
          last-updated: current-date,
          total-added: (get total-added food-record),
          total-distributed: (+ (get total-distributed food-record) quantity)
        }
      )
      
      ;; Record distribution
      (map-set distributions
        { distribution-id: distribution-id }
        {
          student-id: student-id,
          food-type: food-type,
          meal-type: meal-type,
          quantity: quantity,
          timestamp: current-date,
          distributed-by: tx-sender
        }
      )
      
      ;; Update student meal count
      (let ((student-record (unwrap-panic student)))
        (map-set students
          { student-id: student-id }
          {
            name: (get name student-record),
            grade: (get grade student-record),
            registration-date: (get registration-date student-record),
            is-active: (get is-active student-record),
            total-meals-received: (+ (get total-meals-received student-record) u1)
          }
        )
      )
      
      ;; Update daily distribution tracking
      (match existing-daily
        daily-record
        (map-set student-distributions
          daily-key
          {
            breakfast: (if (is-eq meal-type "breakfast") true (get breakfast daily-record)),
            lunch: (if (is-eq meal-type "lunch") true (get lunch daily-record)),
            snack: (if (is-eq meal-type "snack") true (get snack daily-record)),
            total-quantity: (+ (get total-quantity daily-record) quantity)
          }
        )
        (map-set student-distributions
          daily-key
          {
            breakfast: (is-eq meal-type "breakfast"),
            lunch: (is-eq meal-type "lunch"),
            snack: (is-eq meal-type "snack"),
            total-quantity: quantity
          }
        )
      )
      
      (var-set next-distribution-id (+ distribution-id u1))
      (var-set total-distributions (+ (var-get total-distributions) u1))
      
      (ok distribution-id)
    )
  )
)

;; Authorize staff member
(define-public (authorize-staff (staff-member principal) (role (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (map-set authorized-staff
      { staff-member: staff-member }
      { is-authorized: true, role: role }
    )
    (ok true)
  )
)

;; Revoke staff authorization
(define-public (revoke-staff-authorization (staff-member principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_NOT_AUTHORIZED)
    (map-delete authorized-staff { staff-member: staff-member })
    (ok true)
  )
)

;; Update student status
(define-public (update-student-status (student-id uint) (is-active bool))
  (let
    (
      (student (map-get? students { student-id: student-id }))
    )
    (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-some student) ERR_STUDENT_NOT_FOUND)
    
    (let ((student-record (unwrap-panic student)))
      (map-set students
        { student-id: student-id }
        {
          name: (get name student-record),
          grade: (get grade student-record),
          registration-date: (get registration-date student-record),
          is-active: is-active,
          total-meals-received: (get total-meals-received student-record)
        }
      )
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get student information
(define-read-only (get-student (student-id uint))
  (map-get? students { student-id: student-id })
)

;; Get food inventory for specific food type
(define-read-only (get-food-inventory (food-type (string-ascii 20)))
  (map-get? food-inventory { food-type: food-type })
)

;; Get distribution record
(define-read-only (get-distribution (distribution-id uint))
  (map-get? distributions { distribution-id: distribution-id })
)

;; Get student's daily meal record
(define-read-only (get-student-daily-meals (student-id uint) (date uint))
  (map-get? student-distributions { student-id: student-id, date: date })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-students: (var-get total-students),
    total-distributions: (var-get total-distributions),
    next-student-id: (var-get next-student-id),
    next-distribution-id: (var-get next-distribution-id),
    contract-admin: (var-get contract-admin)
  }
)

;; Check if staff member is authorized
(define-read-only (is-staff-authorized (staff-member principal))
  (default-to false (get is-authorized (map-get? authorized-staff { staff-member: staff-member })))
)

;; Get daily summary
(define-read-only (get-daily-summary (date uint))
  (map-get? daily-summary { date: date })
)

;; Check if student received specific meal type on date
(define-read-only (student-received-meal (student-id uint) (date uint) (meal-type (string-ascii 15)))
  (match (get-student-daily-meals student-id date)
    daily-meals
    (if (is-eq meal-type "breakfast")
      (get breakfast daily-meals)
      (if (is-eq meal-type "lunch")
        (get lunch daily-meals)
        (if (is-eq meal-type "snack")
          (get snack daily-meals)
          false
        )
      )
    )
    false
  )
)

