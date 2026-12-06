local M = {}

-- Convenience function for creating key maps (with defaults)
function M.map(mode, lhs, rhs, opts)
  local options = {
    noremap = true,
    silent = true,
  }

  if opts then
    options = vim.tbl_extend("force", options, opts)
  end

  vim.keymap.set(mode, lhs, rhs, options)
end

-- Key map callback that runs an Ex command from a plugin, or a fallback command
-- when the plugin isn't loaded (e.g. in the plugin-free core profile)
function M.cmd_or(cmd, fallback)
  local name = cmd:match('^%S+')
  return function()
    if vim.fn.exists(':' .. name) == 2 then
      vim.cmd(cmd)
    else
      vim.cmd(fallback)
    end
  end
end

return M
