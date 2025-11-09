;; (use-trait nft-trait .nft-trait)
;; (impl-trait .nft-trait)

(define-non-fungible-token carbon-credit uint)

(define-data-var last-token-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map token-metadata uint {
    project-name: (string-ascii 50),
    location: (string-ascii 50),
    co2-amount: uint,
    verification-standard: (string-ascii 30),
    issue-date: uint,
    expiry-date: uint,
    issuer: principal,
    status: (string-ascii 20)
})

(define-map project-registry (string-ascii 50) {
    total-credits: uint,
    verified: bool,
    registry-id: (string-ascii 30)
})

(define-map user-credits principal {
    total-owned: uint,
    total-retired: uint
})

(define-map retired-credits uint {
    retired-by: principal,
    retirement-date: uint,
    retirement-reason: (string-ascii 100)
})

(define-map marketplace-listings uint {
    seller: principal,
    price: uint,
    listed-at: uint,
    active: bool
})

(define-data-var marketplace-fee uint u250)

(define-map staking-pools uint {
    token-id: uint,
    staker: principal,
    staked-at: uint,
    stake-duration: uint,
    reward-rate: uint,
    active: bool
})

(define-map token-stakes uint uint)

(define-map fractional-credits uint {
    original-token-id: uint,
    fraction-amount: uint,
    total-fractions: uint,
    created-at: uint
})

(define-map token-fractions uint {
    is-fractionalized: bool,
    total-fractions: uint,
    fractions-issued: uint
})

(define-map fraction-ownership {token-id: uint, owner: principal} uint)

(define-map lease-agreements uint {
    token-id: uint,
    lessor: principal,
    lessee: principal,
    lease-start: uint,
    lease-duration: uint,
    lease-price: uint,
    active: bool
})

(define-map token-leases uint uint)

(define-data-var next-lease-id uint u1)
(define-data-var next-stake-id uint u1)
(define-data-var base-reward-rate uint u500)

(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-TOKEN-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-RETIRED (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-INVALID-DATE (err u105))
(define-constant ERR-PROJECT-EXISTS (err u106))
(define-constant ERR-PROJECT-NOT-VERIFIED (err u107))
(define-constant ERR-NOT-LISTED (err u108))
(define-constant ERR-ALREADY-LISTED (err u109))
(define-constant ERR-INSUFFICIENT-FUNDS (err u110))
(define-constant ERR-INVALID-PRICE (err u111))
(define-constant ERR-TOKEN-STAKED (err u112))
(define-constant ERR-NOT-STAKED (err u113))
(define-constant ERR-STAKE-NOT-MATURE (err u114))
(define-constant ERR-INVALID-DURATION (err u115))
(define-constant ERR-ALREADY-FRACTIONALIZED (err u116))
(define-constant ERR-NOT-FRACTIONALIZED (err u117))
(define-constant ERR-INSUFFICIENT-FRACTIONS (err u118))
(define-constant ERR-INVALID-FRACTION-COUNT (err u119))
(define-constant ERR-TOKEN-LEASED (err u120))
(define-constant ERR-NOT-LEASED (err u121))
(define-constant ERR-LEASE-ACTIVE (err u122))
(define-constant ERR-NOT-LESSEE (err u123))

(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok none)
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? carbon-credit token-id))
)

(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id)
)

(define-read-only (get-project-info (project-name (string-ascii 50)))
    (map-get? project-registry project-name)
)

(define-read-only (get-user-credits (user principal))
    (default-to {total-owned: u0, total-retired: u0} (map-get? user-credits user))
)

(define-read-only (get-retirement-info (token-id uint))
    (map-get? retired-credits token-id)
)

(define-read-only (is-token-retired (token-id uint))
    (is-some (map-get? retired-credits token-id))
)

(define-read-only (get-marketplace-listing (token-id uint))
    (map-get? marketplace-listings token-id)
)

(define-read-only (get-marketplace-fee)
    (ok (var-get marketplace-fee))
)

(define-read-only (is-token-listed (token-id uint))
    (match (map-get? marketplace-listings token-id)
        listing (get active listing)
        false
    )
)

(define-read-only (get-staking-info (stake-id uint))
    (map-get? staking-pools stake-id)
)

(define-read-only (get-base-reward-rate)
    (ok (var-get base-reward-rate))
)

(define-read-only (is-token-staked (token-id uint))
    (is-some (map-get? token-stakes token-id))
)

(define-read-only (get-fraction-info (token-id uint))
    (map-get? token-fractions token-id)
)

(define-read-only (get-fraction-ownership (token-id uint) (owner principal))
    (default-to u0 (map-get? fraction-ownership {token-id: token-id, owner: owner}))
)

(define-read-only (is-token-fractionalized (token-id uint))
    (match (map-get? token-fractions token-id)
        fraction-info (get is-fractionalized fraction-info)
        false
    )
)

(define-read-only (get-lease-info (lease-id uint))
    (map-get? lease-agreements lease-id)
)

(define-read-only (is-token-leased (token-id uint))
    (is-some (map-get? token-leases token-id))
)

(define-read-only (get-active-lease (token-id uint))
    (match (map-get? token-leases token-id)
        lease-id (map-get? lease-agreements lease-id)
        none
    )
)

(define-read-only (calculate-rewards (stake-id uint))
    (match (map-get? staking-pools stake-id)
        stake-info
            (let
                (
                    (time-staked (- stacks-block-height (get staked-at stake-info)))
                    (token-data (unwrap! (map-get? token-metadata (get token-id stake-info)) (err u0)))
                    (co2-multiplier (get co2-amount token-data))
                    (base-reward (/ (* time-staked (get reward-rate stake-info)) u52560))
                )
                (ok (* base-reward co2-multiplier))
            )
        (err u0)
    )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
        (asserts! (is-some (nft-get-owner? carbon-credit token-id)) ERR-TOKEN-NOT-FOUND)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
        (asserts! (not (is-token-staked token-id)) ERR-TOKEN-STAKED)
        (asserts! (not (is-token-fractionalized token-id)) ERR-ALREADY-FRACTIONALIZED)
        (asserts! (not (is-token-leased token-id)) ERR-TOKEN-LEASED)
        (try! (nft-transfer? carbon-credit token-id sender recipient))
        (update-user-credits-on-transfer sender recipient)
        (ok true)
    )
)

(define-public (register-project (project-name (string-ascii 50)) (registry-id (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (is-none (map-get? project-registry project-name)) ERR-PROJECT-EXISTS)
        (map-set project-registry project-name {
            total-credits: u0,
            verified: true,
            registry-id: registry-id
        })
        (ok true)
    )
)

(define-public (mint-carbon-credit 
    (recipient principal)
    (project-name (string-ascii 50))
    (location (string-ascii 50))
    (co2-amount uint)
    (verification-standard (string-ascii 30))
    (expiry-date uint))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
            (current-stacks-block-height stacks-block-height)
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (> co2-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> expiry-date current-stacks-block-height) ERR-INVALID-DATE)
        (asserts! (is-project-verified project-name) ERR-PROJECT-NOT-VERIFIED)
        
        (try! (nft-mint? carbon-credit token-id recipient))
        
        (map-set token-metadata token-id {
            project-name: project-name,
            location: location,
            co2-amount: co2-amount,
            verification-standard: verification-standard,
            issue-date: current-stacks-block-height,
            expiry-date: expiry-date,
            issuer: tx-sender,
            status: "active"
        })
        
        (update-project-total project-name co2-amount)
        (update-user-credits recipient u1 u0)
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

(define-public (retire-credit (token-id uint) (retirement-reason (string-ascii 100)))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? carbon-credit token-id) ERR-TOKEN-NOT-FOUND))
            (token-data (unwrap! (map-get? token-metadata token-id) ERR-TOKEN-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        
        (map-set retired-credits token-id {
            retired-by: tx-sender,
            retirement-date: stacks-block-height,
            retirement-reason: retirement-reason
        })
        
        (map-set token-metadata token-id (merge token-data {status: "retired"}))
        (update-user-credits tx-sender u0 u1)
        (ok true)
    )
)

(define-public (batch-mint-credits 
    (recipients (list 10 principal))
    (project-name (string-ascii 50))
    (location (string-ascii 50))
    (co2-amounts (list 10 uint))
    (verification-standard (string-ascii 30))
    (expiry-date uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (is-eq (len recipients) (len co2-amounts)) ERR-INVALID-AMOUNT)
        (fold batch-mint-helper 
            (zip recipients co2-amounts)
            {
                project: project-name,
                location: location,
                standard: verification-standard,
                expiry: expiry-date,
                success: true
            }
        )
        (ok true)
    )
)

(define-public (update-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-public (list-carbon-credit (token-id uint) (price uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? carbon-credit token-id) ERR-TOKEN-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
        (asserts! (> price u0) ERR-INVALID-PRICE)
        
        (map-set marketplace-listings token-id {
            seller: tx-sender,
            price: price,
            listed-at: stacks-block-height,
            active: true
        })
        (ok true)
    )
)

(define-public (unlist-carbon-credit (token-id uint))
    (let
        (
            (listing (unwrap! (map-get? marketplace-listings token-id) ERR-NOT-LISTED))
        )
        (asserts! (is-eq tx-sender (get seller listing)) ERR-NOT-TOKEN-OWNER)
        (asserts! (get active listing) ERR-NOT-LISTED)
        
        (map-set marketplace-listings token-id (merge listing {active: false}))
        (ok true)
    )
)

(define-public (buy-carbon-credit (token-id uint))
    (let
        (
            (listing (unwrap! (map-get? marketplace-listings token-id) ERR-NOT-LISTED))
            (seller (get seller listing))
            (price (get price listing))
            (fee (/ (* price (var-get marketplace-fee)) u10000))
            (seller-amount (- price fee))
            (owner (var-get contract-owner))
        )
        (asserts! (get active listing) ERR-NOT-LISTED)
        (asserts! (not (is-eq tx-sender seller)) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        
        (try! (stx-transfer? seller-amount tx-sender seller))
        (try! (stx-transfer? fee tx-sender owner))
        (try! (nft-transfer? carbon-credit token-id seller tx-sender))
        
        (map-set marketplace-listings token-id (merge listing {active: false}))
        (update-user-credits-on-transfer seller tx-sender)
        (ok true)
    )
)

(define-public (update-marketplace-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT)
        (var-set marketplace-fee new-fee)
        (ok true)
    )
)

(define-private (is-project-verified (project-name (string-ascii 50)))
    (match (map-get? project-registry project-name)
        project-data (get verified project-data)
        false
    )
)

(define-private (update-project-total (project-name (string-ascii 50)) (amount uint))
    (match (map-get? project-registry project-name)
        project-data 
            (map-set project-registry project-name 
                (merge project-data {total-credits: (+ (get total-credits project-data) amount)}))
        false
    )
)

(define-private (update-user-credits (user principal) (owned-delta uint) (retired-delta uint))
    (let
        (
            (current-credits (get-user-credits user))
        )
        (map-set user-credits user {
            total-owned: (+ (get total-owned current-credits) owned-delta),
            total-retired: (+ (get total-retired current-credits) retired-delta)
        })
    )
)

(define-private (update-user-credits-on-transfer (sender principal) (recipient principal))
    (begin
        (update-user-credits sender u0 u0)
        (update-user-credits recipient u1 u0)
        true
    )
)

(define-private (batch-mint-helper 
    (recipient-amount {recipient: principal, amount: uint})
    (context {project: (string-ascii 50), location: (string-ascii 50), standard: (string-ascii 30), expiry: uint, success: bool}))
    (if (get success context)
        (match (mint-carbon-credit 
            (get recipient recipient-amount)
            (get project context)
            (get location context)
            (get amount recipient-amount)
            (get standard context)
            (get expiry context))
            success context
            error (merge context {success: false})
        )
        context
    )
)

(define-private (zip (list-a (list 10 principal)) (list-b (list 10 uint)))
    (map zip-helper list-a list-b)
)

(define-private (zip-helper (a principal) (b uint))
    {recipient: a, amount: b}
)

(define-public (stake-carbon-credit (token-id uint) (duration uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? carbon-credit token-id) ERR-TOKEN-NOT-FOUND))
            (stake-id (var-get next-stake-id))
            (reward-rate (+ (var-get base-reward-rate) (/ duration u10)))
        )
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
        (asserts! (not (is-token-staked token-id)) ERR-TOKEN-STAKED)
        (asserts! (>= duration u1440) ERR-INVALID-DURATION)
        
        (map-set staking-pools stake-id {
            token-id: token-id,
            staker: tx-sender,
            staked-at: stacks-block-height,
            stake-duration: duration,
            reward-rate: reward-rate,
            active: true
        })
        
        (map-set token-stakes token-id stake-id)
        (var-set next-stake-id (+ stake-id u1))
        (ok stake-id)
    )
)

(define-public (unstake-carbon-credit (stake-id uint))
    (let
        (
            (stake-info (unwrap! (map-get? staking-pools stake-id) ERR-NOT-STAKED))
            (token-id (get token-id stake-info))
            (staker (get staker stake-info))
            (staked-at (get staked-at stake-info))
            (duration (get stake-duration stake-info))
            (maturity-block (+ staked-at duration))
        )
        (asserts! (is-eq tx-sender staker) ERR-NOT-TOKEN-OWNER)
        (asserts! (get active stake-info) ERR-NOT-STAKED)
        (asserts! (>= stacks-block-height maturity-block) ERR-STAKE-NOT-MATURE)
        
        (map-set staking-pools stake-id (merge stake-info {active: false}))
        (map-delete token-stakes token-id)
        (ok true)
    )
)

(define-public (claim-staking-rewards (stake-id uint))
    (let
        (
            (stake-info (unwrap! (map-get? staking-pools stake-id) ERR-NOT-STAKED))
            (staker (get staker stake-info))
            (rewards (unwrap! (calculate-rewards stake-id) ERR-NOT-STAKED))
            (owner (var-get contract-owner))
        )
        (asserts! (is-eq tx-sender staker) ERR-NOT-TOKEN-OWNER)
        (asserts! (get active stake-info) ERR-NOT-STAKED)
        (asserts! (> rewards u0) ERR-INVALID-AMOUNT)
        
        (try! (stx-transfer? rewards owner tx-sender))
        (ok rewards)
    )
)

(define-public (update-base-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (<= new-rate u2000) ERR-INVALID-AMOUNT)
        (var-set base-reward-rate new-rate)
        (ok true)
    )
)

(define-public (fractionalize-carbon-credit (token-id uint) (fraction-count uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? carbon-credit token-id) ERR-TOKEN-NOT-FOUND))
            (token-data (unwrap! (map-get? token-metadata token-id) ERR-TOKEN-NOT-FOUND))
            (co2-amount (get co2-amount token-data))
        )
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
        (asserts! (not (is-token-staked token-id)) ERR-TOKEN-STAKED)
        (asserts! (not (is-token-fractionalized token-id)) ERR-ALREADY-FRACTIONALIZED)
        (asserts! (and (>= fraction-count u2) (<= fraction-count u1000)) ERR-INVALID-FRACTION-COUNT)
        (asserts! (>= co2-amount fraction-count) ERR-INVALID-AMOUNT)
        
        (map-set token-fractions token-id {
            is-fractionalized: true,
            total-fractions: fraction-count,
            fractions-issued: fraction-count
        })
        
        (map-set fraction-ownership {token-id: token-id, owner: tx-sender} fraction-count)
        (ok true)
    )
)

(define-public (transfer-fractions (token-id uint) (recipient principal) (amount uint))
    (let
        (
            (sender-balance (get-fraction-ownership token-id tx-sender))
            (recipient-balance (get-fraction-ownership token-id recipient))
        )
        (asserts! (is-token-fractionalized token-id) ERR-NOT-FRACTIONALIZED)
        (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-FRACTIONS)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        (map-set fraction-ownership {token-id: token-id, owner: tx-sender} (- sender-balance amount))
        (map-set fraction-ownership {token-id: token-id, owner: recipient} (+ recipient-balance amount))
        (ok true)
    )
)

(define-public (defragment-carbon-credit (token-id uint))
    (let
        (
            (fraction-info (unwrap! (map-get? token-fractions token-id) ERR-NOT-FRACTIONALIZED))
            (total-fractions (get total-fractions fraction-info))
            (owner-balance (get-fraction-ownership token-id tx-sender))
        )
        (asserts! (is-token-fractionalized token-id) ERR-NOT-FRACTIONALIZED)
        (asserts! (is-eq owner-balance total-fractions) ERR-INSUFFICIENT-FRACTIONS)
        
        (map-set token-fractions token-id {
            is-fractionalized: false,
            total-fractions: u0,
            fractions-issued: u0
        })
        
        (map-delete fraction-ownership {token-id: token-id, owner: tx-sender})
        (ok true)
    )
)

(define-public (lease-carbon-credit (token-id uint) (lessee principal) (duration uint) (price uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? carbon-credit token-id) ERR-TOKEN-NOT-FOUND))
            (lease-id (var-get next-lease-id))
        )
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
        (asserts! (not (is-token-staked token-id)) ERR-TOKEN-STAKED)
        (asserts! (not (is-token-fractionalized token-id)) ERR-ALREADY-FRACTIONALIZED)
        (asserts! (not (is-token-leased token-id)) ERR-TOKEN-LEASED)
        (asserts! (>= duration u144) ERR-INVALID-DURATION)
        (asserts! (> price u0) ERR-INVALID-PRICE)
        
        (try! (stx-transfer? price lessee tx-sender))
        
        (map-set lease-agreements lease-id {
            token-id: token-id,
            lessor: tx-sender,
            lessee: lessee,
            lease-start: stacks-block-height,
            lease-duration: duration,
            lease-price: price,
            active: true
        })
        
        (map-set token-leases token-id lease-id)
        (var-set next-lease-id (+ lease-id u1))
        (ok lease-id)
    )
)

(define-public (terminate-lease (lease-id uint))
    (let
        (
            (lease (unwrap! (map-get? lease-agreements lease-id) ERR-NOT-LEASED))
            (token-id (get token-id lease))
            (lessor (get lessor lease))
            (lease-start (get lease-start lease))
            (duration (get lease-duration lease))
            (end-block (+ lease-start duration))
        )
        (asserts! (is-eq tx-sender lessor) ERR-NOT-TOKEN-OWNER)
        (asserts! (get active lease) ERR-NOT-LEASED)
        (asserts! (>= stacks-block-height end-block) ERR-LEASE-ACTIVE)
        
        (map-set lease-agreements lease-id (merge lease {active: false}))
        (map-delete token-leases token-id)
        (ok true)
    )
)

(define-public (early-lease-termination (lease-id uint))
    (let
        (
            (lease (unwrap! (map-get? lease-agreements lease-id) ERR-NOT-LEASED))
            (token-id (get token-id lease))
            (lessor (get lessor lease))
            (lessee (get lessee lease))
        )
        (asserts! (or (is-eq tx-sender lessor) (is-eq tx-sender lessee)) ERR-NOT-TOKEN-OWNER)
        (asserts! (get active lease) ERR-NOT-LEASED)
        
        (map-set lease-agreements lease-id (merge lease {active: false}))
        (map-delete token-leases token-id)
        (ok true)
    )
)

(define-constant ERR-NOT-AUTHORIZED-ISSUER (err u124))

(define-map project-issuers {project-name: (string-ascii 50), issuer: principal} bool)

(define-read-only (is-authorized-issuer (project-name (string-ascii 50)) (issuer principal))
    (default-to false (map-get? project-issuers {project-name: project-name, issuer: issuer}))
)

(define-public (grant-project-issuer (project-name (string-ascii 50)) (issuer principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (map-set project-issuers {project-name: project-name, issuer: issuer} true)
        (ok true)
    )
)

(define-public (revoke-project-issuer (project-name (string-ascii 50)) (issuer principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (map-delete project-issuers {project-name: project-name, issuer: issuer})
        (ok true)
    )
)

(define-public (mint-carbon-credit-by-issuer 
    (recipient principal)
    (project-name (string-ascii 50))
    (location (string-ascii 50))
    (co2-amount uint)
    (verification-standard (string-ascii 30))
    (expiry-date uint))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
            (current-stacks-block-height stacks-block-height)
        )
        (asserts! (is-authorized-issuer project-name tx-sender) ERR-NOT-AUTHORIZED-ISSUER)
        (asserts! (> co2-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> expiry-date current-stacks-block-height) ERR-INVALID-DATE)
        (asserts! (is-project-verified project-name) ERR-PROJECT-NOT-VERIFIED)
        (try! (nft-mint? carbon-credit token-id recipient))
        (map-set token-metadata token-id {
            project-name: project-name,
            location: location,
            co2-amount: co2-amount,
            verification-standard: verification-standard,
            issue-date: current-stacks-block-height,
            expiry-date: expiry-date,
            issuer: tx-sender,
            status: "active"
        })
        (update-project-total project-name co2-amount)
        (update-user-credits recipient u1 u0)
        (var-set last-token-id token-id)
        (ok token-id)
    )
)
