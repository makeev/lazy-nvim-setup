return {
  {
    "projekt0n/github-nvim-theme",
    opts = {
      options = {
        compile_path = vim.fn.stdpath("cache") .. "/github-theme",
        compile_file_suffix = "_compiled",
        hide_end_of_buffer = true,
        hide_nc_statusline = true,
        transparent = false,
        terminal_colors = true,
        dim_inactive = false,
        module_default = true,
        styles = {
          comments = "italic",
          functions = "NONE",
          keywords = "bold",
          variables = "NONE",
        },
      },
    },
    config = function(_, opts)
      require("github-theme").setup(opts)

      local function set_theme_based_on_system()
        -- Определение системной темы (тот же код что выше)
        local function get_system_appearance()
          if vim.fn.has("mac") == 1 then
            local handle = io.popen("defaults read -g AppleInterfaceStyle 2>/dev/null")
            if handle then
              local result = handle:read("*a")
              handle:close()
              return result:match("Dark") and "dark" or "light"
            end
          end

          if vim.fn.executable("gsettings") == 1 then
            local handle = io.popen("gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null")
            if handle then
              local result = handle:read("*a")
              handle:close()
              return result:lower():match("dark") and "dark" or "light"
            end
          end

          local hour = tonumber(os.date("%H"))
          return (hour >= 6 and hour < 18) and "light" or "dark"
        end

        local appearance = get_system_appearance()
        local colorscheme = appearance == "dark" and "github_dark" or "github_light"
        vim.cmd("colorscheme " .. colorscheme)
      end

      -- Установить тему при запуске
      set_theme_based_on_system()

      -- Проверять изменения каждые 30 секунд (опционально)
      local timer = vim.loop.new_timer()
      timer:start(30000, 30000, vim.schedule_wrap(set_theme_based_on_system))
    end,
  },

  {
    "LazyVim/LazyVim",
    opts = {},
  },
}
