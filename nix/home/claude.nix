# Claude Code's user config, on home-manager's programs.claude-code.
# - Live (links into the checkout): what Claude and its user edit often, so an edit
#   applies without a switch and self-improving skills can rewrite themselves.
# - Merged into a writable settings.json at activation (mutableSettings): settings
#   changed in the UI survive; the ones declared here come back at each switch.
# - From the Nix store: third-party skills and agents, pinned from their upstream
#   repos (this flake's non-flake inputs), never vendored.
# Per-host parts (host facts in rules/, private skills, the package) belong to the
# consuming config.
{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.claude;
  live = config.lib.dotfiles.live;
  configDir = "${config.home.homeDirectory}/.claude";

  # Linked one by one: skills/ also holds account-synced skills and home-manager's
  # personal plugins, so the directory itself can't be a link.
  ownSkills = [
    "docs-writing"
    "git-operations"
    "keepalive"
    "nuke"
    "session-prune"
  ];

  upstreamSkills = {
    caveman = "${inputs.caveman}/skills/caveman";
    cavecrew = "${inputs.caveman}/skills/cavecrew";
    ultracave = "${inputs.caveman}/skills/ultracave";
    context-canary = "${inputs.julius-skills}/skills/context-canary";
    deslopify = "${inputs.julius-skills}/skills/deslopify";
    grill-me = "${inputs.julius-skills}/skills/grill-me";
    last-20-percent = "${inputs.julius-skills}/skills/last-20-percent";
    find-skills = "${inputs.vercel-skills}/skills/find-skills";
    github-actions-docs = "${inputs.xixu-skills}/skills/github-actions-docs";
    terraform-engineer = "${inputs.jeffallan-skills}/plugin/skills/terraform-engineer";
    terraform-style-guide = "${inputs.hashicorp-skills}/plugins/terraform/skills/terraform-style-guide";
  };

  # An upstream agent with lines of its frontmatter changed. Fails the build when an
  # update no longer has the old line, instead of silently dropping the change.
  cavecrewAgent =
    name: old: new:
    let
      text = builtins.readFile "${inputs.caveman}/agents/${name}.md";
    in
    assert lib.assertMsg (lib.hasInfix old text)
      "${name}: upstream no longer has ${builtins.toJSON old}";
    lib.replaceStrings [ old ] [ new ] text;
in
{
  options.dotfiles.claude.enable = lib.mkEnableOption "Claude Code with this repo's user config";

  config = lib.mkIf cfg.enable {
    programs.claude-code = {
      enable = true;
      # Pinned: home-manager's default moves to ~/.config/claude once
      # preferXdgDirectories is on and stateVersion reaches 26.11, which would leave
      # memory, sessions and the login behind in ~/.claude.
      inherit configDir;
      mutableSettings = true;

      skills = upstreamSkills;
      agents = {
        cavecrew-investigator = "${inputs.caveman}/agents/cavecrew-investigator.md";
        # Its prompt says it has no Bash, but without a tools line it gets every tool.
        cavecrew-builder =
          cavecrewAgent "cavecrew-builder" "name: cavecrew-builder\n"
            "name: cavecrew-builder\ntools: Read, Edit, Grep, Glob\n";
        # Reviews need more judgment than upstream's Haiku.
        cavecrew-reviewer = cavecrewAgent "cavecrew-reviewer" "\nmodel: haiku\n" "\nmodel: sonnet\n";
      };

      mcpServers.nixos = {
        type = "stdio";
        command = lib.getExe pkgs.mcp-nixos;
      };

      # From its checkout, so the plugin can improve itself. A new machine also needs
      # `claude plugin install pm@agentic-project-manager` once: that state isn't here.
      marketplaces.agentic-project-manager = "${config.home.homeDirectory}/dev/agentic-project-manager";

      settings = {
        cleanupPeriodDays = 365;
        # The default, pinned so a change of default doesn't move it.
        worktree.baseRef = "fresh";
        # Claude Code adds its own co-author trailer; repos that want another
        # attribution set it themselves.
        attribution = {
          pr = "";
          sessionUrl = false;
        };
        remoteControlAtStartup = false;
        autoContinueAtUsageLimit = false;
        feedbackDrafts = "off";
        crossSessionInbound = "accept";
        outputStyle = "Concise";
        permissions.defaultMode = "auto";
        # Not under `env`: that beats the shell's environment, which the cl5m and
        # cl1h aliases use to override these.
        promptCacheTtl = "1h";
        subagentPromptCacheTtl = "5m";
        enabledPlugins = {
          "pm@agentic-project-manager" = true;
          "cc-plugin-you-should-know@builtin" = true;
        };
        # Load AGENTS.md as well as CLAUDE.md.
        pluginConfigs."cc-plugin-agents-md@builtin".options.instructionFiles = "claude-md-and-agents-md";
        switchModelsOnFlag = false;
        workflowKeywordTriggerEnabled = false;
        autoCompactEnabled = false;
        idleCompaction = false;
        askUserQuestionTimeout = "never";
        dialogExpiry = "never";
        inputNeededNotifEnabled = true;
        agentPushNotifEnabled = true;
        promptSuggestionEnabled = false;
        awaySummaryEnabled = false;
        spinnerTipsEnabled = false;
        editorMode = "vim";
        timeFormat = "24-hour";
        theme = "auto";
        showTurnDuration = true;
        terminalProgressBarEnabled = true;
        fileCheckpointingEnabled = true;
        precomputeCompactionEnabled = true;
        env = {
          CLAUDE_CODE_EMIT_TOOL_USE_SUMMARIES = "1";
          ENABLE_TOOL_SEARCH = "true";
        };
        statusLine = {
          type = "command";
          command = "bash ${configDir}/statusline.sh";
          refreshInterval = 60;
        };
        hooks = {
          SessionStart = [
            {
              hooks = [
                {
                  type = "command";
                  command = "echo 'Before first reply, invoke the caveman, cavecrew skills with Skill tool; follow them for the session remainder.'";
                }
              ];
            }
            # Not on resume, where the old canary is still in context.
            {
              matcher = "startup|clear";
              hooks = [
                {
                  type = "command";
                  command = "echo 'Before first reply, invoke the context-canary skill with Skill tool; follow it for the session remainder. Exception: when a prompt asks for an exact reply (ping, keepalive), send only that, without the canary line, and do not count it as a turn.'";
                }
              ];
            }
            # A compaction usually drops the canary. The generation count shows that the
            # context was cut, where a plain restart would look like a new session.
            {
              matcher = "compact";
              hooks = [
                {
                  type = "command";
                  command = "echo 'The context was just compacted. Before the next reply, invoke the context-canary skill with Skill tool and reinstall the canary as its next generation: restart the counter at t1 and put the generation after it, as in `t1 (gen 2)`; if the summary mentions an earlier generation, use the one after it. Keep the generation on every canary line. Exception: when a prompt asks for an exact reply (ping, keepalive), send only that, without the canary line, and do not count it as a turn.'";
                }
              ];
            }
          ];
          PreToolUse = [
            {
              matcher = "Bash";
              hooks = [
                {
                  type = "command";
                  command = "${configDir}/hooks/block-variable-rm.sh";
                  timeout = 10;
                }
              ];
            }
          ];
          SessionEnd = [
            {
              hooks = [
                {
                  type = "command";
                  command = "${configDir}/hooks/nuke-session.sh";
                  timeout = 10;
                }
              ];
            }
          ];
        };
      };
    };

    home.file = {
      ".claude/CLAUDE.md".source = live "claude/CLAUDE.md";
      ".claude/statusline.sh".source = live "claude/statusline.sh";
      ".claude/keybindings.json".source = live "claude/keybindings.json";
      ".claude/hooks/block-variable-rm.sh".source = live "claude/hooks/block-variable-rm.sh";
      ".claude/hooks/nuke-session.sh".source = live "claude/hooks/nuke-session.sh";
    }
    // lib.listToAttrs (
      map (s: lib.nameValuePair ".claude/skills/${s}" { source = live "claude/skills/${s}"; }) ownSkills
    );
  };
}
