-- Bundled example Lua plugin for Ruby Code.app
-- Users can drop additional .lua plugins into /Settings/Code/plugins/

code.register_command("word-count", "Count Words & Lines", function()
    local text = code.buffer.text()
    if not text then
        code.status("No file open")
        return
    end
    local words = 0
    local in_word = false
    for i = 1, #text do
        local b = string.byte(text, i)
        if b > 32 then
            if not in_word then
                words = words + 1
                in_word = true
            end
        else
            in_word = false
        end
    end
    local lines = code.buffer.line_count()
    code.status("Words: " .. tostring(words) .. " | Lines: " .. tostring(lines) .. " | Bytes: " .. tostring(#text))
end)

code.register_command("trim-trailing", "Trim Trailing Whitespace", function()
    local text = code.buffer.text()
    if not text then return end
    local out = {}
    local start = 1
    local trimmed = 0
    while start <= #text do
        local nl = string.find(text, "\n", start, true)
        local line = nl and string.sub(text, start, nl - 1) or string.sub(text, start)
        local clean = string.gsub(line, "[ \t]+$", "")
        if #clean ~= #line then trimmed = trimmed + 1 end
        out[#out + 1] = clean
        if not nl then break end
        start = nl + 1
    end
    if string.sub(text, #text) == "\n" then
        out[#out + 1] = ""
    end
    if trimmed > 0 then
        code.buffer.set_text(table.concat(out, "\n"))
        code.status("Trimmed " .. tostring(trimmed) .. " line(s)")
    else
        code.status("No trailing whitespace")
    end
end)
