;;; Willow Free - source replacement for the legacy shortcut editor.
;;; Keeps the original MEMORY/WIL_SHORTCUT.DAT two-line pair format.

(vl-load-com)

(defun willow-shortcut--defined-p (symbol)
  (if (member symbol (atoms-family 0)) T nil)
)

(defun willow-shortcut--root (/ loader)
  (setq loader (findfile "WIL_SHORTCUT_FREE.LSP"))
  (if loader
    (vl-filename-directory loader)
    (if (willow-shortcut--defined-p 'willow-free--root)
      (willow-free--root)
      "C:\\WILLOW"
    )
  )
)

(defun willow-shortcut--path (relative)
  (strcat (willow-shortcut--root) "\\" relative)
)

(defun willow-shortcut--data-path ()
  (if
    (and
      (boundp 'WILLOW_SHORTCUT_DATA_PATH)
      (= (type WILLOW_SHORTCUT_DATA_PATH) 'STR)
      (/= WILLOW_SHORTCUT_DATA_PATH "")
    )
    WILLOW_SHORTCUT_DATA_PATH
    (willow-shortcut--path "MEMORY\\WIL_SHORTCUT.DAT")
  )
)

(defun willow-shortcut--mapping-path ()
  (willow-shortcut--path "WIL_SHORTCUT_MODULES.DAT")
)

(defun willow-shortcut--trim (value)
  (vl-string-trim " \t\r\n" (if value value ""))
)

(defun willow-shortcut--read-pairs (path / stream first second result)
  (setq result nil)
  (if (setq stream (open path "r"))
    (progn
      (while (setq first (read-line stream))
        (setq second (read-line stream))
        (if second
          (setq result
            (cons
              (list
                (willow-shortcut--trim first)
                (willow-shortcut--trim second)
              )
              result
            )
          )
        )
      )
      (close stream)
      (reverse result)
    )
    nil
  )
)

(defun willow-shortcut--load-data
  (/ data-path mapping-path data-pairs mapping-pairs entry index command module)
  (setq data-path (willow-shortcut--data-path))
  (setq mapping-path (willow-shortcut--mapping-path))
  (setq data-pairs (willow-shortcut--read-pairs data-path))
  (setq mapping-pairs (willow-shortcut--read-pairs mapping-path))
  (cond
    ((not data-pairs)
      (princ (strcat "\n[Willow Free] Shortcut data is missing: " data-path))
      nil
    )
    ((not mapping-pairs)
      (princ (strcat "\n[Willow Free] Shortcut module map is missing: " mapping-path))
      nil
    )
    (T
      (setq WILLOW_SHORTCUT_ENTRIES nil)
      (setq index 0)
      (foreach entry data-pairs
        (setq command (strcase (cadr entry)))
        (setq module (cadr (assoc command mapping-pairs)))
        (if (not module)
          (princ
            (strcat
              "\n[Willow Free] No module mapping for shortcut command: "
              command
            )
          )
        )
        (setq WILLOW_SHORTCUT_ENTRIES
          (cons
            (list
              index
              (strcase (car entry))
              command
              (if module module "")
            )
            WILLOW_SHORTCUT_ENTRIES
          )
        )
        (setq index (1+ index))
      )
      (setq WILLOW_SHORTCUT_ENTRIES (reverse WILLOW_SHORTCUT_ENTRIES))
      (= (length WILLOW_SHORTCUT_ENTRIES) (length data-pairs))
    )
  )
)

(defun willow-shortcut--safe-load (relative / path result)
  (if (willow-shortcut--defined-p 'willow-free--load)
    (willow-free--load relative)
    (progn
      (setq path (willow-shortcut--path relative))
      (if (findfile path)
        (progn
          (setq result (vl-catch-all-apply 'load (list path)))
          (not (vl-catch-all-error-p result))
        )
        nil
      )
    )
  )
)

(defun willow-shortcut--load-module (module / upper relative)
  (setq upper (strcase module))
  (willow-shortcut--safe-load "WIL_LICENSE_FREE.LSP")
  (cond
    ((= module "")
      nil
    )
    ((= (substr upper 1 (min 5 (strlen upper))) "ROOT:")
      (setq relative (strcat (substr module 6) ".VLX"))
      (willow-shortcut--safe-load relative)
    )
    ((= (substr upper 1 (min 5 (strlen upper))) "FREE:")
      (setq relative (strcat (substr module 6) "_FREE.LSP"))
      (willow-shortcut--safe-load relative)
    )
    (T
      (setq relative (strcat "LSP\\" module ".VLX"))
      (willow-shortcut--safe-load relative)
    )
  )
  (willow-shortcut--safe-load "WIL_LICENSE_FREE.LSP")
)

(defun willow-shortcut--find-alias (alias / entry found)
  (setq found nil)
  (foreach entry WILLOW_SHORTCUT_ENTRIES
    (if (= (strcase alias) (cadr entry))
      (setq found entry)
    )
  )
  found
)

(defun willow-shortcut--dispatch-entry (entry / command module target result)
  (setq command (caddr entry))
  (setq module (cadddr entry))
  (setq target (read (strcat "C:" command)))
  (if (not (willow-shortcut--defined-p target))
    (willow-shortcut--load-module module)
  )
  (if (willow-shortcut--defined-p target)
    (progn
      (setq result (vl-catch-all-apply target nil))
      (if (vl-catch-all-error-p result)
        (princ
          (strcat
            "\n[Willow Free] "
            command
            " failed: "
            (vl-catch-all-error-message result)
          )
        )
      )
    )
    (princ
      (strcat
        "\n[Willow Free] Command was not defined after loading its module: "
        command
      )
    )
  )
  (princ)
)

(defun willow-shortcut--dispatch-alias (alias / entry)
  (if (not WILLOW_SHORTCUT_ENTRIES)
    (willow-shortcut--load-data)
  )
  (setq entry (willow-shortcut--find-alias alias))
  (if entry
    (willow-shortcut--dispatch-entry entry)
    (princ
      (strcat
        "\n[Willow Free] Alias "
        alias
        " is no longer assigned. Restart AutoCAD to release it."
      )
    )
  )
  (princ)
)

(defun willow-shortcut--register-alias (alias / function-name)
  (if (/= alias "")
    (progn
      (setq function-name (read (strcat "C:" alias)))
      (eval
        (list
          'defun
          function-name
          '()
          (list 'willow-shortcut--dispatch-alias alias)
          '(princ)
        )
      )
      T
    )
    nil
  )
)

(defun willow-shortcut--register-all (/ entry count)
  (setq count 0)
  (foreach entry WILLOW_SHORTCUT_ENTRIES
    (if (willow-shortcut--register-alias (cadr entry))
      (setq count (1+ count))
    )
  )
  (setq WILLOW_FREE_SHORTCUT_REGISTERED_COUNT count)
  count
)

(defun willow-shortcut--allowed-alias-p (alias / index code valid)
  (setq index 1)
  (setq valid T)
  (while (and valid (<= index (strlen alias)))
    (setq code (ascii (substr alias index 1)))
    (if
      (not
        (or
          (and (>= code 65) (<= code 90))
          (and (>= code 48) (<= code 57))
          (= code 45)
          (= code 95)
        )
      )
      (setq valid nil)
    )
    (setq index (1+ index))
  )
  valid
)

(defun willow-shortcut--validation-error
  (alias selected-index / entry duplicate command-conflict)
  (setq duplicate nil)
  (setq command-conflict nil)
  (foreach entry WILLOW_SHORTCUT_ENTRIES
    (if
      (and
        (/= alias "")
        (= alias (cadr entry))
        (/= selected-index (car entry))
      )
      (setq duplicate T)
    )
    (if (and (/= alias "") (= alias (caddr entry)))
      (setq command-conflict T)
    )
  )
  (cond
    ((> (strlen alias) 24)
      "Alias must be 24 characters or fewer."
    )
    ((and (/= alias "") (not (willow-shortcut--allowed-alias-p alias)))
      "Use only A-Z, 0-9, hyphen, and underscore."
    )
    (duplicate
      "That alias is already assigned."
    )
    (command-conflict
      "An alias cannot replace a Willow command name."
    )
    (T nil)
  )
)

(defun willow-shortcut--replace-at (items index value / result item current)
  (setq result nil)
  (setq current 0)
  (foreach item items
    (setq result (cons (if (= current index) value item) result))
    (setq current (1+ current))
  )
  (reverse result)
)

(defun willow-shortcut--set-status (message)
  (if (and (boundp 'WILLOW_SHORTCUT_DIALOG_ACTIVE) WILLOW_SHORTCUT_DIALOG_ACTIVE)
    (set_tile "status" message)
  )
  message
)

(defun willow-shortcut--row-label (entry / alias)
  (setq alias (cadr entry))
  (if (= alias "")
    (setq alias "(not set)")
  )
  (strcat alias "\t" (caddr entry))
)

(defun willow-shortcut--refresh-list (search / needle entry label)
  (setq WILLOW_SHORTCUT_SEARCH (if search search ""))
  (setq needle (strcase WILLOW_SHORTCUT_SEARCH))
  (setq WILLOW_SHORTCUT_FILTERED nil)
  (foreach entry WILLOW_SHORTCUT_ENTRIES
    (setq label (willow-shortcut--row-label entry))
    (if
      (or
        (= needle "")
        (vl-string-search needle (strcase label))
      )
      (setq WILLOW_SHORTCUT_FILTERED
        (cons entry WILLOW_SHORTCUT_FILTERED)
      )
    )
  )
  (setq WILLOW_SHORTCUT_FILTERED (reverse WILLOW_SHORTCUT_FILTERED))
  (start_list "items" 3)
  (foreach entry WILLOW_SHORTCUT_FILTERED
    (add_list (willow-shortcut--row-label entry))
  )
  (end_list)
  (if WILLOW_SHORTCUT_FILTERED
    (progn
      (set_tile "items" "0")
      (willow-shortcut--select 0)
    )
    (progn
      (setq WILLOW_SHORTCUT_SELECTED_INDEX nil)
      (set_tile "command" "No matching command")
      (set_tile "alias" "")
      (mode_tile "alias" 1)
      (willow-shortcut--set-status "No matching command.")
    )
  )
)

(defun willow-shortcut--select (list-index / entry)
  (setq entry (nth list-index WILLOW_SHORTCUT_FILTERED))
  (if entry
    (progn
      (setq WILLOW_SHORTCUT_SELECTED_INDEX (car entry))
      (set_tile "command" (caddr entry))
      (set_tile "alias" (cadr entry))
      (mode_tile "alias" 0)
      (willow-shortcut--set-status
        "Edit the alias, click Apply, then Save."
      )
    )
  )
)

(defun willow-shortcut--apply-current (/ alias entry error-message replacement)
  (if (not WILLOW_SHORTCUT_SELECTED_INDEX)
    (progn
      (willow-shortcut--set-status "Select a command first.")
      nil
    )
    (progn
      (setq alias (strcase (willow-shortcut--trim (get_tile "alias"))))
      (setq error-message
        (willow-shortcut--validation-error
          alias
          WILLOW_SHORTCUT_SELECTED_INDEX
        )
      )
      (if error-message
        (progn
          (willow-shortcut--set-status error-message)
          nil
        )
        (progn
          (setq entry
            (nth WILLOW_SHORTCUT_SELECTED_INDEX WILLOW_SHORTCUT_ENTRIES)
          )
          (setq replacement
            (list
              (car entry)
              alias
              (caddr entry)
              (cadddr entry)
            )
          )
          (setq WILLOW_SHORTCUT_ENTRIES
            (willow-shortcut--replace-at
              WILLOW_SHORTCUT_ENTRIES
              WILLOW_SHORTCUT_SELECTED_INDEX
              replacement
            )
          )
          (if (/= alias "")
            (willow-shortcut--register-alias alias)
          )
          (set_tile "alias" alias)
          (willow-shortcut--set-status
            "Applied in this AutoCAD session. Click Save to keep it."
          )
          T
        )
      )
    )
  )
)

(defun willow-shortcut--clear-current ()
  (set_tile "alias" "")
  (willow-shortcut--apply-current)
)

(defun willow-shortcut--write-data (/ path temp stream entry success)
  (setq path (willow-shortcut--data-path))
  (setq temp (strcat path ".tmp"))
  (if (findfile temp)
    (vl-file-delete temp)
  )
  (setq success nil)
  (if (setq stream (open temp "w"))
    (progn
      (foreach entry WILLOW_SHORTCUT_ENTRIES
        (write-line (cadr entry) stream)
        (write-line (caddr entry) stream)
      )
      (close stream)
      (if (findfile path)
        (vl-file-delete path)
      )
      (if (vl-file-rename temp path)
        (setq success T)
      )
    )
  )
  (if (not success)
    (princ (strcat "\n[Willow Free] Could not save shortcut data: " path))
  )
  success
)

(defun willow-shortcut--save-and-close ()
  (if
    (and
      (willow-shortcut--apply-current)
      (willow-shortcut--write-data)
    )
    (progn
      (willow-shortcut--register-all)
      (done_dialog 1)
    )
    (willow-shortcut--set-status "The alias data was not saved.")
  )
)

(defun willow-shortcut--reset-search ()
  (set_tile "search" "")
  (willow-shortcut--refresh-list "")
)

(defun C:WIL_SHORTCUT (/ *error* dcl-id dialog-result)
  (defun *error* (message)
    (if (and dcl-id (> dcl-id 0))
      (unload_dialog dcl-id)
    )
    (setq WILLOW_SHORTCUT_DIALOG_ACTIVE nil)
    (if
      (and
        message
        (/= message "Function cancelled")
        (/= message "quit / exit abort")
      )
      (princ (strcat "\n[Willow Free] Shortcut editor error: " message))
    )
    (princ)
  )
  (if (not (willow-shortcut--load-data))
    (princ "\n[Willow Free] Shortcut editor could not read its data.")
    (progn
      (setq dcl-id
        (load_dialog (willow-shortcut--path "WIL_SHORTCUT_FREE.DCL"))
      )
      (if (or (not dcl-id) (< dcl-id 0))
        (princ "\n[Willow Free] Shortcut editor dialog could not be loaded.")
        (progn
          (if (not (new_dialog "willow_shortcut_free" dcl-id))
            (princ "\n[Willow Free] Shortcut editor dialog could not be created.")
            (progn
              (setq WILLOW_SHORTCUT_DIALOG_ACTIVE T)
              (action_tile
                "items"
                "(willow-shortcut--select (atoi $value))"
              )
              (action_tile
                "search"
                "(willow-shortcut--refresh-list $value)"
              )
              (action_tile
                "reset_search"
                "(willow-shortcut--reset-search)"
              )
              (action_tile
                "apply"
                "(willow-shortcut--apply-current)"
              )
              (action_tile
                "clear"
                "(willow-shortcut--clear-current)"
              )
              (action_tile
                "save"
                "(willow-shortcut--save-and-close)"
              )
              (action_tile "cancel" "(done_dialog 0)")
              (set_tile "search" "")
              (willow-shortcut--refresh-list "")
              (setq dialog-result (start_dialog))
              (setq WILLOW_SHORTCUT_DIALOG_ACTIVE nil)
            )
          )
          (unload_dialog dcl-id)
        )
      )
    )
  )
  (princ)
)

(defun willow-shortcut--initialize ()
  (if (willow-shortcut--load-data)
    (progn
      (willow-shortcut--register-all)
      (setq WILLOW_FREE_SHORTCUT_LOADED T)
    )
    (setq WILLOW_FREE_SHORTCUT_LOADED nil)
  )
  WILLOW_FREE_SHORTCUT_LOADED
)

(willow-shortcut--initialize)
(princ)
