local M = {}
local applied = {}

local function keycode(lhs)
    return vim.api.nvim_replace_termcodes(lhs, true, true, true)
end

local function key_variants(lhs, mode)
    local layout = require("nvim_shortcuts_manager.langmap")
    local keys = { lhs }
    if layout.aliases and (mode == "n" or mode == "v" or mode == "x" or mode == "o") then
        vim.list_extend(keys, layout.aliases(lhs))
    end
    return keys
end

local function global_map(lhs, mode)
    local visible = vim.fn.maparg(lhs, mode, false, true)
    if not visible.lhs then return end
    if visible.buffer == 0 then return visible end
    -- A buffer-local mapping can hide the global binding from maparg().
    local key = keycode(lhs)
    for _, mapping in ipairs(vim.api.nvim_get_keymap(mode)) do
        if keycode(mapping.lhs) == key then return mapping end
    end
end

local function same_mapping(left, right)
    return left and right and left.desc == right.desc and left.callback == right.callback and left.rhs == right.rhs
        and left.expr == right.expr and left.noremap == right.noremap and left.nowait == right.nowait
        and left.silent == right.silent
end

function M.native_defaults()
    local defaults = {}
    for _, mode in ipairs({ "n", "x", "v", "o", "i", "s", "t", "c" }) do
        defaults[mode] = {}
        for _, mapping in ipairs(vim.api.nvim_get_keymap(mode)) do
            if mapping.sid == -8 then defaults[mode][keycode(mapping.lhs)] = mapping end
        end
    end
    return defaults
end

function M.apply(entries, overrides, defaults)
    overrides = overrides or {}
    for _, map in ipairs(applied) do
        for _, lhs in pairs(map.slots) do
            if same_mapping(global_map(lhs, map.mode), map.binding) then
                require("nvim_shortcuts_manager.langmap").delete_global_key(map.mode, lhs)
            end
        end
    end
    applied = {}
    local reservations, candidates = {}, {}
    for _, entry in ipairs(entries) do
        local override
        if entry.id then override = overrides[entry.id] end
        local lhs = type(override) == "string" and override or entry[1]
        local modes = type(entry[4]) == "table" and entry[4] or { entry[4] or "n" }
        local planned = {}
        candidates[entry] = planned
        for _, mode in ipairs(modes) do
            local priority = override ~= nil and 3 or entry.priority or 2
            local map = { lhs = lhs, mode = mode, priority = priority, entry = entry, slots = {} }
            planned[#planned + 1] = map
            if override ~= false then
                for _, variant in ipairs(key_variants(lhs, mode)) do
                    local key = mode .. ":" .. keycode(variant)
                    if not map.slots[key] then
                        map.slots[key] = variant
                        reservations[key] = reservations[key] or {}
                        local contenders = reservations[key]
                        contenders[#contenders + 1] = map
                    end
                end
            end
        end
    end

    local result = {}
    for _, entry in ipairs(entries) do
        local modes = {}
        local item = vim.tbl_extend("force", {}, entry)
        item.group = entry[1]:match("^<leader>([a-z])")
        local blocked
        for _, map in ipairs(candidates[entry]) do
            local conflict
            for key, variant in pairs(map.slots) do
                for _, other in ipairs(reservations[key]) do
                    if other ~= map and other.priority >= map.priority then conflict = other.entry[3]; break end
                end
                if not conflict then
                    local existing = global_map(variant, map.mode)
                    -- A profile override of a native mapping replaces its translated alias as well.
                    if existing and not entry.id then
                        local original = defaults and defaults[map.mode] and defaults[map.mode][keycode(map.lhs)]
                        if same_mapping(existing, original) then existing = nil end
                    end
                    if existing then conflict = existing.desc or existing.lhs end
                end
                if conflict then break end
            end
            if next(map.slots) and not conflict then
                vim.keymap.set(map.mode, map.lhs, entry[2], { silent = true, desc = entry[3], expr = entry.expr })
                local actual = global_map(map.lhs, map.mode)
                applied[#applied + 1] = { mode = map.mode, slots = map.slots, binding = actual }
                modes[#modes + 1], item[1] = map.mode, map.lhs
            elseif conflict then
                blocked = conflict
            end
        end
        if blocked then
            item[3] = ("%s (key conflict: %s)"):format(item[3], blocked)
            if item.uk then item.uk = ("%s (конфлікт клавіш: %s)"):format(item.uk, blocked) end
        end
        if #modes == 0 then
            item[1] = "—"
            item.unbound = true
        else
            item[4] = modes
        end
        result[#result + 1] = item
    end
    return result
end

function M.run(entry)
    local keys = entry.unbound and entry[2] or entry[1]
    if type(entry[2]) == "function" and (entry.id or entry.unbound) then
        if not entry.expr then return entry[2]() end
        if entry.unbound then keys = entry[2]() end
    end
    if type(keys) == "string" then
        vim.api.nvim_feedkeys(keycode(keys), entry.unbound and "n" or "m", false)
    end
end

return M
