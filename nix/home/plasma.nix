# KDE Plasma 6, declared with plasma-manager: shortcuts, window placement, input,
# power, look. Settings not declared here stay as Plasma or the user left them
# (plasma-manager's overrideConfig is off: on, it deletes KDE's config files on every
# activation). Changes apply at the next login, not live.
{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.plasma;
  kwin-rectangle = pkgs.callPackage ../pkgs/kwin-rectangle.nix { };

  # A scratch file in nvim, for text to paste elsewhere (Meta+V).
  vim-anywhere = pkgs.writeShellScriptBin "vim-anywhere" ''
    exec nvim "/tmp/vim-anywhere_$(date -Iseconds).txt"
  '';

  # Keys pressed through ydotool (Linux input event codes).
  ctrl = 29;
  t = 20;
  w = 17;
  press =
    codes:
    "ydotool key ${lib.concatMapStringsSep " " (c: "${toString c}:1") codes} ${
      lib.concatMapStringsSep " " (c: "${toString c}:0") (lib.reverseList codes)
    }";
in
{
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

  options.dotfiles.plasma = {
    enable = lib.mkEnableOption "the KDE Plasma desktop settings";
    terminal = lib.mkOption {
      type = lib.types.str;
      default = "konsole";
      description = "Command that opens a terminal (Meta+Shift+T; Dolphin's Open Terminal Here).";
    };
    terminalRun = lib.mkOption {
      type = lib.types.str;
      default = "konsole -e";
      example = "ghostty -e";
      description = "Prefix that opens a terminal running a command (tmux on Meta+T, vim-anywhere on Meta+V).";
    };
    gestures.enable = lib.mkEnableOption ''
      three-finger touchpad swipes up/down for new/close browser tab, through fusuma and ydotool.
      Needs the system's ydotool daemon (NixOS `programs.ydotool`) and membership in
      the `input` and `ydotool` groups'';
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      kwin-rectangle
      vim-anywhere
      pkgs.kdePackages.dynamic-workspaces
      pkgs.nerd-fonts.roboto-mono
    ];
    fonts.fontconfig.enable = true;

    programs.plasma = {
      enable = true;

      workspace.lookAndFeel = "org.kde.breezedark.desktop";
      fonts.fixedWidth = {
        family = "RobotoMono Nerd Font Mono";
        pointSize = 12;
      };

      input.keyboard = {
        layouts = [ { layout = "us"; } ];
        options = [ "caps:escape_shifted_compose" ];
        repeatDelay = 200;
        repeatRate = 25;
      };

      # Window menu and app menu left; minimize and close right, no maximize
      # (Meta+F maximizes). Open to change in the visual overhaul.
      kwin.titlebarButtons = {
        left = [
          "more-window-actions"
          "application-menu"
        ];
        right = [
          "minimize"
          "close"
        ];
      };

      kwin.nightLight = {
        enable = true;
        # No `mode`: unset is Plasma's own day/night schedule, which plasma-manager's
        # list of modes lacks.
        temperature = {
          day = 5800;
          night = 5000;
        };
      };

      kscreenlocker = {
        autoLock = true;
        timeout = 10;
        lockOnResume = true;
        # The password is asked for as soon as the screen locks.
        passwordRequiredDelay = 0;
      };

      session = {
        general.askForConfirmationOnLogout = true;
        sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";
      };

      powerdevil = {
        AC = {
          dimDisplay.idleTimeout = 300;
          turnOffDisplay.idleTimeout = 900;
          autoSuspend = {
            action = "sleep";
            idleTimeout = 14400;
          };
          whenSleepingEnter = "standbyThenHibernate";
          whenLaptopLidClosed = "sleep";
          inhibitLidActionWhenExternalMonitorConnected = true;
          powerButtonAction = "showLogoutScreen";
        };
        battery = {
          dimDisplay.idleTimeout = 300;
          turnOffDisplay.idleTimeout = 600;
          autoSuspend = {
            action = "sleep";
            idleTimeout = 900;
          };
          whenSleepingEnter = "standbyThenHibernate";
          whenLaptopLidClosed = "sleep";
          inhibitLidActionWhenExternalMonitorConnected = true;
          powerButtonAction = "showLogoutScreen";
        };
        lowBattery = {
          dimDisplay.idleTimeout = 120;
          turnOffDisplay.idleTimeout = 240;
          autoSuspend = {
            action = "sleep";
            idleTimeout = 300;
          };
          whenSleepingEnter = "standbyThenHibernate";
          whenLaptopLidClosed = "hibernate";
          powerButtonAction = "showLogoutScreen";
        };
      };

      panels = [
        {
          location = "top";
          height = 32;
          floating = false;
          widgets = [
            "org.kde.plasma.kickoff"
            "org.kde.plasma.pager"
            {
              iconTasks.launchers = [
                "applications:org.kde.dolphin.desktop"
                "applications:firefox.desktop"
                "applications:todoist.desktop"
                "applications:md.obsidian.Obsidian.desktop"
                "applications:spotify.desktop"
              ];
            }
            "org.kde.plasma.panelspacer"
            {
              systemMonitor = {
                title = "System";
                displayStyle = "org.kde.ksysguard.linechart";
                sensors = [
                  {
                    name = "cpu/all/usage";
                    color = "61,174,233";
                    label = "CPU";
                  }
                  {
                    name = "memory/physical/usedPercent";
                    color = "246,116,0";
                    label = "Memory";
                  }
                ];
                textOnlySensors = [ "cpu/all/averageTemperature" ];
              };
            }
            {
              systemTray.items = {
                shown = [
                  "org.kde.plasma.networkmanagement"
                  "org.kde.plasma.battery"
                  "org.kde.plasma.brightness"
                ];
                hidden = [
                  "org.kde.plasma.clipboard"
                  "Insync"
                  "1Password_status_icon_1"
                ];
              };
            }
            {
              digitalClock = {
                date.format = "isoDate";
                time.format = "24h";
                timeZone.alwaysShow = true;
              };
            }
          ];
        }
      ];

      # Keyboard-first window management. Unlisted shortcuts keep KDE's defaults;
      # `[ ]` unbinds one (defaults that would collide with these, or unused).
      shortcuts = {
        kwin = {
          # Placement (kwin-rectangle): thirds on Q/W/E, halves on A/S/D (S centered),
          # two-thirds on Z/X/C; six columns with Ctrl for the ultrawide.
          "Rectangle: Third: (1) First" = "Meta+Q";
          "Rectangle: Third: (2) Second" = "Meta+W";
          "Rectangle: Third: (3) Third" = "Meta+E";
          "Rectangle: Half: (2) Left" = "Meta+A";
          "Rectangle: Half: (1) Center (Vertical)" = "Meta+S";
          "Rectangle: Half: (2) Right" = "Meta+D";
          "Rectangle: Two Thirds: (1) Left" = "Meta+Z";
          "Rectangle: Two Thirds: (2) Center" = "Meta+X";
          "Rectangle: Two Thirds: (3) Right" = "Meta+C";
          "Rectangle: Maximize" = "Meta+F";
          "Rectangle: Column Sixth: (1)" = "Meta+Ctrl+Q";
          "Rectangle: Column Sixth: (2)" = "Meta+Ctrl+W";
          "Rectangle: Column Sixth: (3)" = "Meta+Ctrl+E";
          "Rectangle: Column Sixth: (4)" = "Meta+Ctrl+A";
          "Rectangle: Column Sixth: (5)" = "Meta+Ctrl+S";
          "Rectangle: Column Sixth: (6)" = "Meta+Ctrl+D";

          # Focus, vim-style.
          "Switch Window Left" = "Meta+H";
          "Switch Window Down" = "Meta+J";
          "Switch Window Up" = "Meta+K";
          "Switch Window Right" = "Meta+L";

          # Desktops (created and removed by dynamic-workspaces); the mouse's thumb
          # gestures send Meta+Shift+A/D (logiops, in the host config).
          "Switch to Desktop 1" = "Meta+1";
          "Switch to Desktop 2" = "Meta+2";
          "Switch to Desktop 3" = "Meta+3";
          "Switch to Desktop 4" = "Meta+4";
          "Switch to Desktop 5" = "Meta+5";
          "Switch One Desktop to the Left" = "Meta+Shift+A";
          "Switch One Desktop to the Right" = "Meta+Shift+D";
          "Window One Desktop to the Left" = "Meta+Shift+Q";
          "Window One Desktop to the Right" = "Meta+Shift+E";
          "Switch One Desktop Up" = [ ];
          "Switch One Desktop Down" = [ ];
          "Window One Desktop Up" = [ ];
          "Window One Desktop Down" = [ ];

          "Window to Next Screen" = "Meta+R";
          "Window to Previous Screen" = [ ];
          "Window Close" = "Alt+W";
          "Window Minimize" = "Meta+`";
          "Overview" = "Meta+Shift+W";
          "Show Desktop" = "Meta+Shift+S";

          # Freed for the bindings above, or unused.
          "Expose" = [ ];
          "ExposeAll" = [ ];
          "ExposeClass" = [ ];
          "Grid View" = [ ];
          "Edit Tiles" = [ ];
          "Kill Window" = [ ];
          "Activate Window Demanding Attention" = [ ];
          # Its Meta+` is Window Minimize here.
          "Walk Through Windows of Current Application" = "Alt+`";
          "Walk Through Windows of Current Application (Reverse)" = "Alt+~";
          "Window Quick Tile Left" = [ ];
          "Window Quick Tile Right" = [ ];
          "Window Quick Tile Top" = [ ];
          "Window Quick Tile Bottom" = [ ];
          "Window Maximize" = [ ];
          "Window Operations Menu" = [ ];
          "Walk Through Windows Alternative" = [ ];
          "Walk Through Windows Alternative (Reverse)" = [ ];
          "MoveMouseToCenter" = [ ];
          "MoveMouseToFocus" = [ ];
          "Suspend Compositing" = [ ];
          "view_actual_size" = [ ];
        };
        ksmserver = {
          "Lock Session" = [
            "Screensaver"
            "Ctrl+Alt+L"
          ];
          # Alt+F4 used to log out without asking (randir's desktop decisions: "Alt+F4 → Log Out Without Confirmation").
          "Log Out" = [ ];
          "Log Out Without Confirmation" = [ ];
        };
        # Meta+Ctrl+Alt+Z: the ZSA keyboard's mute key.
        kmix.mic_mute = [
          "Microphone Mute"
          "Meta+Volume Mute"
          "Meta+Ctrl+Alt+Z"
        ];
        "KDE Keyboard Layout Switcher" = {
          "Switch to Next Keyboard Layout" = [ ];
          "Switch to Last-Used Keyboard Layout" = [ ];
        };
        # Its Meta+B opens Firefox here; the keyboard's own Battery key stays.
        org_kde_powerdevil = {
          powerProfile = "Battery";
          # Meta+Ctrl+Alt+K/L: the ZSA keyboard's power keys.
          Sleep = [
            "Sleep"
            "Meta+Ctrl+Alt+K"
          ];
          "Turn Off Screen" = "Meta+Ctrl+Alt+L";
        };
        "org.kde.plasma-systemmonitor.desktop"._launch = "Ctrl+Esc";
        # Meta+1–5 switch desktops (6–9 kept free for them), Meta+Q and Meta+A place windows, Meta+Shift+A
        # switches desktops; activities and the panel/dashboard toggles go unused.
        plasmashell =
          lib.genAttrs (map (n: "activate task manager entry ${toString n}") (lib.range 1 10)) (_: [ ])
          // {
            "manage activities" = [ ];
            "next activity" = [ ];
            "previous activity" = [ ];
            "cycle-panels" = [ ];
            "show dashboard" = [ ];
            # Meta+V, its default, is for vim-anywhere.
            "show-on-mouse-pos" = "Ctrl+Alt+V";
          };
        "org.kde.spectacle.desktop" = {
          _launch = "Print";
          RecordRegion = "Meta+Shift+R";
          # Its default Meta+Shift+S is Show Desktop here.
          RectangularRegionScreenShot = "Meta+Shift+Print";
        };
        "org.kde.dolphin.desktop"._launch = "Meta+G";
        "firefox.desktop" = {
          new-window = "Meta+B";
          new-private-window = "Meta+Shift+B";
        };
        "org.kde.plasma.emojier.desktop"._launch = [
          "Meta+."
          "Meta+Alt+Space"
        ];
      };

      # tmux on Meta+T, a plain shell on Meta+Shift+T, as on the old randir.
      hotkeys.commands = {
        terminal = {
          name = "Terminal";
          key = "Meta+Shift+T";
          command = cfg.terminal;
        };
        terminal-tmux = {
          name = "Terminal (tmux)";
          key = "Meta+T";
          command = "${cfg.terminalRun} tmux -u";
        };
        vim-anywhere = {
          name = "vim-anywhere";
          key = "Meta+V";
          command = "${cfg.terminalRun} ${lib.getExe vim-anywhere}";
        };
      };

      # Dolphin's global view (GlobalViewProps above).
      dataFile."dolphin/view_properties/global/.directory".Dolphin = {
        ViewMode = 1; # details
        HiddenFilesShown = true;
        SortRole = "modificationtime";
        SortOrder = 1; # descending
        SortFoldersFirst = true;
      };

      configFile = {
        kwinrc = {
          Plugins = {
            kwin-rectangleEnabled = true;
            dynamic_workspacesEnabled = true;
            desktopchangeosdEnabled = false;
          };
          # Screen edges and corners do nothing; placement is by keyboard.
          ElectricBorders = lib.genAttrs [
            "Top"
            "TopRight"
            "Right"
            "BottomRight"
            "Bottom"
            "BottomLeft"
            "Left"
            "TopLeft"
          ] (_: "None");
          # Overview's own corner (top left by default); 9 is none.
          Effect-overview.BorderActivate = 9;
          Windows.Placement = "Smart";
          TabBox.LayoutName = "thumbnail_grid";
          TabBoxAlternative.LayoutName = "thumbnail_grid";
          Script-kwin-rectangle = {
            InnerPadding = 0;
            OuterPadding = 0;
          };
        };
        # Animations at double speed.
        kdeglobals = {
          KDE.AnimationDurationFactor = 0.5;
          # Alt+Del trashes too, in every KDE app.
          Shortcuts.MoveToTrash = "Del; Alt+Del";
          General = {
            BrowserApplication = "firefox.desktop";
            TerminalApplication = cfg.terminal;
          };
          "KFileDialog Settings" = {
            "View Style" = "Detail";
            "Show hidden files" = true;
            "Sort by" = "Date";
          };
        };
        # 24-hour time (Plasma exports these to the session at login).
        plasma-localerc.Formats = {
          LANG = "en_US.UTF-8";
          LC_TIME = "C";
        };
        baloofilerc."Basic Settings"."Indexing-Enabled" = false;
        krunnerrc = {
          # Docked at the top, reopening on the last search, with history.
          General = {
            FreeFloating = false;
            RetainPriorSearch = true;
            HistoryEnabled = true;
          };
          Plugins = {
            baloosearchEnabled = false;
            webshortcutsEnabled = false;
            krunner_appstreamEnabled = false;
            CharacterRunnerEnabled = false;
            DictionaryEnabled = false;
            "Kill RunnerEnabled" = false;
            browsertabsEnabled = false;
            desktopsessionsEnabled = false;
            katesessionsEnabled = false;
            locationsEnabled = false;
            "org.kde.activitiesEnabled" = false;
            "org.kde.windowedwidgetsEnabled" = false;
            recentdocumentsEnabled = false;
          };
        };
        dolphinrc = {
          General = {
            # One view for every folder: details, hidden files shown, newest first.
            GlobalViewProps = true;
            AutoExpandFolders = true;
            ConfirmClosingMultipleTabs = false;
            EditableUrl = true;
            RememberOpenedTabs = false;
            ShowCopyMoveMenu = true;
            ShowFullPath = true;
            ShowFullPathInTitlebar = true;
          };
          MainWindow.MenuBar = "Disabled";
          # The embedded terminal (F4).
          "Desktop Entry".DefaultProfile = "zsh.profile";
        };
        # Right-click menu entries; delete and run-script confirmations stay at
        # KDE's defaults.
        kservicemenurc.Show = {
          compressfileitemaction = true;
          extractfileitemaction = true;
          forgetfileitemaction = true;
          installFont = true;
          kactivitymanagerd_fileitem_linking_plugin = false;
          openTerminalHere = true;
          plasmavaultfileitemaction = false;
          runInKonsole = false;
          setAsWallpaper = true;
          sharefileitemaction = true;
          tagsfileitemaction = false;
        };
        klipperrc.General = {
          MaxClipItems = 1000;
          SaveImages = true;
        };
      };
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications =
        lib.genAttrs [ "text/html" "x-scheme-handler/http" "x-scheme-handler/https" ] (_: "firefox.desktop")
        // lib.genAttrs [ "image/png" "image/jpeg" "image/gif" "image/webp" "image/svg+xml" ] (
          _: "org.kde.gwenview.desktop"
        )
        // {
          "application/pdf" = "org.kde.okular.desktop";
          "application/x-bittorrent" = "deluge.desktop";
          "x-scheme-handler/magnet" = "deluge.desktop";
          # Claude Code writes this entry itself (`claude --handle-uri`), but the
          # association lives in mimeapps.list, which home-manager owns.
          "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
          # Todoist registers this handler itself at runtime; undeclared, that
          # edit to mimeapps.list makes the next switch refuse to clobber it.
          "x-scheme-handler/com.todoist" = "todoist.desktop";
        };
    };

    # New and close browser tab by three-finger swipe up/down (Plasma 6.8 can't map
    # gestures to keys).
    services.fusuma = lib.mkIf cfg.gestures.enable {
      enable = true;
      # Left/right are gone: KWin 6.8 hardcodes them (3 and 4 fingers) to switch desktops.
      settings.swipe."3" = {
        up.command = press [
          ctrl
          t
        ];
        down.command = press [
          ctrl
          w
        ];
      };
      # Replaces home-manager's default list, which fusuma needs for `uname`.
      extraPackages = [
        pkgs.ydotool
        pkgs.coreutils
      ];
    };
    systemd.user.services.fusuma = lib.mkIf cfg.gestures.enable {
      Service.Environment = [ "YDOTOOL_SOCKET=/run/ydotoold/socket" ];
    };
  };
}
