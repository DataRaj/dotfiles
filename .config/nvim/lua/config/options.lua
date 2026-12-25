-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- ── Treesitter parser priority fix ─────────────────────────────────────────
-- nvim-treesitter (main branch) installs compiled parsers into stdpath("data")/site/parser.
-- Prepending stdpath("data")/site ensures updated parsers win over any bundled
-- runtime parsers (and avoids loading stale parsers from the old lazy/nvim-treesitter/parser dir).
local ts_site_path = vim.fn.stdpath("data") .. "/site"
if vim.fn.isdirectory(ts_site_path) == 1 then
  vim.opt.rtp:prepend(ts_site_path)
end

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.autoread = true

-- ── Typing-latency fixes ────────────────────────────────────────────────────
-- Lower CursorHold / CursorHoldI interval (default 4000ms → 250ms).
-- Drives faster gitsigns column updates and diagnostic float pop-ups without
-- triggering the heavy BufWritePre chain.
vim.opt.updatetime = 250
-- Shorter leader timeout so <leader>X sequences resolve quickly.
vim.opt.timeoutlen = 300
-- No swap-file I/O during editing (periodic fsync is a hidden stall source).
vim.opt.swapfile = false

-- Use 4 spaces for indentation
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true

vim.opt.statuscolumn = "%=%{&nu?(&rnu&&v:relnum?v:relnum:v:lnum):''} %s"

-- ── Line Wrapping & Soft Folding (Replaces horizontal scroll) ──────────────
-- Visual soft-wrapping so long lines never scroll off-screen horizontally
vim.opt.wrap = true
-- Keep wrapped lines aligned to their block indentation
vim.opt.breakindent = true
-- Indent wrapped continuation lines cleanly with a 2-space offset and place showbreak at start
vim.opt.breakindentopt = "shift:2,min:40,sbr"
-- Break only on word boundaries (spaces/punctuation) rather than mid-word
vim.opt.linebreak = true
-- Clean, subtle wrap indicator at the start of continuation lines
vim.opt.showbreak = "↳ "
-- Smooth cursor movement across lines
vim.opt.whichwrap:append("<,>,[,],h,l")

-- Limit which fenced-code-block languages Treesitter parses inline in .md
-- files. Without this every fence triggers a separate grammar injection
-- (bash, sql, yaml, ... everything), which is the primary driver of the
-- ~75ms FileType cost on first markdown open.
vim.g.markdown_fenced_languages = { "go", "python", "typescript", "bash", "lua", "json", "yaml" }
