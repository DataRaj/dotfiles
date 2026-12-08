-- ── 3rd/image.nvim: Inline image & PNG lookup support ───────────────────────
-- Features:
--   - Standalone PNG / image viewing inside Neovim buffers
--   - Inline image & link previews in Markdown buffers
--   - Auto-detects terminal graphics backend:
--       • "sixel" for Foot
--       • "kitty" for Kitty & Ghostty
--   - Zero extra compilation overhead: uses `processor = "magick_cli"`
--     with system ImageMagick directly (avoids luarocks.nvim & C-compiler).
--   - Ultra-low memory footprint: strictly lazy-loaded on Markdown files or
--     when opening image file patterns (*.png, *.jpg, etc.).

local function detect_backend()
  -- If running inside tmux, check outer client terminal name
  if vim.env.TMUX then
    local handle = io.popen("tmux list-clients -F '#{client_termname}' 2>/dev/null")
    if handle then
      local client_term = handle:read("*a") or ""
      handle:close()
      client_term = vim.trim(client_term):lower()
      if client_term:find("kitty") or client_term:find("ghostty") then
        return "kitty"
      elseif client_term:find("foot") or client_term:find("sixel") then
        return "sixel"
      end
    end
  end

  -- Direct terminal checks (outside tmux)
  local term = (vim.env.TERM or ""):lower()
  local term_prog = (vim.env.TERM_PROGRAM or ""):lower()

  if term:find("kitty") or term_prog:find("kitty") or term_prog:find("ghostty") or vim.env.KITTY_PID then
    return "kitty"
  end

  if term:find("foot") or term:find("sixel") then
    return "sixel"
  end

  -- Default to sixel since the primary terminal is Foot
  return "sixel"
end

return {
  {
    "3rd/image.nvim",
    -- Disabled: snacks.nvim (image = true) + md-render.nvim already handle
    -- standalone images and markdown diagrams without overlapping autocmds.
    enabled = false,
    build = false, -- Avoid compiling luarocks / hererocks
    -- Low memory footprint: ONLY load when opening an image or markdown document
    ft = { "markdown", "vimwiki" },
    event = {
      "BufReadPre *.png,*.jpg,*.jpeg,*.gif,*.webp,*.avif",
    },
    cmd = { "Image" },
    opts = function()
      local backend = detect_backend()
      local is_sixel = backend == "sixel"

      return {
        backend = backend,
        processor = "magick_cli", -- Uses system ImageMagick binary; no luarocks C-compilation
        integrations = {
          markdown = {
            enabled = true,
            clear_in_insert_mode = false,
            download_remote_images = true,
            -- In Sixel (Foot), cursor-based popup prevents scroll stutter and keeps memory low
            only_render_image_at_cursor = is_sixel,
            only_render_image_at_cursor_mode = "popup",
            filetypes = { "markdown", "vimwiki" },
          },
          neorg = {
            enabled = false,
          },
          typst = {
            enabled = false,
          },
          html = {
            enabled = false,
          },
          css = {
            enabled = false,
          },
        },
        max_width = 100,
        max_height = 20,
        max_width_window_percentage = math.huge,
        max_height_window_percentage = 50,
        window_overlap_clear_enabled = true,
        window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
        editor_only_render_when_focused = false,
        tmux_show_only_in_active_window = true,
        hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },
      }
    end,
  },
}
