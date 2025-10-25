;; title: RightsTrading
;; version: 1.0.0
;; summary: A marketplace for buying and selling zoning permits for vertical building expansion
;; description: This contract enables property owners to trade zoning permits that allow for vertical
;; building expansion or feature additions. Permits are tokenized as NFTs and can be listed, bought, and sold.

;; traits
;;

;; token definitions
;; Define NFT for zoning permits
(define-non-fungible-token zoning-permit uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-listed (err u102))
(define-constant err-not-listed (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-not-permit-owner (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-self-transfer (err u109))

;; data vars
;;
(define-data-var permit-counter uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% fee (250 basis points)

;; data maps
;;
;; Store permit details
(define-map permits
    uint
    {
        owner: principal,
        property-id: (string-ascii 64),
        permit-type: (string-ascii 32),
        max-height-increase: uint,
        expiry-block: uint,
        issued-at: uint
    }
)

;; Store listing details for permits on sale
(define-map listings
    uint
    {
        seller: principal,
        price: uint,
        listed-at: uint
    }
)

;; Track permits owned by each address
(define-map owner-permit-count
    principal
    uint
)

;; public functions
;;

;; Issue a new zoning permit (only contract owner can issue)
(define-public (issue-permit
    (recipient principal)
    (property-id (string-ascii 64))
    (permit-type (string-ascii 32))
    (max-height-increase uint)
    (valid-for-blocks uint))
    (let
        (
            (permit-id (+ (var-get permit-counter) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (nft-get-owner? zoning-permit permit-id)) err-already-exists)

        ;; Mint the NFT
        (try! (nft-mint? zoning-permit permit-id recipient))

        ;; Store permit details
        (map-set permits permit-id {
            owner: recipient,
            property-id: property-id,
            permit-type: permit-type,
            max-height-increase: max-height-increase,
            expiry-block: (+ stacks-block-height valid-for-blocks),
            issued-at: stacks-block-height
        })

        ;; Update counter
        (var-set permit-counter permit-id)

        ;; Update owner count
        (map-set owner-permit-count recipient
            (+ (default-to u0 (map-get? owner-permit-count recipient)) u1))

        (ok permit-id)
    )
)

;; List a permit for sale
(define-public (list-permit (permit-id uint) (price uint))
    (let
        (
            (permit-owner (unwrap! (nft-get-owner? zoning-permit permit-id) err-not-found))
        )
        (asserts! (is-eq tx-sender permit-owner) err-not-permit-owner)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-none (map-get? listings permit-id)) err-already-listed)

        (map-set listings permit-id {
            seller: tx-sender,
            price: price,
            listed-at: stacks-block-height
        })

        (ok true)
    )
)

;; Update listing price
(define-public (update-listing-price (permit-id uint) (new-price uint))
    (let
        (
            (listing (unwrap! (map-get? listings permit-id) err-not-listed))
        )
        (asserts! (is-eq tx-sender (get seller listing)) err-not-permit-owner)
        (asserts! (> new-price u0) err-invalid-price)

        (map-set listings permit-id (merge listing { price: new-price }))

        (ok true)
    )
)

;; Delist a permit from sale
(define-public (delist-permit (permit-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings permit-id) err-not-listed))
        )
        (asserts! (is-eq tx-sender (get seller listing)) err-not-permit-owner)

        (map-delete listings permit-id)

        (ok true)
    )
)

;; Buy a listed permit
(define-public (buy-permit (permit-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings permit-id) err-not-listed))
            (permit (unwrap! (map-get? permits permit-id) err-not-found))
            (seller (get seller listing))
            (price (get price listing))
            (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
            (seller-proceeds (- price platform-fee))
        )
        (asserts! (not (is-eq tx-sender seller)) err-self-transfer)

        ;; Transfer payment to seller
        (try! (stx-transfer? seller-proceeds tx-sender seller))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Transfer NFT to buyer
        (try! (nft-transfer? zoning-permit permit-id seller tx-sender))

        ;; Update permit owner
        (map-set permits permit-id (merge permit { owner: tx-sender }))

        ;; Update owner counts
        (map-set owner-permit-count seller
            (- (default-to u0 (map-get? owner-permit-count seller)) u1))
        (map-set owner-permit-count tx-sender
            (+ (default-to u0 (map-get? owner-permit-count tx-sender)) u1))

        ;; Remove listing
        (map-delete listings permit-id)

        (ok true)
    )
)

;; Transfer permit to another address (not for sale)
(define-public (transfer-permit (permit-id uint) (recipient principal))
    (let
        (
            (permit (unwrap! (map-get? permits permit-id) err-not-found))
            (permit-owner (unwrap! (nft-get-owner? zoning-permit permit-id) err-not-found))
        )
        (asserts! (is-eq tx-sender permit-owner) err-not-permit-owner)
        (asserts! (not (is-eq tx-sender recipient)) err-self-transfer)

        ;; Transfer NFT
        (try! (nft-transfer? zoning-permit permit-id tx-sender recipient))

        ;; Update permit owner
        (map-set permits permit-id (merge permit { owner: recipient }))

        ;; Update owner counts
        (map-set owner-permit-count tx-sender
            (- (default-to u0 (map-get? owner-permit-count tx-sender)) u1))
        (map-set owner-permit-count recipient
            (+ (default-to u0 (map-get? owner-permit-count recipient)) u1))

        ;; Remove listing if exists
        (map-delete listings permit-id)

        (ok true)
    )
)

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-price) ;; Max 10% fee
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; read only functions
;;

;; Get permit details
(define-read-only (get-permit (permit-id uint))
    (map-get? permits permit-id)
)

;; Get listing details
(define-read-only (get-listing (permit-id uint))
    (map-get? listings permit-id)
)

;; Get permit owner
(define-read-only (get-permit-owner (permit-id uint))
    (nft-get-owner? zoning-permit permit-id)
)

;; Get total number of permits issued
(define-read-only (get-total-permits)
    (ok (var-get permit-counter))
)

;; Get number of permits owned by an address
(define-read-only (get-owner-permit-count (owner principal))
    (ok (default-to u0 (map-get? owner-permit-count owner)))
)

;; Get current platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Check if permit is expired
(define-read-only (is-permit-expired (permit-id uint))
    (match (map-get? permits permit-id)
        permit (ok (>= stacks-block-height (get expiry-block permit)))
        (err err-not-found)
    )
)

;; Check if permit is listed for sale
(define-read-only (is-listed (permit-id uint))
    (ok (is-some (map-get? listings permit-id)))
)

;; private functions
;;
