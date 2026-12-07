return {
  'mfussenegger/nvim-lint',
  event = { 'BufReadPre', 'BufNewFile' },
  init = function()
    vim.filetype.add({ pattern = { ['.*%.pkr%.hcl'] = 'hcl.packer' } })
  end,
  config = function()
    local lint = require('lint')

    local packer_severity = {
      Error = vim.diagnostic.severity.ERROR,
      Warning = vim.diagnostic.severity.WARN,
    }

    -- `packer validate` checks the whole directory (all *.pkr.hcl in it) and
    -- has no JSON output, so parse its plain-text blocks:
    --
    --   Error: <summary>
    --
    --     on <file> line <n>, in ...:
    --      <n>: <source line>
    --
    --   <detail, possibly multi-line>
    lint.linters.packer_validate = {
      cmd = 'packer',
      args = {
        'validate',
        function() return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':p:h') end,
      },
      stdin = false,
      append_fname = false,
      stream = 'stdout',
      ignore_exitcode = true,
      parser = function(output, bufnr)
        local buf_file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ':t')
        local diagnostics = {}
        local current

        local function flush()
          if not current then return end
          local message = current.summary
          if #current.detail > 0 then
            message = message .. '\n' .. table.concat(current.detail, '\n')
          end
          local lnum = 0
          if current.file and vim.fn.fnamemodify(current.file, ':t') == buf_file then
            lnum = current.line - 1
          elseif current.file then
            -- packer stops at the first broken file; surface it here so a
            -- clean-looking buffer doesn't hide a broken sibling
            message = string.format('%s:%d: %s', vim.fn.fnamemodify(current.file, ':t'), current.line, message)
          end
          table.insert(diagnostics, {
            lnum = lnum,
            col = 0,
            message = message,
            severity = current.severity,
            source = 'packer validate',
          })
          current = nil
        end

        for _, line in ipairs(vim.split(output, '\n', { plain = true })) do
          local kind, summary = line:match('^(%a+): (.+)$')
          if kind and packer_severity[kind] then
            flush()
            current = { severity = packer_severity[kind], summary = summary, detail = {} }
          elseif current then
            local file, lnum = line:match('^%s+on (.-) line (%d+)')
            if file then
              current.file, current.line = file, tonumber(lnum)
            elseif line ~= '' and not line:match('^%s') then
              -- detail lines start at column 0; source snippets are indented
              table.insert(current.detail, line)
            end
          end
        end
        flush()

        return diagnostics
      end,
    }

    lint.linters_by_ft = {
      packer = { 'packer_validate' },
    }

    vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
      group = vim.api.nvim_create_augroup('nvim-lint', { clear = true }),
      callback = function()
        lint.try_lint()
      end,
    })
  end,
}
