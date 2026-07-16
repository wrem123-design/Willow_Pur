(vl-load-com)

(defun willow-module-test-run (/ files file path result loaded failed)
  (load "C:/WILLOW/WIL_LICENSE_FREE.LSP")
  (setq files (vl-directory-files "C:/WILLOW/LSP" "*.VLX" 1))
  (setq loaded 0)
  (setq failed 0)
  (foreach file files
    (setq path (strcat "C:/WILLOW/LSP/" file))
    (setq result
      (vl-catch-all-apply
        'eval
        (list (list 'load path))
      )
    )
    (if (vl-catch-all-error-p result)
      (progn
        (setq failed (1+ failed))
        (princ
          (strcat
            "\nWILLOW_MODULE_FAIL="
            file
            "|"
            (vl-catch-all-error-message result)
          )
        )
      )
      (setq loaded (1+ loaded))
    )
  )
  (princ (strcat "\nWILLOW_MODULE_TOTAL=" (itoa (length files))))
  (princ (strcat "\nWILLOW_MODULE_LOADED=" (itoa loaded)))
  (princ (strcat "\nWILLOW_MODULE_FAILED=" (itoa failed)))
  (WILLICENSECHECK)
  (princ
    (strcat
      "\nWILLOW_MODULE_LICENSE="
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
  (princ)
)

(willow-module-test-run)
