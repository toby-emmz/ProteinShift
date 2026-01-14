;; title: ProteinShift
;; version: 1.0.0
;; summary: Alternative protein protocol for synthetic token minting
;; description: A protocol for minting synthetic tokens tied to insect farming growth,
;;              cellular agriculture, and alternative protein market expansion.

;; traits
;;

;; token definitions
(define-fungible-token protein-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-SECTOR-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-REGISTERED (err u105))
(define-constant ERR-NOT-REGISTERED (err u106))
(define-constant ERR-GROWTH-INDEX-TOO-LOW (err u107))
(define-constant ERR-MINTING-PAUSED (err u108))

;; Sector identifiers
(define-constant SECTOR-INSECT-FARMING u1)
(define-constant SECTOR-CELLULAR-AGRICULTURE u2)
(define-constant SECTOR-PLANT-BASED u3)

;; Minting multipliers (basis points, 10000 = 1x)
(define-constant BASE-MINT-RATE u10000)
(define-constant GROWTH-BONUS-MULTIPLIER u100) ;; 1% bonus per growth index point

;; data vars
(define-data-var total-minted uint u0)
(define-data-var minting-paused bool false)
(define-data-var min-growth-index uint u10) ;; Minimum growth index required to mint

;; data maps

;; Sector growth indices (updated by oracle/admin)
(define-map sector-growth-index uint uint)

;; Producer registration and stats
(define-map registered-producers
    principal
    {
        sector: uint,
        total-contributed: uint,
        last-mint-block: uint,
        is-active: bool
    }
)

;; Sector statistics
(define-map sector-stats
    uint
    {
        total-producers: uint,
        total-tokens-minted: uint,
        current-growth-index: uint
    }
)

;; Authorization for oracle updates
(define-map authorized-oracles principal bool)

;; public functions

;; Register as a producer in a specific sector
(define-public (register-producer (sector uint))
    (let
        (
            (existing-producer (map-get? registered-producers tx-sender))
        )
        ;; Check if already registered
        (asserts! (is-none existing-producer) ERR-ALREADY-REGISTERED)
        ;; Validate sector
        (asserts! (or (is-eq sector SECTOR-INSECT-FARMING)
                      (or (is-eq sector SECTOR-CELLULAR-AGRICULTURE)
                          (is-eq sector SECTOR-PLANT-BASED)))
                  ERR-SECTOR-NOT-FOUND)

        ;; Register the producer
        (map-set registered-producers tx-sender {
            sector: sector,
            total-contributed: u0,
            last-mint-block: burn-block-height,
            is-active: true
        })

        ;; Update sector stats
        (match (map-get? sector-stats sector)
            stats (map-set sector-stats sector {
                total-producers: (+ (get total-producers stats) u1),
                total-tokens-minted: (get total-tokens-minted stats),
                current-growth-index: (get current-growth-index stats)
            })
            (map-set sector-stats sector {
                total-producers: u1,
                total-tokens-minted: u0,
                current-growth-index: u0
            })
        )

        (ok true)
    )
)

;; Mint synthetic tokens based on contribution and sector growth
(define-public (mint-tokens (amount uint))
    (let
        (
            (producer (unwrap! (map-get? registered-producers tx-sender) ERR-NOT-REGISTERED))
            (sector (get sector producer))
            (growth-index (default-to u0 (map-get? sector-growth-index sector)))
            (min-growth (var-get min-growth-index))
        )
        ;; Check minting is not paused
        (asserts! (not (var-get minting-paused)) ERR-MINTING-PAUSED)
        ;; Validate amount
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        ;; Check producer is active
        (asserts! (get is-active producer) ERR-NOT-AUTHORIZED)
        ;; Check growth index meets minimum
        (asserts! (>= growth-index min-growth) ERR-GROWTH-INDEX-TOO-LOW)

        ;; Calculate tokens to mint with growth bonus
        (let
            (
                (growth-bonus (/ (* amount growth-index GROWTH-BONUS-MULTIPLIER) BASE-MINT-RATE))
                (total-mint (+ amount growth-bonus))
            )
            ;; Mint tokens to sender
            (try! (ft-mint? protein-token total-mint tx-sender))

            ;; Update producer stats
            (map-set registered-producers tx-sender {
                sector: sector,
                total-contributed: (+ (get total-contributed producer) amount),
                last-mint-block: burn-block-height,
                is-active: true
            })

            ;; Update sector stats
            (match (map-get? sector-stats sector)
                stats (map-set sector-stats sector {
                    total-producers: (get total-producers stats),
                    total-tokens-minted: (+ (get total-tokens-minted stats) total-mint),
                    current-growth-index: growth-index
                })
                true
            )

            ;; Update total minted
            (var-set total-minted (+ (var-get total-minted) total-mint))

            (ok total-mint)
        )
    )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? protein-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Burn tokens
(define-public (burn (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-burn? protein-token amount tx-sender))
        (ok true)
    )
)

;; Admin: Update sector growth index (oracle function)
(define-public (update-growth-index (sector uint) (new-index uint))
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                      (default-to false (map-get? authorized-oracles tx-sender)))
                  ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq sector SECTOR-INSECT-FARMING)
                      (or (is-eq sector SECTOR-CELLULAR-AGRICULTURE)
                          (is-eq sector SECTOR-PLANT-BASED)))
                  ERR-SECTOR-NOT-FOUND)

        (map-set sector-growth-index sector new-index)

        ;; Update sector stats with new growth index
        (match (map-get? sector-stats sector)
            stats (map-set sector-stats sector {
                total-producers: (get total-producers stats),
                total-tokens-minted: (get total-tokens-minted stats),
                current-growth-index: new-index
            })
            true
        )

        (ok true)
    )
)

;; Admin: Add authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Admin: Remove authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-delete authorized-oracles oracle)
        (ok true)
    )
)

;; Admin: Pause/unpause minting
(define-public (set-minting-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set minting-paused paused)
        (ok true)
    )
)

;; Admin: Set minimum growth index
(define-public (set-min-growth-index (new-min uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set min-growth-index new-min)
        (ok true)
    )
)

;; Admin: Deactivate producer
(define-public (deactivate-producer (producer principal))
    (let
        (
            (producer-data (unwrap! (map-get? registered-producers producer) ERR-NOT-REGISTERED))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set registered-producers producer {
            sector: (get sector producer-data),
            total-contributed: (get total-contributed producer-data),
            last-mint-block: (get last-mint-block producer-data),
            is-active: false
        })
        (ok true)
    )
)

;; read only functions

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance protein-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply protein-token))
)

;; Get total minted
(define-read-only (get-total-minted)
    (ok (var-get total-minted))
)

;; Get producer info
(define-read-only (get-producer-info (producer principal))
    (map-get? registered-producers producer)
)

;; Get sector growth index
(define-read-only (get-sector-growth-index (sector uint))
    (default-to u0 (map-get? sector-growth-index sector))
)

;; Get sector stats
(define-read-only (get-sector-stats (sector uint))
    (map-get? sector-stats sector)
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Get minting status
(define-read-only (is-minting-paused)
    (var-get minting-paused)
)

;; Get minimum growth index
(define-read-only (get-min-growth-index)
    (var-get min-growth-index)
)

;; Calculate potential mint amount for a given contribution
(define-read-only (calculate-mint-amount (amount uint) (sector uint))
    (let
        (
            (growth-index (default-to u0 (map-get? sector-growth-index sector)))
            (growth-bonus (/ (* amount growth-index GROWTH-BONUS-MULTIPLIER) BASE-MINT-RATE))
        )
        (ok (+ amount growth-bonus))
    )
)

;; Get token name
(define-read-only (get-name)
    (ok "ProteinShift Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "PSHIFT")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get token URI
(define-read-only (get-token-uri)
    (ok (some u"https://proteinshift.io/token-metadata"))
)

;; private functions
;;
