-- Ouvre et crée un buffer scratch (post-it dans Neovim) non enregistré
-- Ouvrir avec :Scratch

vim.api.nvim_create_user_command("Scratch", function(opts)
    vim.cmd "bel 10new"
    local buf = vim.api.nvim_get_current_buf()
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = opts.args ~= "" and opts.args or ""
    if opts.args == "" then
        vim.diagnostic.enable(false, { bufnr = buf })
        vim.b[buf].completion = false
    end
end, { desc = "Open a scratch buffer", nargs = "?" })

-- Toggle keyviz user command
vim.api.nvim_create_user_command("KeyvizToggle", function()
    require("keyviz").toggle()
end, {})
