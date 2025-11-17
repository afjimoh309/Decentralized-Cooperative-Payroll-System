(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_EMPLOYEE_NOT_FOUND (err u101))
(define-constant ERR_EMPLOYEE_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_PAYROLL_NOT_DUE (err u104))
(define-constant ERR_INVALID_AMOUNT (err u105))
(define-constant ERR_PAYROLL_ALREADY_PROCESSED (err u106))

(define-data-var payroll-cycle uint u144)
(define-data-var last-payroll-block uint u0)
(define-data-var total-employees uint u0)

(define-constant ERR_INSUFFICIENT_BONUS_BALANCE (err u107))
(define-constant ERR_INVALID_BONUS_AMOUNT (err u108))
(define-constant BONUS_REDEMPTION_RATE u10)

(define-constant ERR_PROPOSAL_NOT_FOUND (err u115))
(define-constant ERR_VOTING_CLOSED (err u116))
(define-constant ERR_ALREADY_VOTED (err u117))
(define-constant VOTING_PERIOD u1008)
(define-constant TENURE_MULTIPLIER u100)

(define-constant ERR_STREAMING_NOT_ENABLED (err u118))
(define-constant ERR_NO_STREAMED_BALANCE (err u119))
(define-constant ERR_STREAM_ALREADY_ENABLED (err u120))

(define-data-var proposal-nonce uint u0)

(define-data-var total-bonus-pool uint u0)

(define-constant ERR_RESERVE_INSUFFICIENT (err u109))
(define-constant ERR_EMERGENCY_NOT_TRIGGERED (err u110))
(define-constant ERR_WITHDRAWAL_TOO_SOON (err u111))
(define-constant ERR_WITHDRAWAL_LIMIT_EXCEEDED (err u112))
(define-constant EMERGENCY_THRESHOLD_MONTHS u3)
(define-constant EMERGENCY_WITHDRAWAL_DELAY u144)
(define-constant MAX_EMERGENCY_WITHDRAWAL_PERCENT u25)

(define-constant MIN_LOCK_BLOCKS u144)
(define-constant MAX_LOCK_BLOCKS u4320)
(define-constant LOCK_REWARD_PCT u5)

(define-constant ERR_LOCK_EXISTS (err u113))
(define-constant ERR_NO_ACTIVE_LOCK (err u114))

(define-data-var emergency-fund-balance uint u0)
(define-data-var last-emergency-withdrawal uint u0)
(define-data-var emergency-mode-activated bool false)

(define-map employees
    { employee: principal }
    {
        salary: uint,
        position: (string-ascii 50),
        active: bool,
        last-paid-block: uint,
        total-earned: uint
    }
)

(define-map payroll-history
    { block-height: uint, employee: principal }
    {
        amount: uint,
        timestamp: uint
    }
)

(define-fungible-token cooperative-token)

(define-public (initialize-payroll (cycle uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set payroll-cycle cycle)
        (var-set last-payroll-block stacks-block-height)
        (ok true)
    )
)

(define-public (add-employee (employee principal) (salary uint) (position (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> salary u0) ERR_INVALID_AMOUNT)
        (asserts! (is-none (map-get? employees { employee: employee })) ERR_EMPLOYEE_EXISTS)
        (map-set employees
            { employee: employee }
            {
                salary: salary,
                position: position,
                active: true,
                last-paid-block: stacks-block-height,
                total-earned: u0
            }
        )
        (var-set total-employees (+ (var-get total-employees) u1))
        (ok true)
    )
)

(define-public (update-employee-salary (employee principal) (new-salary uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-salary u0) ERR_INVALID_AMOUNT)
        (match (map-get? employees { employee: employee })
            employee-data
            (begin
                (map-set employees
                    { employee: employee }
                    (merge employee-data { salary: new-salary })
                )
                (ok true)
            )
            ERR_EMPLOYEE_NOT_FOUND
        )
    )
)

(define-public (deactivate-employee (employee principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (match (map-get? employees { employee: employee })
            employee-data
            (begin
                (map-set employees
                    { employee: employee }
                    (merge employee-data { active: false })
                )
                (var-set total-employees (- (var-get total-employees) u1))
                (ok true)
            )
            ERR_EMPLOYEE_NOT_FOUND
        )
    )
)

(define-public (fund-payroll (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (ft-mint? cooperative-token amount CONTRACT_OWNER)
    )
)

(define-public (process-payroll (employee principal))
    (begin
        (asserts! (is-payroll-due) ERR_PAYROLL_NOT_DUE)
        (match (map-get? employees { employee: employee })
            employee-data
            (begin
                (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
                (asserts! (< (get last-paid-block employee-data) (- stacks-block-height (var-get payroll-cycle))) ERR_PAYROLL_ALREADY_PROCESSED)
                (let ((salary (get salary employee-data)))
                    (try! (ft-transfer? cooperative-token salary CONTRACT_OWNER employee))
                    (map-set employees
                        { employee: employee }
                        (merge employee-data {
                            last-paid-block: stacks-block-height,
                            total-earned: (+ (get total-earned employee-data) salary)
                        })
                    )
                    (map-set payroll-history
                        { block-height: stacks-block-height, employee: employee }
                        {
                            amount: salary,
                            timestamp: stacks-block-height
                        }
                    )
                    (ok salary)
                )
            )
            ERR_EMPLOYEE_NOT_FOUND
        )
    )
)

(define-public (batch-process-payroll (employees-list (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-payroll-due) ERR_PAYROLL_NOT_DUE)
        (var-set last-payroll-block stacks-block-height)
        (ok (map process-single-payroll employees-list))
    )
)

(define-private (process-single-payroll (employee principal))
    (match (map-get? employees { employee: employee })
        employee-data
        (if (and (get active employee-data) 
                 (< (get last-paid-block employee-data) (- stacks-block-height (var-get payroll-cycle))))
            (let ((salary (get salary employee-data)))
                (match (ft-transfer? cooperative-token salary CONTRACT_OWNER employee)
                    success
                    (begin
                        (map-set employees
                            { employee: employee }
                            (merge employee-data {
                                last-paid-block: stacks-block-height,
                                total-earned: (+ (get total-earned employee-data) salary)
                            })
                        )
                        (map-set payroll-history
                            { block-height: stacks-block-height, employee: employee }
                            {
                                amount: salary,
                                timestamp: stacks-block-height
                            }
                        )
                        salary
                    )
                    error u0
                )
            )
            u0
        )
        u0
    )
)

(define-public (claim-salary)
    (match (map-get? employees { employee: tx-sender })
        employee-data
        (begin
            (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
            (asserts! (>= (- stacks-block-height (get last-paid-block employee-data)) (var-get payroll-cycle)) ERR_PAYROLL_NOT_DUE)
            (let ((salary (get salary employee-data)))
                (try! (ft-transfer? cooperative-token salary CONTRACT_OWNER tx-sender))
                (map-set employees
                    { employee: tx-sender }
                    (merge employee-data {
                        last-paid-block: stacks-block-height,
                        total-earned: (+ (get total-earned employee-data) salary)
                    })
                )
                (map-set payroll-history
                    { block-height: stacks-block-height, employee: tx-sender }
                    {
                        amount: salary,
                        timestamp: stacks-block-height
                    }
                )
                (ok salary)
            )
        )
        ERR_EMPLOYEE_NOT_FOUND
    )
)

(define-read-only (get-employee-info (employee principal))
    (map-get? employees { employee: employee })
)

(define-read-only (get-payroll-history (payment-block uint) (employee principal))
    (map-get? payroll-history { block-height: payment-block, employee: employee })
)

(define-read-only (get-contract-balance)
    (ft-get-balance cooperative-token CONTRACT_OWNER)
)

(define-read-only (get-employee-balance (employee principal))
    (ft-get-balance cooperative-token employee)
)

(define-read-only (is-payroll-due)
    (>= (- stacks-block-height (var-get last-payroll-block)) (var-get payroll-cycle))
)

(define-read-only (get-payroll-cycle)
    (var-get payroll-cycle)
)

(define-read-only (get-total-employees)
    (var-get total-employees)
)

(define-read-only (get-last-payroll-block)
    (var-get last-payroll-block)
)

(define-read-only (blocks-until-next-payroll)
    (let ((blocks-since-last (- stacks-block-height (var-get last-payroll-block))))
        (if (>= blocks-since-last (var-get payroll-cycle))
            u0
            (- (var-get payroll-cycle) blocks-since-last)
        )
    )
)


(define-map employee-bonus
    { employee: principal }
    {
        bonus-points: uint,
        total-bonus-earned: uint,
        achievements: (list 10 (string-ascii 30))
    }
)

(define-public (award-bonus (employee principal) (points uint) (achievement (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> points u0) ERR_INVALID_BONUS_AMOUNT)
        (asserts! (is-some (map-get? employees { employee: employee })) ERR_EMPLOYEE_NOT_FOUND)
        (let ((current-bonus (default-to { bonus-points: u0, total-bonus-earned: u0, achievements: (list) } 
                                         (map-get? employee-bonus { employee: employee }))))
            (map-set employee-bonus
                { employee: employee }
                {
                    bonus-points: (+ (get bonus-points current-bonus) points),
                    total-bonus-earned: (get total-bonus-earned current-bonus),
                    achievements: (unwrap-panic (as-max-len? (append (get achievements current-bonus) achievement) u10))
                }
            )
            (var-set total-bonus-pool (+ (var-get total-bonus-pool) points))
            (ok points)
        )
    )
)

(define-public (redeem-bonus (points uint))
    (begin
        (asserts! (> points u0) ERR_INVALID_BONUS_AMOUNT)
        (asserts! (is-some (map-get? employees { employee: tx-sender })) ERR_EMPLOYEE_NOT_FOUND)
        (let ((current-bonus (default-to { bonus-points: u0, total-bonus-earned: u0, achievements: (list) } 
                                         (map-get? employee-bonus { employee: tx-sender }))))
            (asserts! (>= (get bonus-points current-bonus) points) ERR_INSUFFICIENT_BONUS_BALANCE)
            (let ((token-amount (/ points BONUS_REDEMPTION_RATE)))
                (try! (ft-transfer? cooperative-token token-amount CONTRACT_OWNER tx-sender))
                (map-set employee-bonus
                    { employee: tx-sender }
                    {
                        bonus-points: (- (get bonus-points current-bonus) points),
                        total-bonus-earned: (+ (get total-bonus-earned current-bonus) token-amount),
                        achievements: (get achievements current-bonus)
                    }
                )
                (ok token-amount)
            )
        )
    )
)

(define-read-only (get-bonus-info (employee principal))
    (map-get? employee-bonus { employee: employee })
)

(define-read-only (get-total-bonus-pool)
    (var-get total-bonus-pool)
)

(define-read-only (calculate-bonus-redemption (points uint))
    (/ points BONUS_REDEMPTION_RATE)
)



(define-public (deposit-emergency-fund (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (ft-transfer? cooperative-token amount tx-sender (as-contract tx-sender)))
        (var-set emergency-fund-balance (+ (var-get emergency-fund-balance) amount))
        (ok amount)
    )
)

(define-public (emergency-withdrawal (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (var-get emergency-mode-activated) ERR_EMERGENCY_NOT_TRIGGERED)
        (asserts! (>= (- stacks-block-height (var-get last-emergency-withdrawal)) EMERGENCY_WITHDRAWAL_DELAY) ERR_WITHDRAWAL_TOO_SOON)
        (let ((max-withdrawal (/ (* (var-get emergency-fund-balance) MAX_EMERGENCY_WITHDRAWAL_PERCENT) u100)))
            (asserts! (<= amount max-withdrawal) ERR_WITHDRAWAL_LIMIT_EXCEEDED)
            (asserts! (>= (var-get emergency-fund-balance) amount) ERR_RESERVE_INSUFFICIENT)
            (try! (as-contract (ft-transfer? cooperative-token amount tx-sender CONTRACT_OWNER)))
            (var-set emergency-fund-balance (- (var-get emergency-fund-balance) amount))
            (var-set last-emergency-withdrawal stacks-block-height)
            (ok amount)
        )
    )
)

(define-public (check-emergency-status)
    (let ((current-balance (ft-get-balance cooperative-token CONTRACT_OWNER))
          (monthly-payroll (calculate-monthly-payroll))
          (required-threshold (* monthly-payroll EMERGENCY_THRESHOLD_MONTHS)))
        (if (< current-balance required-threshold)
            (begin
                (var-set emergency-mode-activated true)
                (ok true)
            )
            (begin
                (var-set emergency-mode-activated false)
                (ok false)
            )
        )
    )
)

(define-private (calculate-monthly-payroll)
    (let ((cycle-blocks (var-get payroll-cycle))
          (blocks-per-month u4320))
        (/ (* (estimate-total-salaries) blocks-per-month) cycle-blocks)
    )
)

(define-private (estimate-total-salaries)
    (* (var-get total-employees) u1000)
)

(define-read-only (get-emergency-fund-balance)
    (var-get emergency-fund-balance)
)

(define-read-only (is-emergency-active)
    (var-get emergency-mode-activated)
)

(define-read-only (get-emergency-threshold)
    (* (calculate-monthly-payroll) EMERGENCY_THRESHOLD_MONTHS)
)

(define-read-only (blocks-until-next-emergency-withdrawal)
    (let ((blocks-since (- stacks-block-height (var-get last-emergency-withdrawal))))
        (if (>= blocks-since EMERGENCY_WITHDRAWAL_DELAY)
            u0
            (- EMERGENCY_WITHDRAWAL_DELAY blocks-since)
        )
    )
)


(define-map token-locks
    { employee: principal }
    {
        amount: uint,
        unlock-block: uint,
        claimed: bool
    }
)

(define-public (stake-tokens (amount uint) (lock-period uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= lock-period MIN_LOCK_BLOCKS) ERR_INVALID_AMOUNT)
        (asserts! (<= lock-period MAX_LOCK_BLOCKS) ERR_INVALID_AMOUNT)
        (asserts! (is-none (map-get? token-locks { employee: tx-sender })) ERR_LOCK_EXISTS)
        (try! (ft-transfer? cooperative-token amount tx-sender (as-contract tx-sender)))
        (map-set token-locks
            { employee: tx-sender }
            {
                amount: amount,
                unlock-block: (+ stacks-block-height lock-period),
                claimed: false
            }
        )
        (ok amount)
    )
)

(define-public (withdraw-stake)
    (match (map-get? token-locks { employee: tx-sender })
        lock
        (begin
            (asserts! (not (get claimed lock)) ERR_NO_ACTIVE_LOCK)
            (asserts! (>= stacks-block-height (get unlock-block lock)) ERR_WITHDRAWAL_TOO_SOON)
            (let ((principal-amount (get amount lock))
                  (reward (/ (* (get amount lock) LOCK_REWARD_PCT) u100))
                  (total-payout (+ (get amount lock) (/ (* (get amount lock) LOCK_REWARD_PCT) u100))))
                (try! (as-contract (ft-transfer? cooperative-token total-payout tx-sender tx-sender)))
                (map-set token-locks
                    { employee: tx-sender }
                    (merge lock { claimed: true })
                )
                (ok total-payout)
            )
        )
        ERR_NO_ACTIVE_LOCK
    )
)

(define-read-only (get-lock-info (employee principal))
    (map-get? token-locks { employee: employee })
)

(define-read-only (calculate-stake-reward (amount uint))
    (/ (* amount LOCK_REWARD_PCT) u100)
)

(define-read-only (blocks-until-unlock (employee principal))
    (match (map-get? token-locks { employee: employee })
        lock
        (if (>= stacks-block-height (get unlock-block lock))
            u0
            (- (get unlock-block lock) stacks-block-height)
        )
        u0
    )
)

(define-map governance-proposals
    { proposal-id: uint }
    {
        proposer: principal,
        description: (string-ascii 100),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool
    }
)

(define-map voter-records
    { proposal-id: uint, voter: principal }
    { vote-weight: uint, vote-for: bool }
)

(define-public (create-proposal (description (string-ascii 100)))
    (let ((proposal-id (var-get proposal-nonce)))
        (asserts! (is-some (map-get? employees { employee: tx-sender })) ERR_EMPLOYEE_NOT_FOUND)
        (map-set governance-proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                description: description,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height VOTING_PERIOD),
                votes-for: u0,
                votes-against: u0,
                executed: false
            }
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (match (map-get? governance-proposals { proposal-id: proposal-id })
        proposal
        (match (map-get? employees { employee: tx-sender })
            employee-data
            (begin
                (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
                (asserts! (<= stacks-block-height (get end-block proposal)) ERR_VOTING_CLOSED)
                (asserts! (is-none (map-get? voter-records { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
                (let ((vote-weight (calculate-vote-weight tx-sender)))
                    (map-set voter-records
                        { proposal-id: proposal-id, voter: tx-sender }
                        { vote-weight: vote-weight, vote-for: vote-for }
                    )
                    (map-set governance-proposals
                        { proposal-id: proposal-id }
                        (merge proposal
                            (if vote-for
                                { votes-for: (+ (get votes-for proposal) vote-weight),
                                  votes-against: (get votes-against proposal) }
                                { votes-for: (get votes-for proposal),
                                  votes-against: (+ (get votes-against proposal) vote-weight) }
                            )
                        )
                    )
                    (ok vote-weight)
                )
            )
            ERR_EMPLOYEE_NOT_FOUND
        )
        ERR_PROPOSAL_NOT_FOUND
    )
)

(define-private (calculate-vote-weight (employee principal))
    (match (map-get? employees { employee: employee })
        employee-data
        (let ((tenure-blocks (- stacks-block-height (get last-paid-block employee-data)))
              (salary-weight (get salary employee-data)))
            (+ salary-weight (/ (* tenure-blocks TENURE_MULTIPLIER) u1000))
        )
        u0
    )
)

(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? governance-proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote-record (proposal-id uint) (voter principal))
    (map-get? voter-records { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-my-voting-power)
    (calculate-vote-weight tx-sender)
)


(define-map salary-streams
    { employee: principal }
    {
        enabled: bool,
        stream-rate-per-block: uint,
        last-withdraw-block: uint,
        total-streamed: uint
    }
)

(define-public (enable-streaming)
    (match (map-get? employees { employee: tx-sender })
        employee-data
        (begin
            (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
            (asserts! (is-none (map-get? salary-streams { employee: tx-sender })) ERR_STREAM_ALREADY_ENABLED)
            (let ((salary (get salary employee-data))
                  (cycle (var-get payroll-cycle)))
                (map-set salary-streams
                    { employee: tx-sender }
                    {
                        enabled: true,
                        stream-rate-per-block: (/ salary cycle),
                        last-withdraw-block: stacks-block-height,
                        total-streamed: u0
                    }
                )
                (ok true)
            )
        )
        ERR_EMPLOYEE_NOT_FOUND
    )
)

(define-public (withdraw-streamed)
    (match (map-get? salary-streams { employee: tx-sender })
        stream
        (begin
            (asserts! (get enabled stream) ERR_STREAMING_NOT_ENABLED)
            (let ((streamed-amount (get-streamed-balance tx-sender)))
                (asserts! (> streamed-amount u0) ERR_NO_STREAMED_BALANCE)
                (try! (ft-transfer? cooperative-token streamed-amount CONTRACT_OWNER tx-sender))
                (map-set salary-streams
                    { employee: tx-sender }
                    {
                        enabled: (get enabled stream),
                        stream-rate-per-block: (get stream-rate-per-block stream),
                        last-withdraw-block: stacks-block-height,
                        total-streamed: (+ (get total-streamed stream) streamed-amount)
                    }
                )
                (ok streamed-amount)
            )
        )
        ERR_STREAMING_NOT_ENABLED
    )
)

(define-read-only (get-streamed-balance (employee principal))
    (match (map-get? salary-streams { employee: employee })
        stream
        (if (get enabled stream)
            (let ((blocks-elapsed (- stacks-block-height (get last-withdraw-block stream)))
                  (rate (get stream-rate-per-block stream)))
                (* blocks-elapsed rate)
            )
            u0
        )
        u0
    )
)

(define-read-only (get-stream-info (employee principal))
    (map-get? salary-streams { employee: employee })
)