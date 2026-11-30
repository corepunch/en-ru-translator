local format = require "en_ru.data_format"
local M = {}
local cache = {}

local function records(read, path, fn)
    local body, err = read(path)
    if not body then error(("cannot read %s: %s"):format(path, err or "missing data"), 0) end
    for line in body:gmatch("[^\r\n]+") do
        if line:sub(1, 1) ~= "#" then
            fn(format.fields(line))
        end
    end
end

local function disk(path)
    local f, err = io.open(path, "rb")
    if not f then return nil, err end
    local data = f:read("a")
    f:close()
    return data
end

local function at(map, key)
    if not map[key] then map[key] = {} end
    return map[key]
end

M.disk = disk

function M.load(root, reader, base_only)
    root = root or "dictionary"
    if not reader and not base_only and cache[root] then return cache[root] end
    local function file(name, fn)
        records(reader or disk, root .. "/" .. name, function(row)
            row.source=name
            fn(row)
        end)
    end
    local data = {words = {}, forms = {}, exceptions = {}}
    local function authored(row)
        local group = at(at(data.words, row[1]), row[2])
        group[#group + 1] = {word = row[3], frame = row[4] or "", modifier = row[5], authored = true, source = row.source}
    end
    local function form(row)
        at(data.forms, row[1])[row[2]] = {flags = row[3], variants = row[4] or "", source = row.source}
    end
    local vocabulary, assets = {}, {}
    file("vocabulary.tsv", function(row) vocabulary[#vocabulary+1]=row end)
    file("assets.tsv", function(row) assets[#assets+1]=row end)
    file("scene.tsv", authored)
    for _, row in ipairs(vocabulary) do authored(row) end
    for _, asset in ipairs(assets) do
        assert(asset[2]:match("^[a-z]+%-%d+%.tsv$"), "invalid data manifest")
        file(asset[2], function(row)
            if asset[1] == "lex" then
                local group = at(at(data.words, row[1]), row[2])
                for word in row[3]:gmatch("[^|]+") do
                    group[#group + 1] = {word = word, frame = "", source = row.source}
                end
            elseif asset[1] == "forms" then
                form(row)
            elseif asset[1] == "exceptions" then
                at(data.exceptions, row[1])[row[2]] = row[3]
            else
                error("unknown dictionary shard type: " .. asset[1])
            end
        end)
    end
    file("scene-forms.tsv", form)
    if not base_only then
        local edited={}
        file("editor-words.tsv",function(row)
            local action,en,pos,ru=table.unpack(row,1,4)
            local senses=at(at(data.words,en),pos)
            for i=#senses,1,-1 do if senses[i].word==ru then table.remove(senses,i) end end
            if action=="set" then
                local group=at(at(edited,en),pos)
                group[#group+1]={word=ru,frame=row[5] or "",modifier=row[6],
                    source=row.source, authored=true}
            else assert(action=="delete","unknown dictionary edit: "..tostring(action)) end
        end)
        for en, tags in pairs(edited) do
            for pos, senses in pairs(tags) do
                for _, entry in ipairs(data.words[en][pos]) do senses[#senses+1]=entry end
                data.words[en][pos]=senses
            end
        end
        for en,tags in pairs(data.words) do
            for pos,senses in pairs(tags) do
                if #senses==0 then tags[pos]=nil end
            end
            if not next(tags) then data.words[en]=nil end
        end
        file("editor-forms.tsv",function(row)
            local action,ru,pos=table.unpack(row,1,3)
            if action=="set" then
                at(data.forms,ru)[pos]={flags=row[4],variants=row[5] or "",source=row.source}
            elseif action=="delete" then
                if data.forms[ru] then data.forms[ru][pos]=nil end
            else error("unknown paradigm edit: "..tostring(action)) end
        end)
    end
    if not reader and not base_only then cache[root] = data end
    return data
end

local function has(data, word, pos)
    local senses=data.words[word] and data.words[word][pos]
    return senses and #senses>0 and senses or nil
end

function M.english(data, word, pos)
    local direct = has(data, word, pos)
    local exception = data.exceptions[word] and data.exceptions[word][pos]
    if exception and (not direct or pos == "v" or pos == "n") then
        for root in exception:gmatch("[^|]+") do
            if root ~= word and has(data, root, pos) then
                return root, pos == "v" and (word:match("ing$") and "ing" or "past")
                    or pos == "n" and "p"
                    or pos == "a" and word:match("er$") and "comp"
                    or nil
            end
        end
    end
    local function find(stem, ending)
        if stem and has(data, stem .. ending, pos) then return stem .. ending end
    end
    if pos == "a" and word:match("er$") then
        local root = find(word:match("^(.+)er$"), "")
            or find(word:match("^(.+)er$"), "e")
        if not root and word:match("ier$") then
            root = find(word:match("^(.+)ier$"), "y")
        end
        if not root then
            local stem = word:match("^(.-)(%a)%2er$")
            if stem then root = find(stem .. word:sub(#stem+1, #stem+1), "") end
        end
        if root then return root, "comp" end
    end
    if direct then return word end
    if pos == "v" then
        local stem, suffix = word:match("^(.+)(ing)$")
        if not stem then stem, suffix = word:match("^(.+)(ed)$") end
        if stem then
            local feature = suffix == "ing" and "ing" or "past"
            local root = find(stem, "") or find(stem, "e")
            if not root and stem:sub(-1) == stem:sub(-2, -2) then root = find(stem:sub(1, -2), "") end
            if not root and stem:sub(-1) == "i" then root = find(stem:sub(1, -2), "y") end
            if root then return root, feature end
        end
    end
    if pos == "v" or pos == "n" then
        local feature = pos == "n" and "p" or "present"
        local root = find(word:match("^(.+)ies$"), "y") or
            find(word:match("^(..+)s$"), "") or find(word:match("^(..+)es$"), "")
        if root then return root, feature end
    end
end

function M.paradigm(data, lemma, pos)
    return data.forms[lemma] and data.forms[lemma][pos]
end

local function variant(paradigm, lemma, key)
    if not paradigm then return nil end
    if not paradigm.decoded then
        paradigm.decoded = format.decode(lemma,paradigm.variants)
    end
    return paradigm.decoded[key]
end

function M.noun(data, lemma, number, case, after_preposition)
    local p = M.paradigm(data, lemma, "n")
    local key = number .. case
    return (after_preposition and variant(p, lemma, key .. "x")) or variant(p, lemma, key) or lemma
end

function M.adjective(data, lemma, number, gender, case, animate)
    local p = M.paradigm(data, lemma, "a")
    local key = (number == "p" and "p" or gender) .. case
    return variant(p, lemma, key .. animate) or variant(p, lemma, key) or lemma
end

function M.verb(data, lemma, subject, tense)
    local p = M.paradigm(data, lemma, "v")
    local ending = subject.num .. subject.person
    if tense == "inf" then return lemma end
    if tense == "imperative" then
        return variant(p, lemma, "i" .. subject.num) or lemma
    elseif tense == "past" then
        return variant(p, lemma, "t" .. (subject.num == "p" and "p" or subject.gender)) or lemma
    elseif tense == "future" then
        return variant(p, lemma, "f" .. ending) or
            (variant(M.paradigm(data, "быть", "v"), "быть", "f" .. ending) or "будет") .. " " .. lemma
    end
    return variant(p, lemma, "p" .. ending) or variant(p, lemma, "f" .. ending) or lemma
end

function M.short(data, lemma, subject)
    return variant(M.paradigm(data, lemma, "a"), lemma, "q" .. (subject.num=="p" and "p" or subject.gender))
end

function M.passive(data, lemma, subject)
    return variant(M.paradigm(data, lemma, "v"), lemma, "q" .. (subject.num=="p" and "p" or subject.gender))
end

function M.gerund(data, lemma)
    local p = M.paradigm(data, lemma, "v")
    if not p then return nil end
    local explicit = variant(p, lemma, "g")
    if explicit then return explicit end
    local pp3 = variant(p, lemma, "pp3") or variant(p, lemma, "fp3")
    if not pp3 then return nil end
    local refl, stem
    if pp3:sub(-4) == "ся" then refl = true; stem = pp3:sub(1, -5) else stem = pp3 end
    local base, conj2
    if stem:sub(-4) == "ют" then base = stem:sub(1, -5)
    elseif stem:sub(-4) == "ут" then base = stem:sub(1, -5)
    elseif stem:sub(-4) == "ят" then base = stem:sub(1, -5); conj2 = true
    elseif stem:sub(-4) == "ат" then base = stem:sub(1, -5); conj2 = true
    end
    if not base then return nil end
    local last2 = base:sub(-2)
    local sibilant = last2=="ш" or last2=="ж" or last2=="щ" or last2=="ч"
    local suffix = sibilant and "а" or "я"
    return base .. suffix .. (refl and "сь" or "")
end

return M
