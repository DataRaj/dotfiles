-- ── no-go.nvim: JetBrains GoLand style error & import folding ────────
-- Collapses verbose multi-line Go error handling blocks (e.g. `if err != nil { return nil, err }`)
-- and optional import blocks into a single-line virtual representation via Treesitter + conceal_lines.
--
-- Completely lazy:
--   - Only loads on `ft = "go"`
--   - Registered commands and keymaps are lazy/buffer-local

return {
  {
    "TheNoeTrevino/no-go.nvim",
    ft = "go",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    cmd = {
      "NoGoToggle",
      "NoGoEnable",
      "NoGoDisable",
      "NoGoToggleBuffer",
      "NoGoRefresh",
    },
    keys = {
      {
        "<leader>cge",
        function()
          require("no-go").toggle()
        end,
        ft = "go",
        desc = "Toggle Go Error Folding (no-go global)",
      },
      {
        "<leader>cgE",
        function()
          require("no-go").toggle_buffer()
        end,
        ft = "go",
        desc = "Toggle Go Error Folding (no-go buffer)",
      },
    },
    opts = {
      enabled = true,
      identifiers = { "err", "error" },
      virtual_text = {
        prefix = ": ",
        content_separator = " ",
        return_character = "󱞿 ",
        suffix = "",
      },
      fold_imports = false,
      reveal_on_cursor = true,
    },
    config = function(_, opts)
      -- Optional Treesitter highlight priority adjustment recommended by no-go
      if vim.highlight and vim.highlight.priorities then
        vim.highlight.priorities.semantic_tokens = 95
        vim.highlight.priorities.treesitter = 100
      end

      -- ── Permanent robustness patch ───────────────────────────────────────
      -- Upstream no-go hardcodes `(block (statement_list ...))`, which only
      -- exists in some tree-sitter-go grammar revisions, and it re-parses +
      -- re-notifies on EVERY cursor move (→ the toast pile-up).
      -- Fix: try both grammar shapes, cache the result, notify at most once.
      local fold = require("no-go.fold")
      local function build(body)
        return string.format(
          [[
(
  (if_statement
    condition: (binary_expression
      left: (identifier) @err_identifier)
    consequence: (block
      %s) @collapse_block) @if_statement
)]],
          body
        )
      end
      local candidates = {
        -- newer grammar: block > statement_list > return_statement
        build("(statement_list (return_statement (expression_list (identifier) @return_identifier)?))"),
        -- older grammar: block > return_statement
        build("(return_statement (expression_list (identifier) @return_identifier)?)"),
      }
      local cached, failed
      fold.get_error_query = function()
        if cached then
          return cached
        end
        if failed then
          return nil
        end
        for _, q in ipairs(candidates) do
          local ok, parsed = pcall(vim.treesitter.query.parse, "go", q)
          if ok then
            cached = parsed
            return cached
          end
        end
        failed = true
        vim.notify_once(
          "no-go.nvim: Go parser missing/incompatible. Run :TSInstall go (disabling no-go this session)",
          vim.log.levels.WARN
        )
        pcall(function()
          require("no-go").disable()
        end)
        return nil
      end
      local import_cached
      local orig_import = fold.get_import_query
      fold.get_import_query = function()
        if import_cached == nil then
          import_cached = orig_import() or false
        end
        return import_cached or nil
      end

      -- User commands for convenient manual invocation
      vim.api.nvim_create_user_command("NoGoToggle", function()
        require("no-go").toggle()
      end, { desc = "Toggle no-go folding globally" })

      vim.api.nvim_create_user_command("NoGoEnable", function()
        require("no-go").enable()
      end, { desc = "Enable no-go folding globally" })

      vim.api.nvim_create_user_command("NoGoDisable", function()
        require("no-go").disable()
      end, { desc = "Disable no-go folding globally" })

      vim.api.nvim_create_user_command("NoGoToggleBuffer", function()
        require("no-go").toggle_buffer()
      end, { desc = "Toggle no-go folding for current buffer" })

      vim.api.nvim_create_user_command("NoGoRefresh", function()
        require("no-go").refresh()
      end, { desc = "Refresh no-go folding for current buffer" })

      require("no-go").setup(opts)
    end,
  },
}
