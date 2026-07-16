(vl-load-com)

(defun willow-shortcut-test--defined-p (symbol)
  (if (member symbol (atoms-family 0)) T nil)
)

(defun willow-shortcut-test--write (text)
  (princ (strcat "\n" text))
)

(defun willow-shortcut-test--flag (name value)
  (willow-shortcut-test--write
    (strcat name "=" (if value "YES" "NO"))
  )
)

(defun willow-shortcut-test-run
  (/ load-result entry target dialog-id source-data temp-data replacement)
  (willow-shortcut-test--write "PHASE=START")

  (setq WILLOW_FREE_LOADED nil)
  (setq load-result
    (vl-catch-all-apply 'load (list "C:/WILLOW/WILLOW_FREE.LSP"))
  )
  (willow-shortcut-test--write
    (strcat
      "LOAD_RESULT="
      (if (vl-catch-all-error-p load-result)
        (vl-catch-all-error-message load-result)
        "OK"
      )
    )
  )
  (if (willow-shortcut-test--defined-p 'WILLICENSECHECK)
    (WILLICENSECHECK)
  )
  (willow-shortcut-test--flag
    "LICENSE_FREE"
    (and
      (boundp 'WILLICENSECC1)
      (= WILLICENSECC1 1)
      (boundp 'WILSERIALCHECK)
      (= WILSERIALCHECK "good")
    )
  )
  (willow-shortcut-test--flag
    "EDITOR_DEFINED"
    (willow-shortcut-test--defined-p 'C:WIL_SHORTCUT)
  )
  (willow-shortcut-test--flag
    "DATA_LOADED"
    (and
      (boundp 'WILLOW_SHORTCUT_ENTRIES)
      (= (length WILLOW_SHORTCUT_ENTRIES) 108)
    )
  )
  (willow-shortcut-test--flag
    "REGISTERED_COUNT"
    (and
      (boundp 'WILLOW_FREE_SHORTCUT_REGISTERED_COUNT)
      (= WILLOW_FREE_SHORTCUT_REGISTERED_COUNT 10)
    )
  )
  (willow-shortcut-test--flag
    "BNA_PROXY"
    (willow-shortcut-test--defined-p 'C:BNA)
  )

  (setq entry (willow-shortcut--find-alias "BNA"))
  (willow-shortcut-test--flag "BNA_MAPPING_FOUND" entry)
  (if entry
    (willow-shortcut--load-module (cadddr entry))
  )
  (willow-shortcut-test--flag
    "BNA_TARGET_LAZY_LOADED"
    (willow-shortcut-test--defined-p 'C:WIL_BOLT-NUT)
  )

  (setq dialog-id
    (load_dialog "C:/WILLOW/WIL_SHORTCUT_FREE.DCL")
  )
  (willow-shortcut-test--flag
    "DCL_LOAD"
    (and dialog-id (> dialog-id 0))
  )
  (if (and dialog-id (> dialog-id 0))
    (unload_dialog dialog-id)
  )

  (setq source-data "C:/WILLOW/MEMORY/WIL_SHORTCUT.DAT")
  (setq temp-data (strcat (getenv "TEMP") "\\willow-shortcut-roundtrip.dat"))
  (if (findfile temp-data)
    (vl-file-delete temp-data)
  )
  (vl-file-copy source-data temp-data)
  (setq WILLOW_SHORTCUT_DATA_PATH temp-data)
  (willow-shortcut--load-data)
  (setq entry (nth 0 WILLOW_SHORTCUT_ENTRIES))
  (setq replacement
    (list (car entry) "BNA_TEST" (caddr entry) (cadddr entry))
  )
  (setq WILLOW_SHORTCUT_ENTRIES
    (willow-shortcut--replace-at
      WILLOW_SHORTCUT_ENTRIES
      0
      replacement
    )
  )
  (willow-shortcut-test--flag
    "DATA_WRITE"
    (willow-shortcut--write-data)
  )
  (willow-shortcut--load-data)
  (willow-shortcut-test--flag
    "DATA_ROUNDTRIP"
    (willow-shortcut--find-alias "BNA_TEST")
  )
  (if (findfile temp-data)
    (vl-file-delete temp-data)
  )
  (setq WILLOW_SHORTCUT_DATA_PATH nil)
  (willow-shortcut--load-data)
  (willow-shortcut--register-all)
  (willow-shortcut-test--flag
    "ORIGINAL_DATA_RESTORED"
    (willow-shortcut--find-alias "BNA")
  )
  (willow-shortcut-test--write "PHASE=END")
  (princ)
)

(willow-shortcut-test-run)
