;; Knowledge Core - Adaptive Learning Rewards with Skill Verification
;; A smart contract for incentivizing learning through verified skill assessment

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_SKILL_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_COMPLETED (err u102))
(define-constant ERR_INSUFFICIENT_SCORE (err u103))
(define-constant ERR_INVALID_SKILL_ID (err u104))
(define-constant ERR_USER_NOT_FOUND (err u105))

;; Data Variables
(define-data-var skill-counter uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps
;; Skills registry with metadata
(define-map skills
    uint ;; skill-id
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        difficulty: uint, ;; 1=beginner, 2=intermediate, 3=advanced
        base-reward: uint,
        creator: principal,
        active: bool
    }
)

;; User progress tracking
(define-map user-skills
    {user: principal, skill-id: uint}
    {
        completed: bool,
        score: uint,
        completion-time: uint,
        attempts: uint,
        reward-claimed: bool
    }
)

;; User profiles with adaptive learning data
(define-map user-profiles
    principal
    {
        total-skills-completed: uint,
        total-rewards-earned: uint,
        learning-streak: uint,
        last-activity: uint,
        skill-level: uint ;; adaptive level based on performance
    }
)

;; Skill prerequisites
(define-map skill-prerequisites
    uint ;; skill-id
    (list 10 uint) ;; prerequisite skill-ids
)

;; Read-only functions

;; Get skill information
(define-read-only (get-skill (skill-id uint))
    (map-get? skills skill-id)
)

;; Get user progress for a specific skill
(define-read-only (get-user-skill-progress (user principal) (skill-id uint))
    (map-get? user-skills {user: user, skill-id: skill-id})
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Check if user meets prerequisites for a skill
(define-read-only (check-prerequisites (user principal) (skill-id uint))
    (let ((prerequisites (default-to (list) (map-get? skill-prerequisites skill-id))))
        (fold check-single-prerequisite prerequisites {user: user, valid: true})
    )
)

;; Helper function for prerequisite checking
(define-private (check-single-prerequisite (prereq-skill-id uint) (acc {user: principal, valid: bool}))
    (if (get valid acc)
        (let ((user-progress (map-get? user-skills {user: (get user acc), skill-id: prereq-skill-id})))
            {
                user: (get user acc),
                valid: (match user-progress
                    some-progress (get completed some-progress)
                    false
                )
            }
        )
        acc
    )
)

;; Calculate adaptive reward based on user performance and skill level
(define-read-only (calculate-adaptive-reward (user principal) (skill-id uint) (score uint))
    (let (
        (skill-info (unwrap! (get-skill skill-id) u0))
        (user-profile (default-to {total-skills-completed: u0, total-rewards-earned: u0, learning-streak: u0, last-activity: u0, skill-level: u1} (get-user-profile user)))
        (base-reward (get base-reward skill-info))
        (difficulty (get difficulty skill-info))
        (user-level (get skill-level user-profile))
        (streak-bonus (if (> (get learning-streak user-profile) u5) u20 u0))
        (score-multiplier (if (>= score u90) u150 (if (>= score u80) u120 u100)))
    )
    (/ (* base-reward score-multiplier (+ u100 streak-bonus)) u100))
)

;; Public functions

;; Create a new skill (only contract owner or authorized creators)
(define-public (create-skill (name (string-ascii 50)) (description (string-ascii 200)) (difficulty uint) (base-reward uint))
    (let ((skill-id (+ (var-get skill-counter) u1)))
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-authorized-creator tx-sender)) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= difficulty u1) (<= difficulty u3)) ERR_INVALID_SKILL_ID)
        
        (map-set skills skill-id {
            name: name,
            description: description,
            difficulty: difficulty,
            base-reward: base-reward,
            creator: tx-sender,
            active: true
        })
        
        (var-set skill-counter skill-id)
        (ok skill-id)
    )
)

;; Set prerequisites for a skill
(define-public (set-skill-prerequisites (skill-id uint) (prerequisites (list 10 uint)))
    (let ((skill-info (unwrap! (get-skill skill-id) ERR_SKILL_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get creator skill-info)) ERR_NOT_AUTHORIZED)
        (map-set skill-prerequisites skill-id prerequisites)
        (ok true)
    )
)

;; Complete a skill assessment
(define-public (complete-skill (skill-id uint) (score uint))
    (let (
        (skill-info (unwrap! (get-skill skill-id) ERR_SKILL_NOT_FOUND))
        (existing-progress (map-get? user-skills {user: tx-sender, skill-id: skill-id}))
        (prerequisites-met (get valid (check-prerequisites tx-sender skill-id)))
        (min-passing-score u70)
    )
    (asserts! (get active skill-info) ERR_SKILL_NOT_FOUND)
    (asserts! prerequisites-met ERR_NOT_AUTHORIZED)
    (asserts! (>= score min-passing-score) ERR_INSUFFICIENT_SCORE)
    
    ;; Check if already completed
    (match existing-progress
        some-progress (asserts! (not (get completed some-progress)) ERR_ALREADY_COMPLETED)
        true ;; No existing progress, can proceed
    )
    
    ;; Update user skill progress
    (map-set user-skills {user: tx-sender, skill-id: skill-id} {
        completed: true,
        score: score,
        completion-time: stacks-block-height,
        attempts: (match existing-progress
            some-progress (+ (get attempts some-progress) u1)
            u1
        ),
        reward-claimed: false
    })
    
    ;; Update user profile
    (update-user-profile tx-sender skill-id score)
    
    (ok true)
    )
)

;; Claim reward for completed skill
(define-public (claim-reward (skill-id uint))
    (let (
        (skill-info (unwrap! (get-skill skill-id) ERR_SKILL_NOT_FOUND))
        (user-progress (unwrap! (get-user-skill-progress tx-sender skill-id) ERR_USER_NOT_FOUND))
        (reward-amount (calculate-adaptive-reward tx-sender skill-id (get score user-progress)))
    )
    (asserts! (get completed user-progress) ERR_NOT_AUTHORIZED)
    (asserts! (not (get reward-claimed user-progress)) ERR_ALREADY_COMPLETED)
    
    ;; Mark reward as claimed
    (map-set user-skills {user: tx-sender, skill-id: skill-id}
        (merge user-progress {reward-claimed: true}))
    
    ;; Update total rewards distributed
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
    
    ;; In a real implementation, you would transfer STX tokens here
    ;; (try! (stx-transfer? reward-amount (as-contract tx-sender) tx-sender))
    
    (ok reward-amount)
    )
)

;; Private helper functions

;; Check if user is authorized creator (simplified - in real implementation, would have more complex logic)
(define-private (is-authorized-creator (user principal))
    (is-eq user CONTRACT_OWNER) ;; Simplified: only owner can create skills
)

;; Update user profile after skill completion
(define-private (update-user-profile (user principal) (skill-id uint) (score uint))
    (let (
        (current-profile (default-to {total-skills-completed: u0, total-rewards-earned: u0, learning-streak: u0, last-activity: u0, skill-level: u1} (get-user-profile user)))
        (new-streak (calculate-learning-streak user))
        (new-skill-level (calculate-user-skill-level current-profile score))
    )
    (map-set user-profiles user {
        total-skills-completed: (+ (get total-skills-completed current-profile) u1),
        total-rewards-earned: (get total-rewards-earned current-profile), ;; Updated when reward is claimed
        learning-streak: new-streak,
        last-activity: stacks-block-height,
        skill-level: new-skill-level
    })
    true)
)

;; Calculate learning streak (simplified)
(define-private (calculate-learning-streak (user principal))
    (let ((profile (get-user-profile user)))
        (match profile
            some-profile (if (<= (- stacks-block-height (get last-activity some-profile)) u144) ;; ~1 day in blocks
                            (+ (get learning-streak some-profile) u1)
                            u1)
            u1
        )
    )
)

;; Calculate adaptive skill level based on performance
(define-private (calculate-user-skill-level (profile {total-skills-completed: uint, total-rewards-earned: uint, learning-streak: uint, last-activity: uint, skill-level: uint}) (latest-score uint))
    (let (
        (completed-skills (get total-skills-completed profile))
        (current-level (get skill-level profile))
    )
    (if (and (>= latest-score u90) (>= completed-skills (* current-level u3)))
        (+ current-level u1)
        current-level
    ))
)

;; Administrative functions

;; Deactivate a skill
(define-public (deactivate-skill (skill-id uint))
    (let ((skill-info (unwrap! (get-skill skill-id) ERR_SKILL_NOT_FOUND)))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set skills skill-id (merge skill-info {active: false}))
        (ok true)
    )
)