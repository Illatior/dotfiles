local port = os.getenv('GDScript_Port') or '6006'
local cmd = vim.lsp.rpc.connect('127.0.0.1', tonumber(port))
local pipe = '/tmp/godot.pipe'

vim.lsp.start({
  name = 'Godot',
  cmd = cmd,
  root_dir = vim.fs.dirname(vim.fs.find({ 'project.godot', '.git' }, { upward = true })[1]),
  on_attach = function(client, bufnr)
    vim.api.nvim_command('echo serverstart("' .. pipe .. '")')
  end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
  pattern = "*.gd",
  callback = function()
    if not vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] then
      vim.cmd("set ft=gdscript")
      pcall(vim.treesitter.start)
    end
  end,
})
