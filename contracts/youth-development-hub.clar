;; Youth Development Hub Contract
;; Manages mentorship programs, educational opportunities, skill development, and youth leadership

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-capacity-full (err u106))

;; Data Variables
(define-data-var total-youth uint u0)
(define-data-var total-mentors uint u0)
(define-data-var total-matches uint u0)
(define-data-var total-scholarships uint u0)
(define-data-var next-skill-id uint u1)
(define-data-var next-leadership-program-id uint u1)

;; Data Maps

;; Youth Profiles
(define-map youth-profiles
  { youth-id: uint }
  {
    participant: principal,
    age: uint,
    interests: (string-ascii 200),
    registration-block: uint,
    skills-count: uint,
    active: bool,
    parental-consent: bool
  }
)

;; Mentor Profiles
(define-map mentor-profiles
  { mentor-id: uint }
  {
    mentor: principal,
    expertise: (string-ascii 200),
    availability: (string-ascii 50),
    registration-block: uint,
    verified: bool,
    total-mentees: uint,
    max-capacity: uint
  }
)

;; Mentorship Matches
(define-map mentorship-matches
  { match-id: uint }
  {
    mentor-id: uint,
    youth-id: uint,
    start-block: uint,
    status: (string-ascii 20),
    sessions-logged: uint,
    goals: (string-ascii 200)
  }
)

;; Mentorship Sessions
(define-map mentorship-sessions
  { match-id: uint, session-id: uint }
  {
    session-block: uint,
    duration: uint,
    notes: (string-ascii 300),
    progress-rating: uint
  }
)

;; Scholarships
(define-map scholarships
  { scholarship-id: uint }
  {
    name: (string-ascii 100),
    amount: uint,
    provider: principal,
    eligibility: (string-ascii 200),
    deadline: uint,
    status: (string-ascii 20)
  }
)

;; Scholarship Applications
(define-map scholarship-applications
  { scholarship-id: uint, youth-id: uint }
  {
    application-block: uint,
    status: (string-ascii 20),
    awarded: bool
  }
)

;; Skills
(define-map youth-skills
  { skill-id: uint }
  {
    youth-id: uint,
    skill-name: (string-ascii 100),
    proficiency: uint,
    verified: bool,
    verifier: principal,
    recorded-block: uint
  }
)

;; Certifications
(define-map certifications
  { youth-id: uint, certification-id: uint }
  {
    name: (string-ascii 100),
    issuer: principal,
    issue-block: uint,
    expiry-block: uint
  }
)

;; Leadership Programs
(define-map leadership-programs
  { program-id: uint }
  {
    name: (string-ascii 100),
    coordinator: principal,
    capacity: uint,
    enrolled: uint,
    start-block: uint,
    duration: uint,
    focus-area: (string-ascii 100)
  }
)

;; Program Participation
(define-map program-participation
  { program-id: uint, youth-id: uint }
  {
    enrollment-block: uint,
    completion-status: (string-ascii 20),
    hours-completed: uint,
    leadership-role: (string-ascii 50)
  }
)

;; Community Service
(define-map community-service
  { youth-id: uint, service-id: uint }
  {
    project-name: (string-ascii 100),
    hours: uint,
    service-block: uint,
    organization: (string-ascii 100),
    verified: bool
  }
)

;; Read-only functions

(define-read-only (get-youth-profile (youth-id uint))
  (map-get? youth-profiles { youth-id: youth-id })
)

(define-read-only (get-mentor-profile (mentor-id uint))
  (map-get? mentor-profiles { mentor-id: mentor-id })
)

(define-read-only (get-mentorship-match (match-id uint))
  (map-get? mentorship-matches { match-id: match-id })
)

(define-read-only (get-scholarship (scholarship-id uint))
  (map-get? scholarships { scholarship-id: scholarship-id })
)

(define-read-only (get-scholarship-application (scholarship-id uint) (youth-id uint))
  (map-get? scholarship-applications { scholarship-id: scholarship-id, youth-id: youth-id })
)

(define-read-only (get-youth-skill (skill-id uint))
  (map-get? youth-skills { skill-id: skill-id })
)

(define-read-only (get-leadership-program (program-id uint))
  (map-get? leadership-programs { program-id: program-id })
)

(define-read-only (get-program-participation (program-id uint) (youth-id uint))
  (map-get? program-participation { program-id: program-id, youth-id: youth-id })
)

(define-read-only (get-total-youth)
  (ok (var-get total-youth))
)

(define-read-only (get-total-mentors)
  (ok (var-get total-mentors))
)

(define-read-only (get-total-matches)
  (ok (var-get total-matches))
)

;; Public functions

;; Register Youth
(define-public (register-youth (age uint) (interests (string-ascii 200)) (parental-consent bool))
  (let
    (
      (youth-id (+ (var-get total-youth) u1))
    )
    (asserts! (> age u0) err-invalid-input)
    (asserts! (< age u26) err-invalid-input)
    
    (map-set youth-profiles
      { youth-id: youth-id }
      {
        participant: tx-sender,
        age: age,
        interests: interests,
        registration-block: stacks-block-height,
        skills-count: u0,
        active: true,
        parental-consent: parental-consent
      }
    )
    (var-set total-youth youth-id)
    (ok youth-id)
  )
)

;; Register Mentor
(define-public (register-mentor (expertise (string-ascii 200)) (availability (string-ascii 50)) (max-capacity uint))
  (let
    (
      (mentor-id (+ (var-get total-mentors) u1))
    )
    (asserts! (> (len expertise) u0) err-invalid-input)
    (asserts! (> max-capacity u0) err-invalid-input)
    
    (map-set mentor-profiles
      { mentor-id: mentor-id }
      {
        mentor: tx-sender,
        expertise: expertise,
        availability: availability,
        registration-block: stacks-block-height,
        verified: false,
        total-mentees: u0,
        max-capacity: max-capacity
      }
    )
    (var-set total-mentors mentor-id)
    (ok mentor-id)
  )
)

;; Verify Mentor
(define-public (verify-mentor (mentor-id uint))
  (let
    (
      (mentor (unwrap! (get-mentor-profile mentor-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set mentor-profiles
      { mentor-id: mentor-id }
      (merge mentor { verified: true })
    )
    (ok true)
  )
)

;; Create Mentorship Match
(define-public (create-mentorship-match (mentor-id uint) (youth-id uint) (goals (string-ascii 200)))
  (let
    (
      (mentor (unwrap! (get-mentor-profile mentor-id) err-not-found))
      (youth (unwrap! (get-youth-profile youth-id) err-not-found))
      (match-id (+ (var-get total-matches) u1))
    )
    (asserts! (get verified mentor) err-not-verified)
    (asserts! (get active youth) err-invalid-input)
    (asserts! (< (get total-mentees mentor) (get max-capacity mentor)) err-capacity-full)
    
    (map-set mentorship-matches
      { match-id: match-id }
      {
        mentor-id: mentor-id,
        youth-id: youth-id,
        start-block: stacks-block-height,
        status: "active",
        sessions-logged: u0,
        goals: goals
      }
    )
    
    (map-set mentor-profiles
      { mentor-id: mentor-id }
      (merge mentor { total-mentees: (+ (get total-mentees mentor) u1) })
    )
    
    (var-set total-matches match-id)
    (ok match-id)
  )
)

;; Log Mentorship Session
(define-public (log-mentorship-session 
  (match-id uint)
  (session-id uint)
  (duration uint)
  (notes (string-ascii 300))
  (progress-rating uint))
  (let
    (
      (match (unwrap! (get-mentorship-match match-id) err-not-found))
    )
    (asserts! (<= progress-rating u10) err-invalid-input)
    
    (map-set mentorship-sessions
      { match-id: match-id, session-id: session-id }
      {
        session-block: stacks-block-height,
        duration: duration,
        notes: notes,
        progress-rating: progress-rating
      }
    )
    
    (map-set mentorship-matches
      { match-id: match-id }
      (merge match { sessions-logged: (+ (get sessions-logged match) u1) })
    )
    (ok true)
  )
)

;; Create Scholarship
(define-public (create-scholarship
  (scholarship-id uint)
  (name (string-ascii 100))
  (amount uint)
  (eligibility (string-ascii 200))
  (deadline uint))
  (begin
    (asserts! (> amount u0) err-invalid-input)
    (asserts! (> deadline stacks-block-height) err-invalid-input)
    
    (map-set scholarships
      { scholarship-id: scholarship-id }
      {
        name: name,
        amount: amount,
        provider: tx-sender,
        eligibility: eligibility,
        deadline: deadline,
        status: "open"
      }
    )
    (var-set total-scholarships (+ (var-get total-scholarships) u1))
    (ok true)
  )
)

;; Apply for Scholarship
(define-public (apply-for-scholarship (scholarship-id uint) (youth-id uint))
  (let
    (
      (scholarship (unwrap! (get-scholarship scholarship-id) err-not-found))
      (youth (unwrap! (get-youth-profile youth-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get participant youth)) err-unauthorized)
    (asserts! (< stacks-block-height (get deadline scholarship)) err-invalid-input)
    (asserts! (is-none (get-scholarship-application scholarship-id youth-id)) err-already-exists)
    
    (map-set scholarship-applications
      { scholarship-id: scholarship-id, youth-id: youth-id }
      {
        application-block: stacks-block-height,
        status: "pending",
        awarded: false
      }
    )
    (ok true)
  )
)

;; Award Scholarship
(define-public (award-scholarship (scholarship-id uint) (youth-id uint))
  (let
    (
      (scholarship (unwrap! (get-scholarship scholarship-id) err-not-found))
      (application (unwrap! (get-scholarship-application scholarship-id youth-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get provider scholarship)) err-unauthorized)
    
    (map-set scholarship-applications
      { scholarship-id: scholarship-id, youth-id: youth-id }
      (merge application { status: "awarded", awarded: true })
    )
    (ok true)
  )
)

;; Record Youth Skill
(define-public (record-youth-skill (youth-id uint) (skill-name (string-ascii 100)) (proficiency uint))
  (let
    (
      (skill-id (var-get next-skill-id))
      (youth (unwrap! (get-youth-profile youth-id) err-not-found))
    )
    (asserts! (<= proficiency u10) err-invalid-input)
    
    (map-set youth-skills
      { skill-id: skill-id }
      {
        youth-id: youth-id,
        skill-name: skill-name,
        proficiency: proficiency,
        verified: false,
        verifier: tx-sender,
        recorded-block: stacks-block-height
      }
    )
    
    (map-set youth-profiles
      { youth-id: youth-id }
      (merge youth { skills-count: (+ (get skills-count youth) u1) })
    )
    
    (var-set next-skill-id (+ skill-id u1))
    (ok skill-id)
  )
)

;; Verify Youth Skill
(define-public (verify-youth-skill (skill-id uint))
  (let
    (
      (skill (unwrap! (get-youth-skill skill-id) err-not-found))
    )
    (map-set youth-skills
      { skill-id: skill-id }
      (merge skill { verified: true, verifier: tx-sender })
    )
    (ok true)
  )
)

;; Award Certification
(define-public (award-certification
  (youth-id uint)
  (certification-id uint)
  (name (string-ascii 100))
  (expiry-block uint))
  (begin
    (asserts! (is-some (get-youth-profile youth-id)) err-not-found)
    (asserts! (> expiry-block stacks-block-height) err-invalid-input)
    
    (map-set certifications
      { youth-id: youth-id, certification-id: certification-id }
      {
        name: name,
        issuer: tx-sender,
        issue-block: stacks-block-height,
        expiry-block: expiry-block
      }
    )
    (ok true)
  )
)

;; Create Leadership Program
(define-public (create-leadership-program
  (name (string-ascii 100))
  (capacity uint)
  (duration uint)
  (focus-area (string-ascii 100)))
  (let
    (
      (program-id (var-get next-leadership-program-id))
    )
    (asserts! (> capacity u0) err-invalid-input)
    (asserts! (> duration u0) err-invalid-input)
    
    (map-set leadership-programs
      { program-id: program-id }
      {
        name: name,
        coordinator: tx-sender,
        capacity: capacity,
        enrolled: u0,
        start-block: stacks-block-height,
        duration: duration,
        focus-area: focus-area
      }
    )
    (var-set next-leadership-program-id (+ program-id u1))
    (ok program-id)
  )
)

;; Enroll in Leadership Program
(define-public (enroll-in-leadership-program (program-id uint) (youth-id uint) (leadership-role (string-ascii 50)))
  (let
    (
      (program (unwrap! (get-leadership-program program-id) err-not-found))
      (youth (unwrap! (get-youth-profile youth-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get participant youth)) err-unauthorized)
    (asserts! (< (get enrolled program) (get capacity program)) err-capacity-full)
    (asserts! (is-none (get-program-participation program-id youth-id)) err-already-exists)
    
    (map-set program-participation
      { program-id: program-id, youth-id: youth-id }
      {
        enrollment-block: stacks-block-height,
        completion-status: "enrolled",
        hours-completed: u0,
        leadership-role: leadership-role
      }
    )
    
    (map-set leadership-programs
      { program-id: program-id }
      (merge program { enrolled: (+ (get enrolled program) u1) })
    )
    (ok true)
  )
)

;; Log Community Service
(define-public (log-community-service
  (youth-id uint)
  (service-id uint)
  (project-name (string-ascii 100))
  (hours uint)
  (organization (string-ascii 100)))
  (begin
    (asserts! (is-some (get-youth-profile youth-id)) err-not-found)
    (asserts! (> hours u0) err-invalid-input)
    
    (map-set community-service
      { youth-id: youth-id, service-id: service-id }
      {
        project-name: project-name,
        hours: hours,
        service-block: stacks-block-height,
        organization: organization,
        verified: false
      }
    )
    (ok true)
  )
)

;; Update Match Status
(define-public (update-match-status (match-id uint) (new-status (string-ascii 20)))
  (let
    (
      (match (unwrap! (get-mentorship-match match-id) err-not-found))
    )
    (map-set mentorship-matches
      { match-id: match-id }
      (merge match { status: new-status })
    )
    (ok true)
  )
)

;; Update Youth Profile Status
(define-public (update-youth-status (youth-id uint) (active bool))
  (let
    (
      (youth (unwrap! (get-youth-profile youth-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get participant youth)) err-unauthorized)
    
    (map-set youth-profiles
      { youth-id: youth-id }
      (merge youth { active: active })
    )
    (ok true)
  )
)

