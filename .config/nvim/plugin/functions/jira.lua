-- Jira issue links, on machines that set JIRA_BASE_URL (e.g. through a private
-- home-manager layer): https://<site>/browse
local base = vim.env.JIRA_BASE_URL
if not base or base == '' then
  return
end
base = base:gsub('/+$', '')

-- :JIRA ABC-123 puts the issue's URL first in a commit or PR description
vim.api.nvim_create_user_command('JIRA', function(opts)
  vim.api.nvim_buf_set_lines(0, 1, 1, false, { '', base .. '/' .. opts.args })
  vim.api.nvim_win_set_cursor(0, { 3, 0 })
end, { nargs = 1 })

-- Expand the selection's issue keys, the first on each line: into bare URLs
-- (ju) or Markdown links (juu)
local url = vim.fn.escape(base, [[\,&~|]]) .. [[/\1]]
vim.keymap.set('x', '<leader>ju', [[:s,\(\a\+-\d\+\),]] .. url .. [[,<CR>n]])
vim.keymap.set('x', '<leader>juu', [[:s,\(\a\+-\d\+\),[\1](]] .. url .. [[),<CR>n]])
