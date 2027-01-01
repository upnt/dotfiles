-- Read-only checks for the repository's Markdown links and disclosure structure.
-- Run with: nvim --clean -l scripts/check-docs.lua
local script = debug.getinfo(1, "S").source:sub(2)
local root = vim.env.DOTFILES_DOCS_ROOT or vim.fn.fnamemodify(script, ":p:h:h")
root = vim.fs.normalize(vim.fn.fnamemodify(root, ":p"))

local files = vim.fn.glob(root .. "/*.md", false, true)
vim.list_extend(files, vim.fn.glob(root .. "/docs/**/*.md", false, true))
table.sort(files)

local errors, documents = {}, {}
local link_count, anchor_count = 0, 0

local function fail(file, line, message)
  local name = file:sub(1, #root + 1) == root .. "/" and file:sub(#root + 2) or file
  table.insert(errors, ("%s:%d: %s"):format(name, line, message))
end

local function decode(text)
  return (text:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

local function slug(text)
  text = text:gsub("%[([^%]]+)%]%([^%)]+%)", "%1"):gsub("<[^>]+>", "")
  text = vim.fn.tolower(text):gsub("[%p]", function(ch)
    return (ch == "-" or ch == "_") and ch or ""
  end)
  return text:gsub("%s", "-")
end

assert(decode("file%20name.md") == "file name.md")
assert(slug("Nix and `Git`") == "nix-and-git")

for _, file in ipairs(files) do
  local doc = { links = {}, anchors = {} }
  documents[file] = doc
  local fence, depth, headings = nil, 0, {}
  for line_number, line in ipairs(vim.fn.readfile(file)) do
    local marker = line:match("^%s*([`~]+)")
    if marker and #marker >= 3 and (marker:match("^`+$") or marker:match("^~+$")) then
      if not fence then
        fence = { marker = marker:sub(1, 1), length = #marker, line = line_number }
      elseif marker:sub(1, 1) == fence.marker and #marker >= fence.length
          and line:match("^%s*[`~]+%s*$") then
        fence = nil
      end
    elseif not fence then
      for _ in line:gmatch("<details[%s>]") do
        depth = depth + 1
      end
      for id in line:gmatch("<a%s+id=[\"']([^\"']+)[\"']%s*>") do
        if doc.anchors[id] then
          fail(file, line_number, "duplicate anchor: " .. id)
        end
        doc.anchors[id] = { line = line_number, hidden = depth > 0 }
        anchor_count = anchor_count + 1
      end
      local heading = line:match("^#+%s+(.+)")
      if heading then
        local id = slug(heading:gsub("%s+#+%s*$", ""))
        local count = headings[id] or 0
        headings[id] = count + 1
        if count > 0 then
          id = id .. "-" .. count
        end
        doc.anchors[id] = doc.anchors[id] or { line = line_number, hidden = depth > 0 }
      end
      for target in line:gmatch("%]%(([^%)]+)%)") do
        if not target:match("^[%a][%w+.-]*:") and not target:match("^//") then
          table.insert(doc.links, { target = target, line = line_number })
        end
      end
      for _ in line:gmatch("</details%s*>") do
        depth = depth - 1
        if depth < 0 then
          fail(file, line_number, "closing details without an opening tag")
          depth = 0
        end
      end
      if line:find("\226\128\139", 1, true) then
        fail(file, line_number, "invisible zero-width space")
      end
    end
  end
  if fence then
    fail(file, fence.line, "unclosed code fence")
  end
  if depth ~= 0 then
    fail(file, 1, "unclosed details")
  end
end

for _, file in ipairs(files) do
  for _, link in ipairs(documents[file].links) do
    link_count = link_count + 1
    local path, fragment = link.target:match("^([^#]*)#(.*)$")
    path = decode(path or link.target)
    local target = path == "" and file or vim.fs.normalize(vim.fs.dirname(file) .. "/" .. path)
    if not vim.uv.fs_stat(target) then
      fail(file, link.line, "missing target: " .. link.target)
    elseif fragment and fragment ~= "" then
      local destination = documents[target]
      if destination then
        local anchor = destination.anchors[decode(fragment)]
        if not anchor then
          fail(file, link.line, "missing anchor: " .. link.target)
        elseif anchor.hidden then
          fail(file, link.line, "anchor is inside closed details: " .. link.target)
        end
      elseif target:match("%.md$") then
        fail(file, link.line, "Markdown target is outside the checked document set: " .. link.target)
      end
    end
  end
end

-- The reference tables repeat a few values needed to understand actual behavior.
-- Check the static LSP lists and custom keys without loading the user's config.
local spec_file = root .. "/docs/reference/editor.md"
if vim.uv.fs_stat(spec_file) then
  local spec = table.concat(vim.fn.readfile(spec_file), "\n")
  local function literal_list(source, field)
    local body = source:match(field .. "%s*=%s*{(.-)}")
    if not body then
      return nil
    end
    local values = {}
    for value in body:gmatch('"([^"]+)"') do
      table.insert(values, value)
    end
    return #values > 0 and values or nil
  end
  for _, file in ipairs(vim.fn.glob(root .. "/nvim/lsp/*.lua", false, true)) do
    local source = table.concat(vim.fn.readfile(file), "\n")
    local cmd = literal_list(source, "cmd")
    local filetypes = literal_list(source, "filetypes")
    local markers = literal_list(source, "root_markers")
    local name = vim.fn.fnamemodify(file, ":t:r")
    if not cmd or not filetypes or not markers then
      fail(file, 1, "LSP lists are no longer static; update the specification check")
    else
      local row = "| " .. name .. " | `" .. table.concat(cmd, " ") .. "` | "
        .. table.concat(filetypes, "、") .. " | " .. table.concat(markers, "、") .. " |"
      if not spec:find(row, 1, true) then
        fail(spec_file, 1, "LSP specification differs from source: " .. name)
      end
    end
  end
  local init_file = root .. "/nvim/init.lua"
  if vim.uv.fs_stat(init_file) then
    local source = table.concat(vim.fn.readfile(init_file), "\n")
    local keys = {}
    for key in source:gmatch('vim%.keymap%.set%(%s*"n"%s*,%s*"([^"]+)"') do
      keys[key] = true
      if not spec:find("| `" .. key .. "` |", 1, true) then
        fail(spec_file, 1, "missing key specification: " .. key)
      end
    end
    for key in spec:gmatch("| `(<Leader>[^`]+)` |") do
      if not keys[key] then
        fail(spec_file, 1, "key specification has no matching declaration: " .. key)
      end
    end
  end
end

if #files == 0 then
  table.insert(errors, "No Markdown documents found")
end
if #errors > 0 then
  io.stderr:write(table.concat(errors, "\n") .. "\n")
  vim.cmd("cquit")
end
print(("Documentation OK: %d files, %d local links, %d explicit anchors"):format(
  #files, link_count, anchor_count
))
