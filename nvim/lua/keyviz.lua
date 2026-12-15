-- lua/keyviz.lua
local M = {}
local ns = vim.api.nvim_create_namespace "keyviz"
-- local state = { on = false, keys = {}, buf = nil, win = nil, timer = nil }
local state = { on = false, keys = {}, seq = {}, history = {}, buf = nil, win = nil, timer = nil }
local MAX, TIMEOUT = 8, 3000 -- nb de touches, ms avant effacement
local HIST_MAX = 50

local function flush()
    if #state.seq > 0 then
        table.insert(state.history, table.concat(state.seq, " "))
        if #state.history > HIST_MAX then
            table.remove(state.history, 1)
        end
        state.seq = {}
    end
end

local function close()
    flush()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        vim.api.nvim_win_close(state.win, true)
    end
    state.win, state.keys = nil, {}
end

local function render()
    if not state.on then
        return
    end
    if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
        state.buf = vim.api.nvim_create_buf(false, true)
    end
    local text = " " .. table.concat(state.keys, " ") .. " "
    local cfg = {
        relative = "editor",
        anchor = "SE",
        row = vim.o.lines - 2,
        col = vim.o.columns - 1,
        width = vim.fn.strdisplaywidth(text),
        height = 1,
    }
    vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, { text })
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        vim.api.nvim_win_set_config(state.win, cfg)
    else
        state.win = vim.api.nvim_open_win(
            state.buf,
            false,
            vim.tbl_extend("force", cfg, {
                style = "minimal",
                border = "rounded",
                focusable = false,
                noautocmd = true,
                zindex = 250,
            })
        )
    end
    state.timer = state.timer or vim.uv.new_timer()
    state.timer:stop()
    state.timer:start(TIMEOUT, 0, vim.schedule_wrap(close))
end

function M.toggle()
    if state.on then
        state.on = false
        vim.on_key(nil, ns)
        if state.timer then
            state.timer:stop()
        end
        close()
        return
    end
    state.on = true
    vim.on_key(function(_, typed)
        if not typed or typed == "" then
            return
        end
        local k = vim.fn.keytrans(typed)
        if k:match "^<Mouse" or k:match "^<ScrollWheel" then
            return
        end
        table.insert(state.keys, k)
        table.insert(state.seq, k)
        if #state.keys > MAX then
            table.remove(state.keys, 1)
        end
        vim.schedule(render)
    end, ns)
end

function M.history()
    flush()
    local lines = {}
    for i = #state.history, 1, -1 do
        table.insert(lines, state.history[i])
    end
    if #lines == 0 then
        lines = { "(historique vide)" }
    end
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.cmd "botright 12split"
    vim.api.nvim_win_set_buf(0, buf)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf })
end

return M
