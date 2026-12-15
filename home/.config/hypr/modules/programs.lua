-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │                                                                          │
-- │   P R O G R A M S                                                        │
-- │   default applications · consumed by other modules                       │
-- │                                                                          │
-- │   renovatio                                      │
-- │                                                                          │
-- ╰──────────────────────────────────────────────────────────────────────────╯

-- Single place declaring which program does what. To use it:
--     local apps = require("modules.programs")

return {
    terminal     = "kitty",
    file_manager = "nautilus --new-window",

    -- The system default browser.
    browser         = [[gtk-launch "$(xdg-settings get default-web-browser)"]],
    browser_private = [[b="$(xdg-settings get default-web-browser)"; case "$b" in *zen*) zen-browser --private-window ;; *firefox*) firefox --private-window ;; *librewolf*) librewolf --private-window ;; *floorp*) floorp --private-window ;; *brave*) brave --incognito ;; *chrome*) google-chrome-stable --incognito ;; *chromium*) chromium --incognito ;; *) gtk-launch "$b" --private-window ;; esac]],
}
