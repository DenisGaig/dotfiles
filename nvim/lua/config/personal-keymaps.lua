-- =======================================================
-- 🔑 Keymap pour visualiser les images png dans markdown
-- =======================================================

local mi = require "markdown-images"

vim.keymap.set("n", "<leader>mi", mi.toggle, { buffer = true, desc = "Basculer l'image Markdown" })

-- =======================================================
-- 🔑 Keymap pour visualiser les touches saisies = /nvim/lua/keyviz.lua
-- =======================================================

vim.keymap.set("n", "<leader>uk", require("keyviz").toggle, { desc = "Toggle affichage des touches" })
vim.keymap.set("n", "<leader>uh", require("keyviz").history, { desc = "Historique des touches" })

-- =======================================================
-- 🔑 Keymap pour sortir du multi-cursor à la place de CTRL+L qui est déja pris
-- =======================================================

local mc_ns = vim.api.nvim_create_namespace "nvim.multicursor"

vim.keymap.set("n", "<Esc>", function()
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    vim.cmd.nohlsearch()
end, { desc = "Clear multicursors + search highlight" })

-- =======================================================
-- 🔑 Keymap pour typst edition
-- =======================================================

vim.keymap.set("n", "<leader>yc", function()
    require("config.typst").watch()
end, { desc = "Typst watch" })

vim.keymap.set("n", "<leader>yp", function()
    require("config.typst").preview()
end, { desc = "Typst preview" })

-- =======================================================
-- 🔑 Splits sur commandes de la ligne de commande type
-- :term, :e, :help et autres suivit de <c-l>, <c-j> et <c-cr>
-- =======================================================
local function spltis(mod)
    local cmd = vim.fn.getcmdline()
    return string.format("<C-\\>e'%s %s'<CR><CR>", mod, cmd)
end

--stylua: ignore start
vim.keymap.set('c', '<c-l>', function() return spltis 'vertical' end, { expr = true })
vim.keymap.set('c', '<c-j>', function() return spltis 'horizontal' end, { expr = true })
vim.keymap.set('c', '<c-t>', function() return spltis 'tab' end, { expr = true })
--stylua: ignore end

-- ============================================================
-- 🔑 Toggle inlay hints
-- ============================================================
vim.keymap.set("n", "<leader>th", function()
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = "Basculer les inlay hints" })

-- ============================================================
-- 🔑 Search cword in next split
-- Sélectionner un mot dans un split et le chercher dans l'autre
-- ============================================================
vim.keymap.set("n", "<leader>cw", function()
    local word = vim.fn.expand "<cword>"
    vim.cmd "wincmd w" -- focus le split suivant
    vim.fn.setreg("/", "\\<" .. word .. "\\>")
    vim.cmd "normal! n"
end, { desc = "Search cword in next split" })

-- ============================================================
-- 🔑 Copie le chemin du fichier ouvert
-- ============================================================

vim.keymap.set("n", "<leader>cp", function()
    local path = vim.fn.expand "%:p"
    vim.fn.setreg("+", path)
    print("Copié : " .. path)
end, { desc = "Copier le chemin absolu" })

-- ============================================================
-- 🔑 Toggle autosnippets (parfait pour le Markdown)
-- ============================================================
vim.keymap.set("n", "<leader>cs", "<cmd>LuaSnipAutoToggle<cr>", { desc = "Toggle autosnippets" })

-- ============================================================
-- 🔑 AI Toggle NeoCodeium
-- ============================================================
-- vim.keymap.set("n", "<leader>ae", "<cmd>NeoCodeium enable_buffer<cr>", { desc = "Codeium enable buffer" })
-- vim.keymap.set("n", "<leader>ad", "<cmd>NeoCodeium disable_buffer<cr>", { desc = "Codeium disable buffer" })

vim.keymap.set("n", "<leader>ae", "<cmd>Minuet virtualtext enable<cr>", {
    desc = "Minuet enable buffer",
})

vim.keymap.set("n", "<leader>ad", "<cmd>Minuet virtualtext disable<cr>", {
    desc = "Minuet disable buffer",
})

vim.keymap.set("n", "<leader>at", "<cmd>Minuet virtualtext toggle<cr>", {
    desc = "Minuet toggle buffer",
})

-- ========================================================
-- Compilation et run du fichier courant en C
-- ========================================================
-- vim.keymap.set("n", "<leader>cc", function()
--     vim.cmd "!gcc % -o %:r -Wall -std=c11 && ./%:r"
-- end, { desc = "Compile & run current file" })

vim.keymap.set("n", "<leader>cc", function()
    local file = vim.fn.expand "%"
    local out = vim.fn.expand "%:r"
    vim.cmd("botright split | terminal gcc " .. file .. " -o " .. out .. " -Wall -std=c11 -lm && ./" .. out)
    -- -lm pour utiliser la librairie math.h utilisant libm.so
    vim.cmd "startinsert"
end, { desc = "Compile & run current C file" })

-- ========================================================
-- 🔑 Open Daily Note
-- ========================================================

vim.keymap.set("n", "<leader>dn", function()
    vim.fn.jobstart({ os.getenv "HOME" .. "/.dotfiles/scripts/daily-note.sh" }, { detach = true })
end, { desc = "Open Daily Note" })

-- ========================================================
-- 🔑 Open Daily Journal
-- ========================================================

vim.keymap.set("n", "<leader>dj", function()
    vim.fn.jobstart({ os.getenv "HOME" .. "/.dotfiles/scripts/daily-journal.sh" }, { detach = true })
end, { desc = "Open Daily Journal" })

-- =========================================================
-- TABLE DES MATIÈRES MARKDOWN (markdown-toc)
-- Dépendance : pacman -S markdown-toc
-- Doc : https://github.com/jonschlinkert/markdown-toc
-- Vidéo : https://youtu.be/BVyrXsZ_ViA
-- =========================================================

-- Insère ou met à jour une table des matières dans le fichier markdown courant.
-- Si le marqueur <!-- toc --> est absent, la fonction l'insère avec les headings
-- spécifiés juste après le H1. markdown-toc se charge ensuite de générer la TOC.
--
-- @param heading2 string : ex. "## Contents"
-- @param heading3 string : ex. "### Table of contents"

local function update_markdown_toc(heading2, heading3)
    local path = vim.fn.expand "%" -- Chemin complet du fichier courant
    local bufnr = 0 -- 0 = buffer actif courant

    -- Sauvegarde de la vue courante pour préserver les folds
    vim.cmd "mkview"

    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local toc_exists = false
    local frontmatter_end = 0

    -- Parcourt les lignes pour détecter :
    -- 1. Le frontmatter YAML (délimité par ---)
    -- 2. La présence du marqueur <!-- toc -->
    for i, line in ipairs(lines) do
        -- Détection du début de frontmatter (doit être à la ligne 1)
        if i == 1 and line:match "^---$" then
            for j = i + 1, #lines do
                if lines[j]:match "^---$" then
                    frontmatter_end = j -- Mémorise la ligne de fin du frontmatter
                    break
                end
            end
        end

        -- Si le marqueur TOC existe déjà, pas besoin d'insertion
        if line:match "^%s*<!%-%-%s*toc%s*%-%->%s*$" then
            toc_exists = true
            break
        end
    end

    -- Insertion du marqueur TOC si absent
    if not toc_exists then
        local insertion_line = 1 -- Point d'insertion par défaut

        if frontmatter_end > 0 then
            -- Avec frontmatter : cherche le H1 après la fin du frontmatter
            for i = frontmatter_end + 1, #lines do
                if lines[i]:match "^#%s+" then
                    insertion_line = i + 1 -- Insère juste après le H1
                    break
                end
            end
        else
            -- Sans frontmatter : cherche le H1 depuis le début
            for i, line in ipairs(lines) do
                if line:match "^#%s+" then
                    insertion_line = i + 1 -- Insère juste après le H1
                    break
                end
            end
        end

        -- Insère les headings et le marqueur <!-- toc --> à la position calculée
        vim.api.nvim_buf_set_lines(bufnr, insertion_line, insertion_line, false, { heading2, heading3, "<!-- toc -->" })
    end

    -- Sauvegarde silencieuse avant d'appeler markdown-toc
    -- (nécessaire si le marqueur vient d'être inséré)
    vim.cmd "silent write"

    -- Appel de markdown-toc avec "-" comme style de bullet
    vim.fn.system('markdown-toc --bullets "-" -i ' .. path)

    -- Recharge le buffer pour afficher la TOC générée
    vim.cmd "edit!"
    vim.cmd "silent write"

    vim.notify("TOC updated and file saved", vim.log.levels.INFO)

    -- Restaure la vue sauvegardée (folds inclus)
    vim.cmd "loadview"
end

-- 🔑 Keymaps pour déclencher la génération de TOC
-- <leader>ctt : TOC en anglais
vim.keymap.set("n", "<leader>ctt", function()
    update_markdown_toc("## Contents", "### Table of contents")
end, { desc = "Insert/update Markdown TOC (English)" })

-- ============================================================
-- MARKDOWN TASKS - inspiré de Linkarzu
-- ============================================================

-- 🔑 Alt+l : créer un bullet task sur la ligne courante (mode normal et insert)
vim.keymap.set("n", "<M-l>", function()
    local line = vim.api.nvim_get_current_line()
    if line:match "^%s*$" then
        vim.api.nvim_set_current_line "- [ ] "
    else
        vim.api.nvim_set_current_line("- [ ] " .. line)
    end
    vim.cmd "startinsert!"
end, { desc = "Créer un bullet task" })

vim.keymap.set("i", "<M-l>", function()
    local line = vim.api.nvim_get_current_line()
    vim.api.nvim_set_current_line("- [ ] " .. line:match "^%s*(.-)%s*$")
    vim.cmd "startinsert!"
end, { desc = "Créer un bullet task (insert)" })

-- ============================================================
-- 🔑 Alt+x : toggle task → envoie dans ## Completed tasks avec timestamp
-- ============================================================
vim.keymap.set("n", "<M-x>", function()
    local label_done = "done:"
    local timestamp = os.date "%y%m%d-%H%M"
    local tasks_heading = "## Completed tasks"

    local bufnr = vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local row = cursor[1] -- 1-indexed
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local current_line = lines[row]

    -- Vérifie si c'est une tâche
    if not current_line:match "%- %[.%]" then
        vim.notify("Pas une tâche markdown", vim.log.levels.WARN)
        return
    end

    local is_done = current_line:match "%- %[x%]"
    local has_done_label = current_line:match("`" .. label_done)

    if is_done or has_done_label then
        -- UNTOGGLE : remet en todo, retire timestamp et label
        local restored = current_line:gsub("%- %[x%]", "- [ ]"):gsub("%s*`" .. label_done .. "[^`]*`", "")
        lines[row] = restored
        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
    else
        -- TOGGLE : coche la tâche, ajoute label+timestamp, déplace dans Completed
        local done_line = current_line:gsub("%- %[ %]", "- [x]") .. " `" .. label_done .. " " .. timestamp .. "`"

        -- Retire la ligne courante
        table.remove(lines, row)

        -- Cherche ou crée ## Completed tasks
        local heading_row = nil
        for i, l in ipairs(lines) do
            if l:match "^## Completed tasks" then
                heading_row = i
                break
            end
        end

        if heading_row then
            -- Insère juste après le heading
            table.insert(lines, heading_row + 1, done_line)
        else
            -- Crée la section en bas du fichier
            table.insert(lines, "")
            table.insert(lines, tasks_heading)
            table.insert(lines, done_line)
        end

        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
        -- Replace le curseur sur la même ligne
        vim.api.nvim_win_set_cursor(0, { math.min(row, #lines), 0 })
    end

    vim.cmd "silent! write"
end, { desc = "Toggle task markdown + déplace dans Completed - Skitty Note" })
