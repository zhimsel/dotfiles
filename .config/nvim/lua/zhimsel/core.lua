-- Core config: options, key maps, and autocommands, with no plugins.
-- init.lua loads it first, and stops after it when NVIM_PROFILE=core (no plugins).
-- Keep it plugin-free: anything that needs a plugin belongs in that plugin's spec,
-- or falls back when the plugin is missing (see util.cmd_or).
require('zhimsel.options')
require('zhimsel.key-maps')
require('zhimsel.visual')
