-- ── delphinus/md-render.nvim: Markdown rendering with Mermaid & PlantUML ─────
-- Features:
--   - Inline images & diagrams via Kitty Graphics Protocol (Ghostty / Kitty / WezTerm)
--   - Mermaid diagrams rendered inline via mmdc / npx
--   - PlantUML diagrams rendered inline via configured server
--   - Tables with box-drawing borders, callouts, foldable blocks (<CR> / za)
--   - Live sync source/render split (:MdRender split)

return {
  {
    "delphinus/md-render.nvim",
    dependencies = {
      "nvim-tree/nvim-web-devicons",
    },
    ft = { "markdown" },
    cmd = { "MdRender" },
    keys = {
      { "<leader>mp", "<Plug>(md-render-preview)", desc = "Markdown: Floating preview" },
      { "<leader>ms", "<cmd>vert MdRender split<cr>", desc = "Markdown: Live vertical split preview" },
      { "<leader>mr", "<Plug>(md-render-toggle)", desc = "Markdown: Toggle render in-place" },
      { "<leader>mt", "<Plug>(md-render-preview-tab)", desc = "Markdown: Tab preview" },
      { "<leader>ma", "<Plug>(md-render-auto)", desc = "Markdown: Auto-render outside insert" },
      { "<leader>md", "<Plug>(md-render-demo)", desc = "Markdown: Syntax & Diagram demo" },
    },
    init = function()
      -- Allow full width for markdown text, tables, and diagrams (no 120-column clamp)
      vim.g.md_render_max_width = 9999
    end,
    config = function()
      -- Enable PlantUML rendering via PlantUML public server (cached locally)
      require("md-render.image").setup({
        plantuml_server = "https://www.plantuml.com/plantuml",
      })

      -- Initialize and customize highlight groups matching Thorn palette
      local function apply_markdown_theme()
        require("md-render").setup_highlights()

        -- Custom aesthetic highlights for markdown rendering
        vim.api.nvim_set_hl(0, "MdRenderH1", { fg = "#9DCEE8", bold = true, default = false }) -- Ice cyan
        vim.api.nvim_set_hl(0, "MdRenderH2", { fg = "#89B497", bold = true, default = false }) -- Teal accent
        vim.api.nvim_set_hl(0, "MdRenderH3", { fg = "#F6A97A", bold = true, default = false }) -- Warm peach
        vim.api.nvim_set_hl(0, "MdRenderH4", { fg = "#BAD560", bold = true, default = false }) -- Lime sage
        vim.api.nvim_set_hl(0, "MdRenderH5", { fg = "#82A2BE", bold = true, default = false }) -- Slate blue
        vim.api.nvim_set_hl(0, "MdRenderH6", { fg = "#A5C4BA", italic = true, default = false }) -- Muted sage

        -- Table aesthetics: subtle elegant emerald/teal border instead of dull gray
        vim.api.nvim_set_hl(0, "MdRenderTableBorder", { fg = "#568271", default = false })
        -- Inline code: bright lime text on subtle dark container
        vim.api.nvim_set_hl(0, "MdRenderInlineCode", { fg = "#BAD560", bg = "#08181c", default = false })
        -- Details collapsible block
        vim.api.nvim_set_hl(0, "MdRenderDetailsBar", { fg = "#89B497", bg = "#08181c", default = false })
        vim.api.nvim_set_hl(0, "MdRenderDetailsBg", { bg = "#08181c", default = false })
      end

      apply_markdown_theme()

      -- Re-apply highlights if colorscheme changes
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("MdRenderCustomHighlights", { clear = true }),
        callback = apply_markdown_theme,
      })

      -- ── Permanent Default Readme / Markdown Auto-Render ───────────────────────
      -- Automatically opens any markdown buffer in rendered mode by default.
      -- Also ensures that returning to a markdown file (via <C-o>, :b, :bprev, etc.)
      -- restores rendered view instead of raw markdown source.
      local function ensure_rendered(bufnr)
        if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) then
          return
        end
        -- Only process standard user buffers (ignore telescope, neo-tree, help, etc.)
        if vim.bo[bufnr].buftype ~= "" or vim.bo[bufnr].filetype ~= "markdown" then
          return
        end
        -- Don't run on the render buffer itself
        if vim.b[bufnr].md_render then
          return
        end
        -- Don't interrupt if user is currently inserting/editing
        local mode = vim.api.nvim_get_mode().mode
        if mode:match("^[iR]") then
          return
        end

        vim.schedule(function()
          if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].filetype ~= "markdown" then
            return
          end
          local cur_win = vim.api.nvim_get_current_win()
          if vim.api.nvim_win_get_buf(cur_win) ~= bufnr then
            return
          end
          local ok, preview = pcall(require, "md-render.preview")
          if not ok then
            return
          end

          if not vim.b[bufnr].md_render_auto then
            preview.auto_on()
          else
            local ok_s, state = pcall(vim.api.nvim_win_get_var, cur_win, "md_render_state")
            if not ok_s or not state or state.mode ~= "render" then
              preview.toggle()
            end
          end
        end)
      end

      -- If current buffer is already markdown when plugin initializes, render it immediately
      ensure_rendered(vim.api.nvim_get_current_buf())

      -- Apply to any markdown files opened or returned to in this or future windows
      local auto_render_group = vim.api.nvim_create_augroup("MdRenderDefaultAuto", { clear = true })
      vim.api.nvim_create_autocmd({ "FileType", "BufEnter" }, {
        group = auto_render_group,
        pattern = "*",
        callback = function(args)
          if vim.bo[args.buf].filetype == "markdown" then
            ensure_rendered(args.buf)
          end
        end,
      })

      -- ── Smart Internal Link Resolver ─────────────────────────────────────────
      -- Intercepts links clicked or opened in Markdown:
      --   - Internal project files (./file.go, database/db.go, file:///..., #L25) open directly in Neovim
      --   - Jumps to the exact line number (#L<num>, :<num>)
      --   - Only actual external web links (https://, http://, mailto:) are sent to the system browser
      local orig_ui_open = vim.g._orig_ui_open or vim.ui.open
      vim.g._orig_ui_open = orig_ui_open

      local function smart_open_link(uri, opt)
        if not uri or uri == "" then
          return orig_ui_open(uri, opt)
        end

        -- Pass pure external URLs to system browser
        if uri:match("^https?://") or uri:match("^mailto:") or uri:match("^ftp:") or uri:match("^obsidian://") then
          return orig_ui_open(uri, opt)
        end

        -- Strip file:// protocol if present
        local clean_path = uri:gsub("^file://", "")

        -- Extract line number if present (#L123, #L123-L145, or :123)
        local line_num = nil
        local line_match = clean_path:match("#L(%d+)")
        if line_match then
          line_num = tonumber(line_match)
          clean_path = clean_path:gsub("#L%d+.*$", "")
        else
          line_match = clean_path:match(":(%d+)$")
          if line_match then
            line_num = tonumber(line_match)
            clean_path = clean_path:gsub(":%d+$", "")
          end
        end

        -- Extract section anchor for markdown files (e.g. "other.md#setup")
        local section_anchor = nil
        if not line_num and clean_path:match("#") then
          clean_path, section_anchor = clean_path:match("^(.-)#(.*)$")
        end

        clean_path = vim.trim(clean_path)
        if clean_path == "" then
          return
        end

        -- Determine base directory from the source markdown file
        local cur_win = vim.api.nvim_get_current_win()
        local ok, state = pcall(vim.api.nvim_win_get_var, cur_win, "md_render_state")
        local base_dir = nil
        if ok and state and state.source_buf and vim.api.nvim_buf_is_valid(state.source_buf) then
          local src_file = vim.api.nvim_buf_get_name(state.source_buf)
          if src_file ~= "" then
            base_dir = vim.fs.dirname(src_file)
          end
        end
        if not base_dir then
          local cur_name = vim.api.nvim_buf_get_name(0):gsub("%s+%[render%]$", "")
          if cur_name ~= "" then
            base_dir = vim.fs.dirname(cur_name)
          end
        end

        -- Candidate search paths
        local candidates = {}
        if clean_path:sub(1, 1) == "/" then
          table.insert(candidates, clean_path)
        else
          if base_dir and base_dir ~= "" then
            table.insert(candidates, vim.fs.normalize(base_dir .. "/" .. clean_path))
          end
          table.insert(candidates, vim.fs.normalize(vim.fn.getcwd() .. "/" .. clean_path))
        end

        -- Check existence on disk
        local resolved_file = nil
        for _, candidate in ipairs(candidates) do
          if vim.uv.fs_stat(candidate) or vim.fn.filereadable(candidate) == 1 or vim.fn.isdirectory(candidate) == 1 then
            resolved_file = candidate
            break
          end
        end

        -- Try appending common extensions (.md, .go, .ts, .tsx, .js, .jsx, .json, .lua)
        if not resolved_file then
          for _, ext in ipairs({ ".md", ".go", ".ts", ".tsx", ".js", ".jsx", ".json", ".lua" }) do
            for _, candidate in ipairs(candidates) do
              local with_ext = candidate .. ext
              if vim.uv.fs_stat(with_ext) or vim.fn.filereadable(with_ext) == 1 then
                resolved_file = with_ext
                break
              end
            end
            if resolved_file then
              break
            end
          end
        end

        -- Fallback: if it has a file extension or path slash, treat as an internal project file
        if not resolved_file then
          if clean_path:match("%.%w+$") or clean_path:match("/") or clean_path:sub(1, 2) == "./" then
            resolved_file = candidates[1] or clean_path
          end
        end

        if resolved_file then
          -- Restore normal window options before navigating away from md-render
          if ok and state and state.source_wo then
            for k, v in pairs(state.source_wo) do
              pcall(vim.api.nvim_set_option_value, k, v, { win = cur_win })
            end
            pcall(vim.api.nvim_win_del_var, cur_win, "md_render_state")
          end

          -- Open inside Neovim
          local escaped = vim.fn.fnameescape(resolved_file)
          local edit_ok, err = pcall(vim.cmd.edit, escaped)
          if not edit_ok then
            vim.notify("Failed to open file: " .. tostring(err), vim.log.levels.ERROR)
            return
          end

          -- Jump to line or heading anchor
          if line_num and line_num > 0 then
            local total = vim.api.nvim_buf_line_count(0)
            pcall(vim.api.nvim_win_set_cursor, 0, { math.min(line_num, total), 0 })
            vim.cmd("normal! zz")
          elseif section_anchor and section_anchor ~= "" then
            local query = vim.pesc(section_anchor:gsub("%-", " "))
            if vim.fn.search("^#+%s+.*" .. query, "W") == 0 then
              vim.fn.search(query, "W")
            end
            vim.cmd("normal! zz")
          end

          vim.notify("Opened in Neovim: " .. vim.fn.fnamemodify(resolved_file, ":~:."), vim.log.levels.INFO)
          return true
        end

        return orig_ui_open(uri, opt)
      end

      -- Override vim.ui.open globally so click handlers and gx route internal files to Neovim
      vim.ui.open = smart_open_link

      -- Window styling and keymaps for md-render views
      vim.api.nvim_create_autocmd("FileType", {
        group = auto_render_group,
        pattern = "md-render",
        callback = function(args)
          vim.wo.wrap = true
          vim.wo.breakindent = true
          vim.wo.linebreak = true
          -- Map FloatBorder in render window to our styled table border
          vim.wo.winhighlight = "FloatBorder:MdRenderTableBorder"

          -- Map <CR> and gx on render buffers to open internal links or toggle folds
          local buf = args.buf
          local function open_link_under_cursor()
            local cursor = vim.api.nvim_win_get_cursor(0)
            local line = cursor[1] - 1
            local col = cursor[2]
            local extmarks = vim.api.nvim_buf_get_extmarks(buf, -1, { line, 0 }, { line + 1, 0 }, { details = true })
            for _, mark in ipairs(extmarks) do
              local _, _, start_col, details = unpack(mark)
              local end_col = details.end_col or (start_col + 1)
              if col >= start_col and col < end_col and details.url then
                smart_open_link(details.url)
                return true
              end
            end
            return false
          end

          vim.keymap.set("n", "<CR>", function()
            if open_link_under_cursor() then
              return
            end
            -- Fallback: toggle block/callout fold under cursor
            pcall(vim.cmd, "normal! za")
          end, { buffer = buf, silent = true, desc = "Open link in Neovim or toggle fold" })

          vim.keymap.set("n", "gx", function()
            if not open_link_under_cursor() then
              vim.cmd("normal! gx")
            end
          end, { buffer = buf, silent = true, desc = "Open link in Neovim" })
        end,
      })

      -- Label which-key group
      local ok, wk = pcall(require, "which-key")
      if ok then
        wk.add({
          { "<leader>m", group = "markdown" },
        })
      end
    end,
  },
}
