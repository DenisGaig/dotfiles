local M = {}

-- Configuration par défaut
M.config = {
    width = 40, -- largeur maximale en cellules
    height = 20, -- hauteur maximale en cellules
    zindex = 50,
    cell_ratio = 2, -- hauteur / largeur d'une cellule en pixels (à ajuster)
}

local image_id = nil

--- Recherche le chemin d'une image Markdown sur la ligne courante.
local function get_image_path()
    local line = vim.api.nvim_get_current_line()

    -- Recherche : ![description](chemin/image.png)
    local destination = line:match "!%[[^%]]*%]%((.-)%)"

    if not destination then
        return nil
    end

    -- Gestion des chemins entre chevrons :
    -- ![description](<chemin avec espaces/image.png>)
    destination = destination:match "^<([^>]+)>" or destination:match "^(%S+)"

    if not destination then
        return nil
    end

    -- On ne traite que les chemins locaux.
    if destination:match "^%a+://" then
        vim.notify("Les URL distantes ne sont pas prises en charge.", vim.log.levels.WARN)
        return nil
    end

    local path

    -- Chemin absolu ou relatif au document Markdown.
    if vim.fn.isabsolutepath(destination) == 1 then
        path = vim.fn.fnamemodify(destination, ":p")
    else
        local buf_dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h")

        path = vim.fn.fnamemodify(buf_dir .. "/" .. destination, ":p")
    end

    return path
end

--- Lit les dimensions d'un fichier PNG dans son en-tête IHDR.
local function get_png_dimensions(path)
    local file = io.open(path, "rb")

    if not file then
        return nil, nil
    end

    local header = file:read(24)
    file:close()

    -- Vérification de la signature PNG.
    if not header or header:sub(1, 8) ~= "\137PNG\r\n\26\n" then
        return nil, nil
    end

    -- Les dimensions sont stockées en big-endian
    -- aux octets 17 à 24.
    local b = { header:byte(17, 24) }

    local width = b[1] * 16777216 + b[2] * 65536 + b[3] * 256 + b[4]

    local height = b[5] * 16777216 + b[6] * 65536 + b[7] * 256 + b[8]

    return width, height
end

--- Affiche l'image associée à la ligne courante.
function M.show()
    if not vim.ui.img then
        vim.notify("vim.ui.img indisponible.", vim.log.levels.ERROR)
        return
    end

    local path = get_image_path()

    if not path then
        vim.notify("Aucune image Markdown détectée sur cette ligne.", vim.log.levels.WARN)
        return
    end

    if not path:lower():match "%.png$" then
        vim.notify("Seules les images PNG sont prises en charge.", vim.log.levels.WARN)
        return
    end

    if vim.fn.filereadable(path) == 0 then
        vim.notify("Image introuvable : " .. path, vim.log.levels.ERROR)
        return
    end

    -- Récupération des dimensions réelles du PNG.
    local img_width, img_height = get_png_dimensions(path)

    if not img_width or not img_height or img_width == 0 or img_height == 0 then
        vim.notify("Impossible de lire les dimensions du PNG.", vim.log.levels.ERROR)
        return
    end

    -- Supprime l'image précédente.
    M.hide()

    -- Position à l'écran de la ligne courante.
    local win = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(win)
    local pos = vim.fn.screenpos(win, cursor[1], 1)

    if pos.row == 0 then
        return
    end

    -- Place l'image sous la ligne courante.
    local row = pos.row + 1
    local col = pos.col

    -- Dimensions disponibles dans le terminal.
    local available_width = vim.o.columns - col + 1
    local available_height = vim.o.lines - row - vim.o.cmdheight

    -- Limites effectives : configuration et terminal.
    local max_width = math.min(M.config.width, available_width)
    local max_height = math.min(M.config.height, available_height)

    if max_width < 1 or max_height < 1 then
        vim.notify("Pas assez de place pour afficher l'image.", vim.log.levels.WARN)
        return
    end

    -- Facteur de réduction commun aux deux dimensions.
    -- L'image tient dans le rectangle sans déformation.
    -- Hauteur de l'image exprimée en "largeurs de cellule"
    local scale = math.min(max_width / img_width, max_height / (img_height / M.config.cell_ratio))

    local width = math.max(1, math.floor(img_width * scale))
    local height = math.max(1, math.floor(img_height * scale / M.config.cell_ratio))

    -- Lecture et affichage de l'image.
    local ok, result = pcall(function()
        local data = vim.fn.readblob(path)

        return vim.ui.img.set(data, {
            row = row,
            col = col,
            width = width,
            height = height,
            zindex = M.config.zindex,
        })
    end)

    if not ok then
        vim.notify("Erreur d'affichage : " .. tostring(result), vim.log.levels.ERROR)
        return
    end

    image_id = result
end

--- Masque l'image actuellement affichée.
function M.hide()
    if image_id then
        vim.ui.img.del(image_id)
        image_id = nil
    end
end

--- Initialise les commandes.
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})

    vim.api.nvim_create_user_command("MarkdownImageShow", M.show, {
        desc = "Afficher l'image Markdown sous le curseur",
    })

    vim.api.nvim_create_user_command("MarkdownImageHide", M.hide, {
        desc = "Masquer l'image Markdown",
    })

    -- =======================================================
    -- 🔑 Keymap pour visualiser les images PNG dans Markdown
    -- =======================================================

    vim.api.nvim_create_autocmd("FileType", {
        pattern = { "markdown", "mdx" },
        callback = function(ev)
            vim.keymap.set("n", "<leader>mi", require("markdown-images").toggle, {
                buffer = ev.buf,
                desc = "Basculer l'image Markdown",
            })
        end,
    })

    -- Nettoyage lorsque l'on quitte le buffer.
    vim.api.nvim_create_autocmd("BufLeave", {
        callback = M.hide,
        desc = "Masquer l'image Markdown en quittant le buffer",
    })
end

function M.toggle()
    if image_id then
        M.hide()
    else
        M.show()
    end
end

return M
