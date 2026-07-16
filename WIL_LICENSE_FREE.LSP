;;; Willow Free - license compatibility layer
;;; This file intentionally performs no machine, MAC address, serial,
;;; registration, expiry, or network check.

(defun WILLICENSESERIAL ()
  "WILLOW-FREE"
)

(defun willow-free-license--refresh ()
  ;; Legacy Willow commands expect these success markers as side effects.
  ;; No machine identifier, registration file, expiry, or network is read.
  (setq WILLICENSECC1 1)
  (setq WILSERIALCHECK "good")
  (setq WILDATECHECK (fix (getvar "CDATE")))
  nil
)

(defun WILLICENSECHECK ()
  (willow-free-license--refresh)
  nil
)

(defun C:WIL_RESET ()
  (princ "\nWillow Free does not require license registration or reset.")
  (princ)
)

(setq WILLOW_FREE_LICENSE T)
(willow-free-license--refresh)

(princ "\nWillow Free license compatibility layer loaded.")
(princ)
