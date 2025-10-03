;; Variant of fitness contract that expects the SIP-009 trait to be provided by an external deployed contract.
;; Replace <STX_PRINCIPAL_HERE> with the deployed trait contract principal when binding post-deploy.

(use-trait no-contract nft-trait .<STX_PRINCIPAL_HERE>.nft-trait)

;; Now implement the trait's functions in this contract (signatures must match the trait)
;; ...existing fitness contract code can be reused here but must avoid defining the trait inline.

;; For brevity this variant is a skeleton to show how to reference an external trait:
(define-non-fungible-token fitness-achievement-nft uint)
(define-data-var last-nft-id uint u0)

(define-read-only (get-last-token-id)
  (ok (var-get last-nft-id)))

(define-read-only (get-token-uri (token-id uint))
  (ok none))

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? fitness-achievement-nft token-id)))

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) (err u108))
    (let ((maybe-owner (nft-get-owner? fitness-achievement-nft token-id)))
      (asserts! (is-some maybe-owner) (err u108))
      (let ((owner (unwrap! maybe-owner (err u108))))
        (asserts! (is-eq owner sender) (err u108))
        (let ((transfer-res (nft-transfer? fitness-achievement-nft token-id sender recipient)))
          (asserts! (is-ok transfer-res) (err u108))
          transfer-res)))))
