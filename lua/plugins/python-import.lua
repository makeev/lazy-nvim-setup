-- ~/.config/nvim/lua/plugins/python-import.lua
return {
  {
    "kiyoon/python-import.nvim",
    build = "uv tool install . --force --reinstall",
    ft = "python",
    dependencies = { "rcarriga/nvim-notify" },
    keys = {
      -- Оставить существующие клавиши
      {
        "<M-CR>",
        function()
          require("python_import.api").add_import_current_word_and_notify()
        end,
        mode = { "i", "n" },
        desc = "Add python import",
        ft = "python",
      },
      {
        "<leader>pi",
        function()
          require("python_import.api").add_import_current_word_and_move_cursor()
        end,
        mode = "n",
        desc = "Add python import",
        ft = "python",
      },
    },
    config = function(_, opts)
      require("python_import").setup(opts)

      -- Добавить кастомные Code Actions
      local function register_code_actions()
        local actions = {}

        -- Функция для добавления импорта
        local function add_import_action()
          local word = vim.fn.expand("<cword>")
          if word and word ~= "" then
            require("python_import.api").add_import_current_word_and_notify()
          end
        end

        -- Добавить в список Code Actions
        table.insert(actions, {
          title = "Add import for '" .. vim.fn.expand("<cword>") .. "'",
          action = add_import_action,
        })

        return actions
      end

      -- Хук для добавления в Code Actions
      local original_code_action = vim.lsp.buf.code_action
      vim.lsp.buf.code_action = function(options)
        -- Сначала показать стандартные Code Actions
        original_code_action(options)

        -- Затем добавить наши кастомные действия
        if vim.bo.filetype == "python" then
          local word = vim.fn.expand("<cword>")
          if word and word ~= "" then
            vim.notify("Tip: Use Alt+Enter to add import for '" .. word .. "'", vim.log.levels.INFO)
          end
        end
      end
    end,
    opts = {
      extend_lookup_table = {
        import_as = {
          np = "numpy",
          pd = "pandas",
          plt = "matplotlib.pyplot",
        },
      },
    },
  },
}
