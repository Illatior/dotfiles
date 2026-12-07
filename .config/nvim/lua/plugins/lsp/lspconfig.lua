return {
  'neovim/nvim-lspconfig',
  event = { 'BufReadPre', 'BufNewFile' },
  dependencies = {
    { 'hrsh7th/cmp-nvim-lsp' },
    { "antosha417/nvim-lsp-file-operations", config = true },
    { 'j-hui/fidget.nvim',                   tag = 'legacy' },
  },
  config = function()
    local lsp_util = require('lspconfig.util')

    vim.filetype.add({
      extension = {
        tf = 'terraform',
        tfvars = 'terraform-vars',
      },
    })

    local servers = {
      gopls = {
        settings = {
          gopls = {
            gofumpt = true,
            usePlaceholders = true,
            staticcheck = true,
            completeFunctionCalls = true, -- new
            analyses = {
              unusedparams = true,
              unusedvariable = true,
              unusedwrite = true,
              unusedresult = true,
              shadow = true,
            },
            hints = {
              assignVariableTypes = true,
              compositeLiteralFields = true,
              compositeLiteralTypes = true,
              constantValues = true,
              functionTypeParameters = true,
              parameterNames = true,
              rangeVariableTypes = true,
            },
          },
        },
      },
      lua_ls = {
        settings = {
          Lua = {
            -- make the language server recognize "vim" global
            diagnostics = {
              globals = { "vim", "hl" },
            },
            workspace = {
              -- make language server aware of runtime files
              library = {
                [vim.fn.expand("$VIMRUNTIME/lua")] = true,
                [vim.fn.stdpath("config") .. "/lua"] = true,
                ["/usr/share/hypr/stubs"] = true,
              },
            },
          }
        }
      },
      solidity_ls_nomicfoundation = {},
      ts_ls = {},
      docker_compose_language_service = {},
      dockerls = {
        settings = {
          docker = {
            languageserver = {
              formatter = { ignoreMultilineInstructions = true },
            },
          },
        },
      },
      java_language_server = {},
      ruby_lsp = {},
      gdscript = {},
      clangd = {
        cmd = {
          "clangd",
          "--background-index",
          "--clang-tidy",
          "--completion-style=detailed",
          "--header-insertion=iwyu",
        },
        init_options = {
          clangdFileStatus = true,
        },
      },
      qmlls = {},
      ansiblels = {
        settings = {
          ansible = {
            -- optional but nice:
            ansible = { path = "ansible" },
            ansibleLint = { enabled = true, path = "ansible-lint" },
            executionEnvironment = { enabled = false },
            python = { interpreterPath = "python3" },
            validation = { enabled = true },
          },
        },
        root_dir = lsp_util.root_pattern('ansible.cfg', '.ansible.lint', 'playbooks', 'roles', 'inventory', '.git'),
      },
      terraformls = {},
    }

    local on_attach = function(_, bufnr)
      local nmap = function(keys, func, desc)
        if desc then
          desc = "LSP: " .. desc
        end

        vim.keymap.set('n', keys, func, { noremap = true, buffer = bufnr, silent = true, desc = desc })
      end

      nmap('K', vim.lsp.buf.hover, "[K] hover documentation")
      nmap('gd', vim.lsp.buf.definition, "[G]oto [D]efinition")

      nmap("gd", "<cmd>Telescope lsp_definitions<CR>", "[g]oto [d]efinition")
      nmap("gD", vim.lsp.buf.declaration, "[g]oto [D]eclaration")
      nmap("gi", "<cmd>Telescope lsp_implementations<CR>", "[g]oto [i]mplementation")
      nmap("go", "<cmd>Telescope lsp_type_definitions", "[g]oto type definition")
      nmap("<C-s>", vim.lsp.buf.signature_help, "signature help")
      nmap("gf", "<cmd>Telescope lsp_references<CR>", "[g]oto references")
      nmap("K", vim.lsp.buf.hover, "hover documentation")
      nmap("<leader>vws", vim.lsp.buf.workspace_symbol, "workspace symbol")
      nmap("<leader>rn", vim.lsp.buf.rename, "[r]e[n]ame")
      nmap(
        '<leader>wl',
        function()
          print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
        end,
        '[W]orkspace [L]ist Folders'
      )
      vim.keymap.set(
        { 'n', 'v' },
        "<leader>ca",
        vim.lsp.buf.code_action,
        { noremap = true, buffer = bufnr, silent = true, desc = "lsp [c]ode [a]ctions" }
      )
    end
    vim.keymap.set("n", "<leader>rs", ":lsp restart<CR>", { noremap = true, silent = true, desc = "restart lsp" })

    -- diagnostics come from LSP *and* nvim-lint, so these are global, not in on_attach
    vim.diagnostic.config({
      jump = {
        wrap = true, -- config() replaces the whole `jump` table, so keep the default
        -- built-in ]d / [d: show the message after jumping
        on_jump = function(_, bufnr)
          vim.diagnostic.open_float({ bufnr = bufnr, scope = 'cursor', focus = false })
        end,
      },
    })
    vim.keymap.set('n', '<leader>d', vim.diagnostic.open_float, { desc = 'Show [d]iagnostics for current line' })
    vim.keymap.set('n', '<leader>vd', vim.diagnostic.open_float, { desc = 'open float' })
    vim.keymap.set('n', '<leader>D', '<cmd>Telescope diagnostics bufnr=0<CR>', { desc = 'Show buffer [D]iagnostics' })


    local lsp = vim.lsp.config
    local configs = require('lspconfig.configs')

    if not configs.gdscript then
      configs.gdscript = {
        default_config = {
          cmd = { 'ncat', 'localhost', os.getenv 'GDScript_Port' or '6005' },
          filetypes = { 'gdscript', 'gd' },
          root_dir = function(fname)
            return vim.fs.dirname(vim.fs.find({ 'project.godot', '.git' }, { upward = true, path = fname })[1])
          end,
          name = 'gdscript',
        },
      }
    end

    local capabilities = require('cmp_nvim_lsp').default_capabilities()
    for server, server_opts in pairs(servers) do
      local opts = {
        capabilities = capabilities,
        on_attach = on_attach,
      }
      if server_opts.file_types ~= nil then
        opts.filetypes = server_opts.file_types
      end
      if server_opts.settings ~= nil then
        opts.settings = server_opts.settings
      end
      if server_opts.root_dir ~= nil then
        opts.root_dir = server_opts.root_dir
      end

      -- lsp[server].setup(opts)
      vim.lsp.config(server, opts)
      vim.lsp.enable(server)
    end

    -- docker-compose lsp client fix
    local function set_filetype(pattern, filetype)
      vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
        pattern = pattern,
        command = "set filetype=" .. filetype,
      })
    end

    set_filetype({ "docker-compose.yml" }, "yaml.docker-compose")
    set_filetype({ "docker-compose.yaml" }, "yaml.docker-compose")

    require('fidget').setup {
      window = {
        blend = 0,
      },
    }
  end
}
