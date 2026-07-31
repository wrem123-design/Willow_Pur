;;; Willow Free - single startup entry point

(vl-load-com)

(defun willow-free--root (/ loader)
  (setq loader (findfile "WILLOW_FREE.LSP"))
  (if loader
    (vl-filename-directory loader)
    "C:\\WILLOW"
  )
)

(defun willow-free--path (relative)
  (strcat (willow-free--root) "\\" relative)
)

(defun willow-free--load (relative / path result)
  (setq WILLOW_FREE_LAST_LOAD_ERROR nil)
  (setq path (willow-free--path relative))
  (cond
    ((not (findfile path))
      (setq WILLOW_FREE_LAST_LOAD_ERROR (strcat "Missing file: " path))
      (princ (strcat "\n[Willow Free] Missing file: " path))
      nil
    )
    (T
      (setq result
        (vl-catch-all-apply
          'eval
          (list (list 'load path))
        )
      )
      (if (vl-catch-all-error-p result)
        (progn
          (setq WILLOW_FREE_LAST_LOAD_ERROR (vl-catch-all-error-message result))
          (princ
            (strcat
              "\n[Willow Free] Failed to load "
              relative
              ": "
              (vl-catch-all-error-message result)
            )
          )
          nil
        )
        T
      )
    )
  )
)

(defun willow-free--opendcl-loaded-p (/ app loaded)
  (setq loaded nil)
  (foreach app (arx)
    (if (vl-string-search "OPENDCL" (strcase app))
      (setq loaded T)
    )
  )
  loaded
)

(defun willow-free--ensure-opendcl (/ registry-key loader result major-version loader-name common-files-x86 candidate)
  (cond
    ((willow-free--opendcl-loaded-p)
      T
    )
    (T
      (setq registry-key
        (strcat
          "HKEY_LOCAL_MACHINE\\"
          (vlax-product-key)
          "\\Applications\\OpenDCL"
        )
      )
      (setq loader (vl-registry-read registry-key "Loader"))
      ;; Some OpenDCL installers do not create the demand-load registry key
      ;; until a matching AutoCAD product has been started. The installer adds
      ;; the runtime folder to AutoCAD's trusted paths, so findfile is a safe
      ;; fallback for AutoCAD 2025/2026 and later matching major versions.
      (if (not loader)
        (progn
          (setq major-version (substr (getvar "ACADVER") 1 2))
          (setq loader-name
            (strcat "OpenDCL.x64." major-version ".arx")
          )
          (setq loader (findfile loader-name))
          ;; TRUSTEDPATHS permits loading but does not make findfile search the
          ;; OpenDCL runtime folder. Resolve its standard install path directly.
          (if (not loader)
            (progn
              (setq common-files-x86 (getenv "CommonProgramFiles(x86)"))
              (if common-files-x86
                (progn
                  (setq candidate
                    (strcat common-files-x86 "\\OpenDCL\\" loader-name)
                  )
                  (if (findfile candidate)
                    (setq loader candidate)
                  )
                )
              )
            )
          )
        )
      )
      (if loader
        (progn
          (setq result (vl-catch-all-apply 'arxload (list loader)))
          (if (vl-catch-all-error-p result)
            (progn
              (princ
                (strcat
                  "\n[Willow Free] OpenDCL load failed: "
                  (vl-catch-all-error-message result)
                )
              )
              nil
            )
            T
          )
        )
        nil
      )
    )
  )
)

(defun willow-free--menu-groups (/ app result)
  (setq app (vlax-get-acad-object))
  (setq result
    (vl-catch-all-apply 'vla-get-MenuGroups (list app))
  )
  (if (vl-catch-all-error-p result) nil result)
)

(defun willow-free--menu-loaded-p (/ groups group loaded)
  (setq loaded nil)
  (setq groups (willow-free--menu-groups))
  (if groups
    (vlax-for group groups
      (if (= (strcase (vla-get-Name group)) "WILLOW")
        (setq loaded T)
      )
    )
  )
  loaded
)

(defun willow-free--ensure-menu (/ groups menu-path result)
  (setq menu-path (willow-free--path "MENU\\willow.CUIX"))
  (setq groups (willow-free--menu-groups))
  (cond
    ((not groups)
      (princ "\n[Willow Free] Menu API unavailable in this AutoCAD session.")
      nil
    )
    ((willow-free--menu-loaded-p)
      T
    )
    ((not (findfile menu-path))
      (princ (strcat "\n[Willow Free] Missing menu file: " menu-path))
      nil
    )
    (T
      (setq result
        (vl-catch-all-apply 'vla-Load (list groups menu-path))
      )
      (if (vl-catch-all-error-p result)
        (progn
          (princ
            (strcat
              "\n[Willow Free] Menu load failed: "
              (vl-catch-all-error-message result)
            )
          )
          nil
        )
        T
      )
    )
  )
)

(defun C:WILLOW_FREE_STATUS ()
  (princ "\nWillow Free: loaded")
  (princ (strcat "\nInstall path: " (willow-free--root)))
  (princ
    (strcat
      "\nOpenDCL: "
      (if (willow-free--opendcl-loaded-p) "loaded" "not loaded")
    )
  )
  (WILLICENSECHECK)
  (princ
    (strcat
      "\nLicense check: "
      (if
        (and
          (boundp 'WILLICENSECC1)
          (= WILLICENSECC1 1)
          (boundp 'WILSERIALCHECK)
          (= WILSERIALCHECK "good")
        )
        "disabled (free)"
        "error"
      )
    )
  )
  (princ)
)

(if (and (boundp 'WILLOW_FREE_LOADED) WILLOW_FREE_LOADED)
  (willow-free--load "WIL_LICENSE_FREE.LSP")
  (progn
;; Define the compatibility contract before any protected module is loaded.
(willow-free--load "WIL_LICENSE_FREE.LSP")
(setq WILLOW_FREE_OPENDCL_LOADED (willow-free--ensure-opendcl))
(if (not WILLOW_FREE_OPENDCL_LOADED)
  (princ
    "\n[Willow Free] OpenDCL was not loaded. Dialog-based legacy commands may not work."
  )
)
(willow-free--load "WIL_SHORTCUT_FREE.LSP")

;; Load only root commands needed at startup. Menu functions stay lazy-loaded.
(setq WILLOW_FREE_MODULE_RESULTS nil)
(foreach module
  '("WIL_HISTORY.VLX"
    "WIL_INSTALL.VLX"
    "WIL_LINECONFIG.VLX")
  (setq module-result (willow-free--load module))
  (setq WILLOW_FREE_MODULE_RESULTS
    (cons (cons module module-result) WILLOW_FREE_MODULE_RESULTS)
  )
)

(setq WILLOW_FREE_MODULE_RESULTS (reverse WILLOW_FREE_MODULE_RESULTS))
;; Re-apply the free contract defensively after legacy modules initialize.
(willow-free--load "WIL_LICENSE_FREE.LSP")
(setq WILLOW_FREE_LOADED T)

;; The menu may already be loaded by a previous installation.
;; Loading it here keeps first-time installs self-contained.
(willow-free--ensure-menu)

(princ "\nWillow Free startup completed.")
(princ)
  )
)
