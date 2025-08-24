-- ~/.config/nvim/lua/plugins/copilot.lua
return {
  {
    "zbirenbaum/copilot.lua",
    opts = {
      suggestion = {
        enabled = true,
        auto_trigger = true,
        debounce = 50,
        keymap = {
          accept = "<Tab>",
          accept_word = "<C-Right>",
          accept_line = "<C-l>",
          next = "<C-]>",
          prev = "<C-[>",
          dismiss = "<C-h>",
        },
      },
      panel = {
        enabled = true,
        auto_refresh = true,
      },
    },
  },
  {
    "CopilotC-Nvim/CopilotChat.nvim",
    branch = "canary",
    dependencies = {
      { "zbirenbaum/copilot.lua" },
      { "nvim-lua/plenary.nvim" },
    },

    -- Отключаем встроенный LazyVim конфиг
    enabled = function()
      return LazyVim == nil or not LazyVim.has("copilot-chat.nvim")
    end,

    opts = function()
      -- Функция для чтения инструкций из файла
      local function get_copilot_instructions()
        local instructions_file = ".github/copilot-instructions.md"
        if vim.fn.filereadable(instructions_file) == 1 then
          local lines = vim.fn.readfile(instructions_file)
          return "\n\n=== PROJECT SPECIFIC INSTRUCTIONS ===\n" .. table.concat(lines, "\n") .. "\n"
        end
        return ""
      end

      -- Базовый системный промпт с динамическими инструкциями
      local base_system_prompt = [[
You are an AI programming assistant with deep project understanding.
You have access to the current buffer and any additional context provided.
Always consider the full project context, architecture, and patterns when answering.
Act as a senior developer who understands the entire codebase.
If you need more context about the project structure, ask for it specifically.
Provide actionable, contextual advice that fits the project's conventions.
]]

      return {
        debug = false,
        auto_follow_cursor = false,
        auto_insert_mode = true,
        show_help = true,
        question_header = "## User ",
        answer_header = "## Copilot ",
        error_header = "## Error ",
        separator = " ",

        system_prompt = base_system_prompt .. get_copilot_instructions(),

        context = "buffer",

        prompts = {
          Explain = {
            prompt = "/COPILOT_EXPLAIN Write a detailed explanation for the active selection, considering the project architecture and how this code fits into the larger system.",
          },
          Review = {
            prompt = "/COPILOT_REVIEW Review the selected code as a senior developer. Consider project patterns, potential issues, performance, security, and maintainability.",
          },
          Fix = {
            prompt = "/COPILOT_FIX Analyze this code for problems and provide a complete fix. Consider project dependencies, conventions, and best practices.",
          },
          Optimize = {
            prompt = "/COPILOT_REFACTOR Optimize the selected code following project patterns. Consider performance, readability, and maintainability improvements.",
          },
          Docs = {
            prompt = "/COPILOT_DOCS Generate comprehensive documentation for the selection, following the project's documentation style and standards.",
          },
          Tests = {
            prompt = "/COPILOT_TESTS Generate thorough tests for this code, following the project's testing patterns and covering edge cases.",
          },
          Architecture = {
            prompt = "Analyze the architecture and design patterns in this code. How does it fit into the larger system? What improvements would you suggest?",
          },
          Security = {
            prompt = "Review this code for security vulnerabilities and best practices. Consider the project context and potential attack vectors.",
          },
          Performance = {
            prompt = "Analyze this code for performance issues and optimization opportunities. Consider the project's performance requirements.",
          },
        },

        -- Добавляем функцию select_prompt для совместимости
        select_prompt = function()
          local chat = require("CopilotChat")
          local prompts = {}
          for name, prompt in pairs(chat.config.prompts or {}) do
            table.insert(prompts, { name = name, prompt = prompt })
          end

          vim.ui.select(prompts, {
            prompt = "Select a prompt:",
            format_item = function(item)
              return item.name
            end,
          }, function(selected)
            if selected then
              chat.ask(selected.prompt.prompt)
            end
          end)
        end,
      }
    end,

    config = function(_, opts)
      local chat = require("CopilotChat")
      chat.setup(opts)

      -- Функция для обновления системного промпта с инструкциями
      local function update_system_prompt_with_instructions()
        local instructions_file = ".github/copilot-instructions.md"
        if vim.fn.filereadable(instructions_file) == 1 then
          local lines = vim.fn.readfile(instructions_file)
          local instructions = "\n\n=== PROJECT SPECIFIC INSTRUCTIONS ===\n" .. table.concat(lines, "\n") .. "\n"

          local base_system_prompt = [[
You are an AI programming assistant with deep project understanding.
You have access to the current buffer and any additional context provided.
Always consider the full project context, architecture, and patterns when answering.
Act as a senior developer who understands the entire codebase.
If you need more context about the project structure, ask for it specifically.
Provide actionable, contextual advice that fits the project's conventions.
]]

          chat.config.system_prompt = base_system_prompt .. instructions
        end
      end

      -- Ваши пользовательские команды
      vim.api.nvim_create_user_command("CopilotAgent", function()
        -- Обновляем системный промпт перед запуском агента
        update_system_prompt_with_instructions()

        local project_context = {}

        local excluded_dirs = {
          ".venv",
          ".next",
          "node_modules",
          ".git",
          "__pycache__",
          ".mypy_cache",
          "dist",
          "build",
          ".pytest_cache",
          "venv",
          "env",
        }
        local exclude_pattern = table.concat(
          vim.tbl_map(function(dir)
            return "grep -v " .. dir
          end, excluded_dirs),
          " | "
        )

        local find_cmd = "find . -type f \\( -name '*.lua' -o -name '*.js' -o -name '*.ts' -o -name '*.py' -o -name '*.go' -o -name '*.rs' -o -name '*.java' -o -name '*.cpp' -o -name '*.c' \\) | "
          .. exclude_pattern
          .. " | head -300"
        local tree_output = vim.fn.system(find_cmd)
        table.insert(project_context, "=== PROJECT STRUCTURE ===")
        table.insert(project_context, tree_output)

        local config_files = {
          "package.json",
          "pyproject.toml",
          "Cargo.toml",
          "go.mod",
          "requirements.txt",
          "composer.json",
          "pom.xml",
          "Makefile",
          "README.md",
          "tsconfig.json",
          ".gitignore",
        }

        for _, file in ipairs(config_files) do
          if vim.fn.filereadable(file) == 1 then
            local content = vim.fn.readfile(file, "", 300)
            table.insert(project_context, "\n=== " .. file:upper() .. " ===")
            table.insert(project_context, table.concat(content, "\n"))
          end
        end

        local git_branch = vim.fn.system("git branch --show-current 2>/dev/null"):gsub("\n", "")
        if git_branch ~= "" then
          table.insert(project_context, "\n=== GIT INFO ===")
          table.insert(project_context, "Current branch: " .. git_branch)
        end

        local context = table.concat(project_context, "\n")
        chat.ask(
          "I'm now acting as your project agent with full context:\n\n"
            .. context
            .. "\n\n🤖 **Agent Mode Activated** - I now understand your project structure, dependencies, and context. How can I help you with your codebase?"
        )
      end, {})

      vim.api.nvim_create_user_command("CopilotAnalyzeWorkspace", function()
        -- Обновляем системный промпт
        update_system_prompt_with_instructions()

        local buffers = {}
        local buffer_count = 0

        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_name(buf) ~= "" then
            local name = vim.api.nvim_buf_get_name(buf)
            if not name:match("^%w+://") and buffer_count < 30 then
              local lines = vim.api.nvim_buf_get_lines(buf, 0, 300, false)
              table.insert(buffers, "=== " .. vim.fn.fnamemodify(name, ":t") .. " ===")
              table.insert(buffers, table.concat(lines, "\n"))
              table.insert(buffers, "\n")
              buffer_count = buffer_count + 1
            end
          end
        end

        local context = table.concat(buffers, "\n")
        chat.ask(
          "Here's my current workspace context:\n\n"
            .. context
            .. "\n\n🔍 **Workspace Analysis** - I can now see all your open files. What would you like me to help you with?"
        )
      end, {})

      vim.api.nvim_create_user_command("CopilotSmartRefactor", function()
        -- Обновляем системный промпт
        update_system_prompt_with_instructions()

        local current_file = vim.api.nvim_buf_get_name(0)
        local file_content = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")

        chat.ask(
          "🔧 **Smart Refactor Mode**\n\nCurrent file: "
            .. vim.fn.fnamemodify(current_file, ":t")
            .. "\n\n"
            .. file_content
            .. "\n\nPlease analyze this code and suggest comprehensive refactoring improvements considering:\n1. Code structure and organization\n2. Performance optimizations\n3. Best practices and patterns\n4. Maintainability improvements\n5. Potential bugs or issues"
        )
      end, {})

      -- Добавляем команду для перезагрузки инструкций
      vim.api.nvim_create_user_command("CopilotReloadInstructions", function()
        update_system_prompt_with_instructions()
        print("Copilot instructions reloaded from .github/copilot-instructions.md")
      end, {})
    end,

    keys = {
      { "<leader>aa", ":CopilotAgent<cr>", desc = "🤖 Activate Copilot Agent" },
      { "<leader>aw", ":CopilotAnalyzeWorkspace<cr>", desc = "🔍 Analyze Workspace" },
      { "<leader>ar", ":CopilotSmartRefactor<cr>", desc = "🔧 Smart Refactor" },
      { "<leader>ac", ":CopilotChatToggle<cr>", desc = "💬 Toggle Chat" },
      { "<leader>aq", ":CopilotChatQuick<cr>", desc = "⚡ Quick Chat" },
      { "<leader>ah", ":CopilotChatReset<cr>", desc = "🔄 Reset Chat" },
      { "<leader>ai", ":CopilotReloadInstructions<cr>", desc = "📋 Reload Instructions" },
      { "<leader>ae", ":CopilotChatExplain<cr>", mode = "x", desc = "📖 Explain Code" },
      { "<leader>av", ":CopilotChatReview<cr>", mode = "x", desc = "👀 Review Code" },
      { "<leader>af", ":CopilotChatFix<cr>", mode = "x", desc = "🔧 Fix Code" },
      { "<leader>ao", ":CopilotChatOptimize<cr>", mode = "x", desc = "⚡ Optimize Code" },
      { "<leader>ad", ":CopilotChatDocs<cr>", mode = "x", desc = "📝 Add Docs" },
      { "<leader>at", ":CopilotChatTests<cr>", mode = "x", desc = "🧪 Generate Tests" },
      { "<leader>as", "<cmd>CopilotChat Security<cr>", mode = "x", desc = "🔒 Security Review" },
      { "<leader>ap", "<cmd>CopilotChat Performance<cr>", mode = "x", desc = "🚀 Performance Review" },
      { "<leader>aA", "<cmd>CopilotChat Architecture<cr>", mode = "x", desc = "🏗️ Architecture Review" },
    },
  },
}
