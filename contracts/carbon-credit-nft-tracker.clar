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

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
        (asserts! (is-some (nft-get-owner? carbon-credit token-id)) ERR-TOKEN-NOT-FOUND)
        (asserts! (not (is-token-retired token-id)) ERR-ALREADY-RETIRED)
        (asserts! (not (is-token-listed token-id)) ERR-ALREADY-LISTED)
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