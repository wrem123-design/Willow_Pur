(vl-load-com)

(defun willow-free-test--defined-p (symbol)
  (if (member symbol (atoms-family 0)) T nil)
)

(defun willow-free-test-run (/ result)
  (setq result
    (vl-catch-all-apply
      'eval
      (list (list 'load "C:/WILLOW/WILLOW_FREE.LSP"))
    )
  )
  (princ
    (strcat
      "\nWILLOW_VERIFY_LOAD_RESULT="
      (if (vl-catch-all-error-p result)
        (vl-catch-all-error-message result)
        "OK"
      )
    )
  )
  (princ (strcat "\nWILLOW_VERIFY_LOADED=" (if (and (boundp 'WILLOW_FREE_LOADED) WILLOW_FREE_LOADED) "YES" "NO")))
  (if (willow-free-test--defined-p 'WILLICENSECHECK)
    (WILLICENSECHECK)
  )
  (princ
    (strcat
      "\nWILLOW_VERIFY_LICENSE="
      (if
        (and
          (boundp 'WILLICENSECC1)
          (= WILLICENSECC1 1)
          (boundp 'WILSERIALCHECK)
          (= WILSERIALCHECK "good")
        )
        "FREE"
        "FAIL"
      )
    )
  )
  (princ (strcat "\nWILLOW_VERIFY_SHORTCUT=" (if (willow-free-test--defined-p 'C:WIL_SHORTCUT) "YES" "NO")))
  (princ (strcat "\nWILLOW_VERIFY_STATUS=" (if (willow-free-test--defined-p 'C:WILLOW_FREE_STATUS) "YES" "NO")))
  (princ)
)

(willow-free-test-run)
