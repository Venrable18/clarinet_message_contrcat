;; SIP-009 Non-Fungible Token Trait (minimal)
(define-trait nft-trait
  (
    ;; Transfer a token from sender to recipient
    (transfer (uint principal principal) (response bool uint))

    ;; Get the last minted token id
    (get-last-token-id () (response uint uint))

    ;; Get token URI metadata (optional)
    (get-token-uri (uint) (response (optional (string-utf8 256)) uint))

    ;; Get the owner of a token id
    (get-owner (uint) (response (optional principal) uint))
  )
)

