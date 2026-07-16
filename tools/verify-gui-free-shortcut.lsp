(vl-load-com)

(defun willow-gui-free-test--defined-p (symbol)
  (if (member symbol (atoms-family 0)) T nil)
)

(defun willow-gui-free-test--yesno (value)
  (if value "YES" "NO")
)

(defun willow-gui-free-test--menu-loaded-p (/ groups group found)
  (setq found nil)
  (setq groups (vla-get-MenuGroups (vlax-get-acad-object)))
  (vlax-for group groups
    (if (= (strcase (vla-get-Name group)) "WILLOW")
      (setq found T)
    )
  )
  found
)

(defun willow-gui-free-test--write-line (stream name value)
  (write-line (strcat name "=" value) stream)
)

(defun willow-gui-free-test-run
  (/ load-result dcl-id dcl-ok editor-result output output-path)
  (setq load-result
    (vl-catch-all-apply 'load (list "C:/WILLOW/WILLOW_FREE.LSP"))
  )
  (setq dcl-id
    (load_dialog "C:/WILLOW/WIL_SHORTCUT_FREE.DCL")
  )
  (setq dcl-ok (and dcl-id (> dcl-id 0)))
  (if dcl-ok
    (unload_dialog dcl-id)
  )

  (setq editor-result
    (vl-catch-all-apply 'C:WIL_SHORTCUT nil)
  )

  (setq output-path
    (strcat (getenv "TEMP") "\\willow-gui-free-shortcut.txt")
  )
  (setq output (open output-path "w"))
  (willow-gui-free-test--write-line
    output
    "GUI_LOAD"
    (if (vl-catch-all-error-p load-result)
      (vl-catch-all-error-message load-result)
      "OK"
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_FREE_LOADED"
    (willow-gui-free-test--yesno
      (and (boundp 'WILLOW_FREE_LOADED) WILLOW_FREE_LOADED)
    )
  )
  (if (willow-gui-free-test--defined-p 'WILLICENSECHECK)
    (WILLICENSECHECK)
  )
  (willow-gui-free-test--write-line
    output
    "GUI_LICENSE_FREE"
    (willow-gui-free-test--yesno
      (and
        (boundp 'WILLICENSECC1)
        (= WILLICENSECC1 1)
        (boundp 'WILSERIALCHECK)
        (= WILSERIALCHECK "good")
      )
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_MENU_LOADED"
    (willow-gui-free-test--yesno
      (willow-gui-free-test--menu-loaded-p)
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_EDITOR_DEFINED"
    (willow-gui-free-test--yesno
      (willow-gui-free-test--defined-p 'C:WIL_SHORTCUT)
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_ENTRIES_108"
    (willow-gui-free-test--yesno
      (and
        (boundp 'WILLOW_SHORTCUT_ENTRIES)
        (= (length WILLOW_SHORTCUT_ENTRIES) 108)
      )
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_ALIASES_10"
    (willow-gui-free-test--yesno
      (and
        (boundp 'WILLOW_FREE_SHORTCUT_REGISTERED_COUNT)
        (= WILLOW_FREE_SHORTCUT_REGISTERED_COUNT 10)
      )
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_BNA_PROXY"
    (willow-gui-free-test--yesno
      (willow-gui-free-test--defined-p 'C:BNA)
    )
  )
  (willow-gui-free-test--write-line
    output
    "GUI_DCL_LOAD"
    (willow-gui-free-test--yesno dcl-ok)
  )
  (willow-gui-free-test--write-line
    output
    "GUI_EDITOR_RESULT"
    (if (vl-catch-all-error-p editor-result)
      (vl-catch-all-error-message editor-result)
      "OK"
    )
  )
  (willow-gui-free-test--write-line output "GUI_COMPLETE" "YES")
  (close output)
  (princ)
)

(willow-gui-free-test-run)
