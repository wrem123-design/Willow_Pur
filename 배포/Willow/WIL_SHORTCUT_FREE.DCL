willow_shortcut_free : dialog {
  label = "Willow Free - Command Aliases";
  initial_focus = "items";

  : row {
    : edit_box {
      key = "search";
      label = "Search";
      edit_width = 28;
    }
    : button {
      key = "reset_search";
      label = "Show all";
      fixed_width = true;
    }
  }

  : list_box {
    key = "items";
    width = 68;
    height = 20;
    tabs = "18";
    multiple_select = false;
  }

  : boxed_column {
    label = "Selected command";
    : text {
      key = "command";
      width = 66;
    }
    : edit_box {
      key = "alias";
      label = "Alias";
      edit_width = 24;
      edit_limit = 24;
    }
  }

  : text {
    key = "status";
    width = 68;
  }

  : row {
    : button {
      key = "apply";
      label = "Apply";
      fixed_width = true;
    }
    : button {
      key = "clear";
      label = "Clear alias";
      fixed_width = true;
    }
    : spacer { width = 1; }
    : button {
      key = "save";
      label = "Save";
      is_default = true;
      fixed_width = true;
    }
    : button {
      key = "cancel";
      label = "Cancel";
      is_cancel = true;
      fixed_width = true;
    }
  }
}
