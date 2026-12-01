-- Small, inspectable English clause analysis and Russian transfer.
local lex = require "en_ru.lexicon"
local tokenize = require "en_ru.tokenize"
local M = {}

local articles = {a=true, an=true, the=true, some=true, no=true}
local lex_pos = {"n", "v", "a", "r"}
local pronouns = {
    i={"я","s","1","m"}, me={"я","s","1","m"},
    you={"ты","s","2","m"}, he={"он","s","3","m"}, him={"он","s","3","m"},
    she={"она","s","3","f"}, her={"она","s","3","f"}, it={"оно","s","3","n"},
    we={"мы","p","1","m"}, us={"мы","p","1","m"},
    they={"они","p","3","m"}, them={"они","p","3","m"},
    someone={"кто-то","s","3","m"}, somebody={"кто-то","s","3","m"},
    anyone={"кто-нибудь","s","3","m"}, anybody={"кто-нибудь","s","3","m"},
    everyone={"все","p","3","m"}, everybody={"все","p","3","m"},
    everything={"всё","s","3","n"}, anything={"что-нибудь","s","3","n"},
    myself={"себя","s","1","m"}, yourself={"себя","s","2","m"},
    himself={"себя","s","3","m"}, herself={"себя","s","3","f"},
    itself={"себя","s","3","n"}, ourselves={"себя","p","1","m"},
    themselves={"себя","p","3","m"}, yourselves={"себя","p","2","m"},
}
local possessives = {my="мой", your="твой", his="его", her="её", its="его",
    our="наш", their="их", whose="чей"}
local preps = {
    ["in"]={"в","l","a"}, into={"в","a"}, at={"в","l"}, ["on"]={"на","l","a"},
    from={"из","g"}, to={"к","d"}, ["for"]={"для","g"}, ["with"]={"с","i"},
    without={"без","g"}, behind={"за","i"}, above={"над","i"}, below={"под","i"},
    through={"через","a"}, across={"через","a"}, by={"у","g"}, toward={"к","d"}, towards={"к","d"},
    of={"","g"}, before={"перед","i"}, after={"после","g"},
    about={"о","l"}, near={"около","g"}, beside={"рядом с","i"}, under={"под","i","a"}, between={"между","i"},
    against={"у","g"}, beneath={"под","i"}, upon={"на","l","a"}, among={"среди","g"},
    along={"вдоль","g"}, around={"вокруг","g"}, onto={"на","a"}, within={"внутри","g"},
    beyond={"за","i"}, past={"мимо","g"}, despite={"несмотря на","a"}, during={"во время","g"},
    underneath={"под","i"}, ["until"]={"до","g"}, over={"над","i"},
    inside={"в","l","a"}, outside={"за","i"},
}
local joins = {["and"]="и", ["or"]="или", but="но", although="хотя", though="хотя",
    because="потому что", since="поскольку",
    than="чем",
    when="когда", ["while"]="пока", before="прежде чем", after="после того как",
    ["if"]="если", unless="если не", ["until"]="пока не", like="как",
    ["as if"]="как будто", ["as though"]="как будто"}
local clause_markers = {that=true, which=true, who=true, whom=true}
local title_words = {dr="доктор", mr="мистер", mrs="миссис", ms="мисс", prof="профессор", lord="лорд", lady="леди"}
local auxiliaries = {
    am={"be","present"}, is={"be","present"}, are={"be","present"},
    was={"be","past"}, were={"be","past"}, been={"be","past"}, being={"be","ing"},
    do_={"do","present"}, does={"do","present"}, did={"do","past"},
    has={"have","present"}, had={"have","past"},
    will={"will","future"}, shall={"will","future"},
    can={"can","present"}, could={"can","past"}, must={"must","present"},
    should={"should","present"}, may={"may","present"},
}
local modals = {can="мочь", must="должен", should="следует", may="возможно"}
local contractions = {["i'm"]={"i","am"}, ["you're"]={"you","are"}, ["he's"]={"he","is"},
    ["she's"]={"she","is"}, ["it's"]={"it","is"}, ["there's"]={"there","is"}, ["we're"]={"we","are"}, ["they're"]={"they","are"},
    ["won't"]={"will","not"}, ["can't"]={"can","not"}, ["shan't"]={"shall","not"}}
local linking_verbs = {
    look=true, seem=true, appear=true, feel=true, smell=true,
    taste=true, sound=true, grow=true, become=true, remain=true,
    turn=true, stay=true, prove=true, stand=true, hang=true, sit=true,
}
local bare_place = {
    home={static="дома", toward="домой"}, here={static="здесь", toward="сюда"},
    there={static="там", toward="туда"}, inside={static="внутри", toward="внутрь"},
    outside={static="снаружи", toward="наружу"},
    upstairs={static="наверху", toward="наверх"}, downstairs={static="внизу", toward="вниз"},
    ashore={static="на берегу", toward="на берег"}, back={toward="обратно"},
    forward={toward="вперёд", static="вперёд"},
    out={toward="наружу"}, away={toward="прочь"},
}
local compass = {north="север", south="юг", west="запад", east="восток",
    northeast="северо-восток", northwest="северо-запад", southeast="юго-восток", southwest="юго-запад"}
local vertical = {up="вверх", upward="вверх", upwards="вверх", down="вниз", downward="вниз", downwards="вниз"}
local surface_nouns = {
    ceiling=true, roof=true, wall=true, floor=true, table=true, shelf=true,
    ground=true, surface=true, top=true, stair=true, stairs=true, staircase=true,
    street=true, rooftop=true, terrace=true, balcony=true, dock=true, wharf=true,
    hill=true, mountain=true, tree=true, platform=true,
    hook=true, rafter=true, rafters=true, rack=true, peg=true, nail=true,
    ledge=true, windowsill=true, mantle=true, countertop=true, workbench=true,
}
local function is_place(w) return bare_place[w] or compass[w] or vertical[w] end
local dir_preps = {to=true,into=true,toward=true,towards=true,onto=true}
local numerals = {one=1,two=2,three=3,four=4,five=5,six=6,seven=7,eight=8,nine=9,ten=10}
local number_text = {"один","два","три","четыре","пять","шесть","семь","восемь","девять","десять"}
local fixed_pronouns = {["его"]=true,["её"]=true,["их"]=true}
local default_subject = {num="s", gender="m", person="3"}
local negative_pronouns = {nobody=true, nothing=true, ["no one"]=true}

local translit_map = {
    a="а", b="б", c="к", d="д", e="е", f="ф", g="г", h="х", i="и",
    j="дж", k="к", l="л", m="м", n="н", o="о", p="п", q="к", r="р",
    s="с", t="т", u="у", v="в", w="у", x="кс", y="й", z="з",
}
local translit_digraph = {
    sh="ш", ch="ч", th="т", ph="ф", zh="ж", kh="х",
    ee="и", oo="у", ey="ей", ay="ей", ow="оу", ou="ау",
}
local function transliterate(raw)
    local s = raw:lower()
    local out, i = {}, 1
    while i <= #s do
        local di = s:sub(i, i+1)
        local d = translit_digraph[di]
        if d then out[#out+1] = d; i = i + 2
        else
            local ch = translit_map[s:sub(i, i)]
            out[#out+1] = ch or s:sub(i, i)
            i = i + 1
        end
    end
    return tokenize.upper_first(table.concat(out))
end

local cyr_consonant = {}
for _, c in ipairs({"б","в","г","д","ж","з","к","л","м","н","п","р","с","т","ф","х","ц","ч","ш","щ"}) do
    cyr_consonant[c] = true
end
local function fallback_decline(lemma, gender, case)
    if case == "n" then return nil end
    local last_char = lemma:sub(-2)
    if gender == "m" and cyr_consonant[last_char] then
        if case == "g" or case == "a" then return lemma .. "а"
        elseif case == "d" then return lemma .. "у"
        elseif case == "i" then return lemma .. "ом"
        elseif case == "l" then return lemma .. "е"
        end
    end
    return nil
end

local function analyse_words(data, words)
    local expanded = {}
    for _, w in ipairs(words) do
        if #w.word > 2 and w.word:sub(-2) == "'s" and not contractions[w.word] then
            local base = w.word:sub(1, -3)
            expanded[#expanded+1] = {raw=w.raw:sub(1,-(2+1)), word=base, start=w.start}
            expanded[#expanded+1] = {raw="'s", word="'s", start=w.start+#w.raw-2}
        else
            expanded[#expanded+1] = w
        end
    end
    words = expanded
    local out = {}
    local i = 1
    while i <= #words do
        local t = words[i]
        local combined, length
        local root, feature=lex.english(data,t.word,"v")
        for n=math.min(3,#words-i+1),2,-1 do
            local parts={}
            for k=i,i+n-1 do parts[#parts+1]=words[k].word end
            local name=table.concat(parts," ")
            local group=data.words[name]
            local verb_name=root and root.." "..table.concat(parts," ",2)
            if group or (verb_name and data.words[verb_name]) then
                combined,length={word=name,raw=name,pos={}},n
                if group then
                    for _,pos in ipairs(lex_pos) do if group[pos] then combined.pos[pos]={root=name} end end
                end
                if verb_name and data.words[verb_name] and data.words[verb_name].v then
                    combined.pos.v={root=verb_name,feature=feature}
                end
                break
            end
        end
        if combined then
            out[#out+1]=combined
            i=i+length
        else
            local expansion = contractions[t.word]
            if not expansion then
                local base = t.word:match("^(.+)n't$")
                if base then expansion = {base,"not"} end
            end
            if not expansion then
                local base = t.word:match("^(.+)'ll$")
                if base then expansion = {base,"will"} end
            end
            if not expansion then
                local base = t.word:match("^(.+)'ve$")
                if base then expansion = {base,"have"} end
            end
            if not expansion then
                local base = t.word:match("^(.+)'d$")
                if base then expansion = {base,"had"} end
            end
            if not expansion then
                local base = t.word:match("^(.+)'re$")
                if base then expansion = {base,"are"} end
            end
            if not expansion then
                if t.word == "cannot" then expansion = {"can", "not"} end
            end
            if not expansion then
                local base = t.word:match("^(.+)'s$")
                if base then
                    expansion = {base, "'s"}
                    expansion.raw_base = t.raw:sub(1, #t.raw - 2)
                end
            end
            for exp_idx, value in ipairs(expansion or {t.word}) do
                local raw = expansion and (exp_idx == 1 and expansion.raw_base or value) or t.raw
                local w = {word=value, raw=raw or value, pos={}}
                if value:match("^%a") then
                    for _, pos in ipairs(lex_pos) do
                        local root, feature = lex.english(data, value, pos)
                        if root then w.pos[pos] = {root=root, feature=feature} end
                    end
                    if not next(w.pos) and value:match("%-") then
                        local parts={}
                        for part in value:gmatch("[^%-]+") do parts[#parts+1]=part end
                        if #parts>=2 then
                            local tail=parts[#parts]
                            local root,feat=lex.english(data,tail,"a")
                            if root and data.words[root] and data.words[root]["a"] then w.pos.a={root=root,feature=feat} end
                            if not w.pos.a then
                                local vroot,vfeat=lex.english(data,tail,"v")
                                if vroot and (vfeat=="past" or tail:match("ed$") or tail:match("n$")) then
                                    local vsenses=data.words[vroot] and data.words[vroot]["v"] or {}
                                    local best_passive
                                    for _,s in ipairs(vsenses) do
                                        local vp=lex.paradigm(data,s.word,"v")
                                        if vp and vp.flags:sub(4,4)=="f" then
                                            local pp=lex.passive(data,s.word,{num="s",gender="m"})
                                            if pp and pp~=s.word then best_passive=pp; break end
                                        end
                                    end
                                    if not best_passive then
                                        for _,s in ipairs(vsenses) do
                                            local pp=lex.passive(data,s.word,{num="s",gender="m"})
                                            if pp and pp~=s.word then best_passive=pp; break end
                                        end
                                    end
                                    if best_passive then
                                        local long=best_passive
                                        if long:match("ён$") then long=long:gsub("ён$","ённый")
                                        elseif long:match("ен$") then long=long.."ный"
                                        elseif long:match("ан$") then long=long.."ный"
                                        elseif long:match("ят$") then long=long:gsub("ят$","ятый")
                                        elseif long:match("ут$") then long=long:gsub("ут$","утый")
                                        elseif long:match("ит$") then long=long:gsub("ит$","итый")
                                        elseif long:match("ем$") then long=long.."ый"
                                        elseif long:match("им$") then long=long.."ый"
                                        elseif long:match("т$") then long=long.."ый"
                                        end
                                        if not lex.paradigm(data,long,"a") then
                                            local st=long:match("^(.-)ый$") or long:match("^(.-)ой$")
                                            if st then
                                                local d={}
                                                for _,k in ipairs{"mn","ma-"} do d[k]=st.."ый" end
                                                d["ma+"]=st.."ого"
                                                d.fn=st.."ая"; d.fa=st.."ую"
                                                d.nn=st.."ое"; d.na=st.."ое"
                                                d.pn=st.."ые"; d["pa-"]=st.."ые"; d["pa+"]=st.."ых"
                                                for _,k in ipairs{"mg","ng"} do d[k]=st.."ого" end
                                                for _,k in ipairs{"fg","fd","fi","fl"} do d[k]=st.."ой" end
                                                for _,k in ipairs{"md","nd"} do d[k]=st.."ому" end
                                                d.pd=st.."ым"
                                                for _,k in ipairs{"mi","ni"} do d[k]=st.."ым" end
                                                d.pi=st.."ыми"
                                                for _,k in ipairs{"ml","nl"} do d[k]=st.."ом" end
                                                for _,k in ipairs{"pg","pl"} do d[k]=st.."ых" end
                                                if not data.forms[long] then data.forms[long]={} end
                                                data.forms[long]["a"]={flags="m---",variants="",decoded=d}
                                            end
                                        end
                                        w.pos.a={root=vroot,feature="compound"}
                                        w._compound_sense={word=long,frame=""}
                                    end
                                end
                            end
                            if not w.pos.a and not w.pos.n then
                                local nroot,nfeat=lex.english(data,tail,"n")
                                if nroot then w.pos.n={root=nroot,feature=nfeat} end
                            end
                        end
                    end
                    if possessives[value] and w.pos.n and w.pos.n.feature=="p" then w.pos.n=nil end
                    local aux = auxiliaries[value == "do" and "do_" or value]
                    if aux then
                        w.aux = aux[1]
                        w.pos.v = {root=aux[1], feature=aux[2]}
                    elseif value == "be" or value == "have" then w.aux = value end
                end
                out[#out + 1] = w
            end
            i=i+1
        end
    end
    return out
end

local function vtoken(t) return t and t.pos.v end
local function follows_group(t)
    return not t or preps[t.word] or joins[t.word] or clause_markers[t.word] or is_place(t.word)
        or t.aux or t.raw:match("^%p") or t.word=="—"
end
local function lexical(data, t, pos)
    local id = t and t.pos[pos]
    return id and data.words[id.root] and data.words[id.root][pos] or {}
end
local function candidate(data,t,pos)
    return lexical(data,t,pos)[1] or pos=="a" and t._compound_sense or nil
end
local function lexical_head(t)
    return t and (pronouns[t.word] or t.pos.n or t.raw:match("^%d")
        or (t.raw:match("^%u") and not (t.pos.r and not t.pos.n and not t.pos.a)))
end

local function place_particle(t, i, last)
    local w=t[i] and t[i].word
    if not is_place(w) then return false end
    if not bare_place[w] then return true end
    local next=t[i+1]
    if i>=last or not next then return true end
    return not (articles[next.word] or possessives[next.word] or pronouns[next.word]
        or w=="back" and next.word=="of"
        or next.pos.n and not (next.pos.r or vtoken(next)) and not joins[next.word])
end

-- Recognize an NP by its grammatical shape, not by matching a translated phrase.
local function np(ctx, i, last, depth)
    local t, data = ctx.t, ctx.data
    local start, mods = i, {}
    local number, possessive, neg, count, quantity
    if i > last then return nil, i end
    if t[i].word=="all" and i<last and (articles[t[i+1].word] or lexical_head(t[i+1])) then
        mods[#mods+1]="весь"; i=i+1
    end
    local most_det
    if t[i].word=="most" and i<last and (lexical_head(t[i+1]) or t[i+1].pos.a) then
        most_det=true; i=i+1
    end
    if articles[t[i].word] then neg = t[i].word == "no"; i = i + 1 end
    if i <= last and possessives[t[i].word] and i < last and
            (not pronouns[t[i].word] or lexical_head(t[i+1]) or t[i+1].pos.a) then
        possessive = possessives[t[i].word]
        if t[i].word == "your" and ctx.formal then possessive = "ваш" end
        i = i + 1
    end
    if i < last and (numerals[t[i].word] or t[i].word:match("^%d+$")) and
        (lexical_head(t[i+1]) or t[i+1].pos.a) then
        count = t[i].word
        quantity = numerals[count] or tonumber(count)
        i = i + 1
    end
    while i < last and t[i].pos.a and (not follows_group(t[i]) or compass[t[i].word]) do
        local next=t[i+1]
        local coordinated=next.word=="and" and i+2<last and t[i+2].pos.a
        local comma_adj=not coordinated and next.raw=="," and i+2<=last and t[i+2].pos.a
        if comma_adj then
            local look=i+2
            while look<=last and t[look].pos.a and not t[look].pos.n do look=look+1
                if look<=last and t[look].raw=="," and look+1<=last and t[look+1].pos.a then look=look+1 end
            end
            if not (look<=last and lexical_head(t[look])) then comma_adj=false end
        end
        if not coordinated and not comma_adj and (follows_group(next) or not(lexical_head(next) or next.pos.a)) then break end
        if t[i].pos.v and t[i].pos.v.feature=="past" and t[i].pos.n and i==start then break end
        if t[i].pos.n and vtoken(next)
            and (next.pos.v.feature and #mods>0
                 or (i+2<=last and articles[t[i+2].word])) then break end
        local n_sense=candidate(data,t[i],"n")
        if n_sense and n_sense.authored and not candidate(data,t[i],"a").authored then break end
        if t[i].pos.a.feature=="comp" then mods[#mods+1]="более" end
        mods[#mods + 1] = candidate(data,t[i],"a").word
        i=i+1
        if coordinated then mods[#mods+1]=false; i=i+1 end
        if comma_adj then i=i+1 end
    end
    local head = t[i]
    if i > last or not head or joins[head.word] or preps[head.word] or head.aux then
        return nil, start
    end
    local head_noun_only = head.pos.n and not head.pos.a
    if not head_noun_only and head.pos.n and head.pos.a then
        local ns = candidate(data,head,"n")
        local as = candidate(data,head,"a")
        if ns and ns.authored and not (as and as.authored) then head_noun_only = true end
    end
    local next_noun_ok = i<last and t[i+1].pos.n and not t[i+1].pos.r
        and not is_place(t[i+1].word)
        and not pronouns[t[i+1].word] and not preps[t[i+1].word] and not joins[t[i+1].word]
        and not articles[t[i+1].word]
    if next_noun_ok and vtoken(t[i+1]) and t[i+1].pos.n then
        local next2 = i+2 <= last and t[i+2]
        if not (next2 and vtoken(next2) and not next2.pos.n and not next2.pos.a and not next2.aux) then
            next_noun_ok = false
        end
    elseif next_noun_ok and vtoken(t[i+1]) then
        next_noun_ok = false
    end
    if not pronouns[head.word] and not negative_pronouns[head.word]
        and head_noun_only and next_noun_ok
        and not title_words[head.word]
        and not data.words[head.word.." "..t[i+1].word]
        and not t[i+1].aux
        and not (i+2 <= last and t[i+2].word == "'s" and t[i+1].raw:match("^%u")) then
        local mod_sense=candidate(data,head,"n")
        if mod_sense then mods.gen_mod={lemma=mod_sense.word, word=head.word, token=head} end
        i=i+1; head=t[i]
    end
    local p = pronouns[head.word]
    local sense = candidate(data,head,"n")
    local unknown_proper = head.raw:match("^%u") and not next(head.pos) and i < last
    if not p and not sense and not lexical_head(head) and not unknown_proper
        and (i == start or head.pos.v or head.pos.r) then
        return nil, start
    end
    if not p and not sense and (head.raw == "" or not head.raw:match("^[%a%d]")) then return nil,start end
    local lemma = p and p[1] or compass[head.word] or sense and sense.word or head.raw
    if title_words[head.word] then
        lemma = title_words[head.word]
        if i < last and t[i+1].raw == "." then i = i + 1 end
    elseif not p and not compass[head.word] and head.raw:match("^%u") and not sense
        and (i > 1 or unknown_proper) then
        lemma = transliterate(head.raw)
    end
    local authored_modifier=sense and sense.modifier
    local complement
    if authored_modifier and authored_modifier ~= "" then
        if authored_modifier:find(" ",1,true) then complement=authored_modifier
        else mods[#mods+1]=authored_modifier end
    end
    local par = lex.paradigm(data, lemma,"n")
    if not par and lemma:find(" ",1,true) then
        par = lex.paradigm(data, lemma:match("[^ ]+$"), "n")
    end
    local english_lemma = head.pos.n and head.pos.n.root or head.word
    number = p and p[2] or head.pos.n and head.pos.n.feature or "s"
    if par and par.variants:match("^p") and not par.variants:match("s[ngdail]") then number="p" end
    if head.word == "you" and ctx.formal then lemma, number = "вы", "p" end
    if english_lemma == "news" then number = "s" end
    if quantity then number = quantity == 1 and "s" or "p" end
    local title_lemma
    local is_title_head = title_words[head.word]
    local title_fem = is_title_head and (head.word == "mrs" or head.word == "ms" or head.word == "lady")
    if i+2 <= last and t[i+2].word == "'s" and not p
        and t[i+1].raw:match("^%u") and (sense or is_title_head) then
        title_lemma = lemma
        i = i + 1; head = t[i]
        sense = candidate(data, head, "n")
        lemma = is_title_head and transliterate(head.raw)
            or (sense and sense.word or transliterate(head.raw))
        par = lex.paradigm(data, lemma, "n")
        english_lemma = head.pos.n and head.pos.n.root or head.word
        number = head.pos.n and head.pos.n.feature or "s"
    end
    if i < last and t[i+1].word == "'s" then
        local owner = {
            lemma=lemma, complement=complement, num=number, person=p and p[3] or "3",
            gender=p and p[4] or par and par.flags:sub(1,1) or (title_fem and "f" or "m"),
            animate=par and par.flags:sub(2,2) or p and "+" or "-",
            mods=mods, possessive=possessive, count=count, quantity=quantity,
            word=english_lemma, token=head, title=title_lemma
        }
        local child_np, child_end = np(ctx, i+2, last, (depth or 0)+1)
        if child_np then
            child_np.gen_owner = owner
            return child_np, child_end
        end
    end
    local indef_pronoun=head.word=="nothing" or head.word=="something" or head.word=="nobody"
        or head.word=="someone" or head.word=="somebody" or head.word=="anyone" or head.word=="anybody"
        or head.word=="everyone" or head.word=="everybody" or head.word=="everything" or head.word=="anything"
    if indef_pronoun and i<last and t[i+1].pos.a and not vtoken(t[i+1]) then
        local a = candidate(data,t[i+1],"a")
        if a then mods.post = a.word; i = i + 1 end
    elseif indef_pronoun and i<last and t[i+1].pos.a and not vtoken(t[i+1]) and
        (i+1==last or not lexical_head(t[i+2])) then
        mods.post=candidate(data,t[i+1],"a").word; i=i+1
    end
    local participle
    if not p and i<last and vtoken(t[i+1]) and t[i+1].pos.v.feature
        and (t[i+1].pos.v.feature=="past" or t[i+1].pos.v.feature=="ing")
        and (i+1==last or (t[i+2] and preps[t[i+2].word] and not is_place(t[i+2].word))
            or (t[i+2] and t[i+2].raw==",")) then
        local vt=t[i+1]
        local vsense=candidate(data,vt,"v")
        if vsense then
            local gender=par and par.flags:sub(1,1) or "m"
            local anim=par and par.flags:sub(2,2) or "-"
            local part_form
            if vt.pos.v.feature=="past" then
                local adj=vt.pos.a and candidate(data,vt,"a")
                if adj then
                    part_form=lex.adjective(data,adj.word,number,gender,"n",anim)
                else
                    local vsenses=lexical(data,vt,"v")
                    for _,s in ipairs(vsenses) do
                        local vp=lex.paradigm(data,s.word,"v")
                        if vp and vp.flags:sub(4,4)=="f" then
                            local pp=lex.passive(data,s.word,{num=number,gender=gender})
                            if pp and pp~=s.word then part_form=pp; break end
                        end
                    end
                    if not part_form then
                        part_form=lex.passive(data,vsense.word,{num=number,gender=gender})
                    end
                end
            end
            local pp_prep, pp_obj
            local pp_end=i+2
            if i+2<=last and preps[t[i+2].word] then
                local pw=t[i+2].word
                local pp=preps[pw]
                local obj_np,obj_end=np(ctx,i+3,last,(depth or 0)+1)
                if obj_np then
                    if vt.pos.v.feature=="past" and (pw=="with" or pw=="in") then
                        pp_obj={group=obj_np, case="i"}
                    else
                        pp_prep=pp[1]
                        pp_obj={group=obj_np, case=pp[2]}
                    end
                    pp_end=obj_end
                end
            end
            participle={word=part_form or vsense.word, pp_prep=pp_prep, pp_obj=pp_obj,
                feature=vt.pos.v.feature}
            i=pp_end-1
        end
    end
    local child, finish
    if (depth or 0)<3 and i+2<=last and t[i+1].word=="of" then
        child,finish=np(ctx,i+2,last,(depth or 0)+1)
    end
    return {lemma=lemma, complement=complement, child=child, participle=participle, num=number, person=p and p[3] or "3",
        gender=p and p[4] or par and par.flags:sub(1,1) or "m",
        animate=par and par.flags:sub(2,2) or p and "+" or "-",
        neg=neg, mods=mods, possessive=possessive, count=count, quantity=quantity, most=most_det, word=english_lemma,
        content=sense and sense.frame == "content", token=head}, finish or i + 1
end

local function noun(ctx, group, case, pp)
    local forms, num = {}, group.num
    local nouncase, nounnum = case,num
    if group.most then
        forms[#forms+1]="большинство"
        nouncase,nounnum="g","p"
    elseif group.quantity then
        local value = group.quantity
        local last, tens = value % 10, value % 100
        if (case == "n" or case == "a") and not (case == "a" and group.animate == "+") then
            if last == 1 and tens ~= 11 then num,nounnum = "s","s"
            elseif last >= 2 and last <= 4 and (tens < 12 or tens > 14) then nouncase,nounnum = "g","s"
            else nouncase,nounnum = "g","p" end
        end
        local literal = numerals[group.count] and number_text[value] or group.count
        if numerals[group.count] then
            if value == 1 then literal = lex.adjective(ctx.data,literal,"s",group.gender,case,group.animate)
            elseif value == 2 and group.gender == "f" and (case == "n" or case == "a") then literal = "две" end
        end
        forms[#forms + 1] = literal
    end
    local function add_adj(value)
        forms[#forms + 1] = lex.adjective(ctx.data, value, num, group.gender, case, group.animate)
    end
    if group.possessive then
        if fixed_pronouns[group.possessive] then forms[#forms+1]=group.possessive else add_adj(group.possessive) end
    end
    for _, mod in ipairs(group.mods) do
        if mod then add_adj(mod) else forms[#forms+1]="и" end
    end
    if group.title then forms[#forms+1]=lex.noun(ctx.data,group.title,"s",nouncase) end
    local main_form = lex.noun(ctx.data, group.lemma, nounnum, nouncase, pp)
    if main_form == group.lemma and nouncase ~= "n" and nounnum == "s"
        and not lex.paradigm(ctx.data, group.lemma, "n") then
        main_form = fallback_decline(group.lemma, group.gender, nouncase) or main_form
    end
    forms[#forms + 1] = main_form
    if group.complement then forms[#forms+1]=group.complement end
    if group.gen_owner then forms[#forms+1]=noun(ctx,group.gen_owner,"g") end
    if group.child then forms[#forms+1]=noun(ctx,group.child,"g") end
    if group.mods.gen_mod then forms[#forms+1]=lex.noun(ctx.data,group.mods.gen_mod.lemma,"s","g") end
    if group.participle then
        forms[#forms+1]=group.participle.word
        if group.participle.pp_prep then
            forms[#forms+1]=group.participle.pp_prep
        end
        if group.participle.pp_obj then
            forms[#forms+1]=noun(ctx,group.participle.pp_obj.group,group.participle.pp_obj.case,true)
        end
    end
    if group.mods.post then
        forms[#forms+1]=lex.adjective(ctx.data,group.mods.post,"s","n","g","-")
    end
    return table.concat(forms," ")
end

local function located_np(ctx, first, last, case)
    local group, after=np(ctx,first,last)
    if not group then return nil,first end
    return noun(ctx,group,case,true),after
end

local function place(ctx, first,last,directed,only_preposition)
    local t=ctx.t
    if first>last or not t[first] then return nil,first end
    local w=t[first].word
    if compass[w] and first<last and t[first+1].word=="of" then
        local anchor,after=located_np(ctx,first+2,last,"g")
        if anchor then return "к "..lex.noun(ctx.data,compass[w],"s","d").." от "..anchor,after end
    end
    if w=="to" and first<last then
        local k=t[first+1].word=="the" and first+2 or first+1
        if k<=last and compass[t[k].word] then return "на "..compass[t[k].word],k+1 end
    end
    if not only_preposition then
        if bare_place[w] and place_particle(t,first,last) then
            local phrase
            if directed then phrase=bare_place[w].toward else phrase=bare_place[w].static end
            if phrase then return phrase,first+1 end
        end
        if w=="down" and first<last and not vertical[t[first+1].word] then
            local dg,da=np(ctx,first+1,last)
            if dg then return "по "..noun(ctx,dg,"d",true),da end
        end
        if vertical[w] then return vertical[w],first+1 end
        if compass[w] then return "на "..compass[w],first+1 end
    end
    if w=="from" then
        if first<last and t[first+1].word=="behind" then
            local group,after=np(ctx,first+2,last)
            if group then return "из-за "..noun(ctx,group,"g",true),after end
        end
        if first<last and t[first+1].word=="under" then
            local group,after=np(ctx,first+2,last)
            if group then return "из-под "..noun(ctx,group,"g",true),after end
        end
        local group,after=np(ctx,first+1,last)
        if group then
            local prep=(surface_nouns[group.word] or compass[group.word]) and "с" or "из"
            local noun_text=noun(ctx,group,"g",true)
            if prep=="с" then
                local c1,c2=noun_text:sub(1,2),noun_text:sub(3,4)
                if (c1=="с" or c1=="ш" or c1=="щ") and c2~="" then prep="со" end
            end
            return prep.." "..noun_text,after
        end
        return nil,first
    end
    local pp=preps[w]
    if not pp or w=="before" or w=="after" or w=="of" then return nil,first end
    local phrase,after=located_np(ctx,first+1,last,directed and (pp[3] or pp[2]) or pp[2])
    if phrase then return pp[1] .. " " .. phrase,after end
    return nil,first
end

local function verb(ctx,i,last)
    local t=ctx.t
    if i > last or not vtoken(t[i]) then return end
    local root, tense, aux = t[i].pos.v.root, t[i].pos.v.feature, t[i].aux
    local base = i
    local neg, modal, passive
    i = i + 1
    if i <= last and t[i].word == "not" then neg=true; i=i+1 end
    if i <= last and vtoken(t[i]) then
        local nextv=t[i].pos.v
        if aux == "will" or aux == "do" or modals[aux] or (aux == "be" and nextv.feature == "ing")
                or (aux == "have" and (nextv.feature=="past" or nextv.root == "read"))
                or (aux == "be" and nextv.feature == "past") then
            if modals[aux] then modal = aux end
            if aux == "have" and not modal then tense = "past" end
            passive=aux=="be" and nextv.feature=="past"
            root,base=nextv.root,i
            i=i+1
        end
    end
    if root=="be" and i<=last and vtoken(t[i]) and t[i].pos.v.feature=="past" then
        root,base,passive=t[i].pos.v.root,i,true
        i=i+1
    end
    return {root=root, tense=tense == "ing" and "present" or tense or "present",
        neg=neg, modal=modal, passive=passive, token=t[base]},i
end

local function existential_at(ctx,i,last)
    if i<=last and ctx.t[i] and ctx.t[i].word=="there" then
        local v,after=verb(ctx,i+1,last)
        if v and v.root=="be" then return v,after end
    end
end

local prep_frames = {v_loc={"в","l"}, v_acc={"в","a"}, nad_ins={"над","i"}, za_ins={"за","i"}, na_loc={"на","l"}, na_acc={"на","a"}, ot_gen={"от","g"}}
local function sense(ctx, v, obj, gap, direction)
    local group = lexical(ctx.data,v.token,"v")
    local best,max
    for index,item in ipairs(group) do
        local frame, limit = item.frame:match("^([^%.]+)%.?(.*)$")
        local p=lex.paradigm(ctx.data,item.word,"v")
        local flags=p and p.flags or "----"
        local has_obj=obj or gap
        local score=item.authored and 5 or 0
        if frame=="passive" then score=score+(v.passive and 40 or -60)
        elseif frame=="imperative" then score=score+(v.tense=="imperative" and 20 or -30)
        elseif frame=="motion" then score=score+(direction and 12 or has_obj and -12 or 2)
        elseif frame=="intr" then score=score+(has_obj and -14 or 7)
        elseif frame=="obj" or frame=="dat" or frame=="gen" or frame=="ins" or frame=="toward" or frame=="dobj"
            or prep_frames[frame] then
            score=score+(has_obj and 8 or -5)
        elseif frame=="locative" then score=score+(v.location and 20 or -30)
        elseif frame=="speech" then score=score+15
        elseif frame=="content" then score=score+4
        elseif flags:sub(3,3)=="i" then score=score+(has_obj and -12 or 4)
        elseif flags:sub(3,3)=="t" then score=score+(has_obj and 5 or -3) end
        if limit and limit~="" then score=score+(obj and obj.word==limit and 35 or -40) end
        if (v.tense=="past" or v.tense=="future") and flags:sub(4,4)=="f" then score=score+2 end
        if v.passive and flags:sub(4,4)=="f" then score=score+20
        elseif v.passive and flags:sub(4,4)~="f" then score=score-10
        elseif v.tense=="inf" and flags:sub(4,4)=="f" then score=score+8
        elseif v.tense=="present" and flags:sub(4,4)=="f" then score=score-5 end
        score=score-index*0.001
        if not max or score>max then best,max=item,score end
    end
    local frame=best and best.frame:match("^[^%.]+")
    return best and best.word or v.token.raw, frame or ""
end

local function tail_np(ctx,i,last)
    local t=ctx.t[i]
    if not t or i>last or place_particle(ctx.t,i,last) or t.aux or clause_markers[t.word] then return nil,i end
    if not lexical_head(t) and not articles[t.word] and not possessives[t.word] and not t.pos.a then return nil,i end
    return np(ctx,i,last)
end

local function single(ctx,t)
    if not t then return "" end
    if articles[t.word] then return "" end
    if t.word=="not" then return "не" end
    if title_words[t.word] then return title_words[t.word] end
    if t.word=="hello" then return ctx.formal and "здравствуйте" or "привет" end
    if t.raw=='"' then
        ctx.quote=not ctx.quote
        return ctx.quote and "«" or "»"
    end
    local value=candidate(ctx.data,t,"r") or candidate(ctx.data,t,"n") or candidate(ctx.data,t,"a") or candidate(ctx.data,t,"v")
    if not value and t.raw:match("^%u") then return t.raw end
    return value and value.word or t.raw
end

local function object_case(frame)
    local pf = prep_frames[frame]
    if pf then return pf[2] end
    return frame=="dat" and "d" or frame=="gen" and "g" or frame=="ins" and "i" or "a"
end

local clause
local function subject_relative(ctx, head, i, last, depth)
    local t=ctx.t
    local marker=t[i] and t[i].word
    local explicit=marker=="which" or marker=="who" or marker=="that"
    local start=explicit and i+1 or i
    local reading=vtoken(t[start])
    if not reading or not explicit and reading.feature~="ing" then return nil,i end
    local _,v_end=verb(ctx,start,last)
    if not v_end then return nil,i end
    local stop=v_end
    while stop<=last and not joins[t[stop].word] and t[stop].raw~="," do
        if vtoken(t[stop]) then break end
        stop=stop+1
    end
    local pron=lex.adjective(ctx.data,"который",head.num,head.gender,"n",head.animate)
    return clause(ctx,start,stop-1,depth+1,nil,head,pron),stop
end

local function relative(ctx, head, pos, last, trailing)
    local t=ctx.t
    local marker=clause_markers[t[pos] and t[pos].word]
    local subj,start=np(ctx,pos+(marker and 1 or 0),last)
    if not subj then return end
    local v,after=verb(ctx,start,last)
    if not v then return end
    -- Require a second predicate to find the end. An occupied direct-object
    -- slot or intrinsically intransitive verb is not a zero object relative.
    local obj,nextpos=tail_np(ctx,after,last)
    if obj and vtoken(t[after]) and not articles[t[after].word] then obj,nextpos=nil,after end
    local boundary=obj and nextpos or after
    if trailing then
        if vtoken(t[boundary]) then return end
        boundary=last+1
    elseif not vtoken(t[boundary]) then return end
    local _, frame=sense(ctx,v,obj,not obj,false)
    local _, default_frame=sense(ctx,v,nil,false,false)
    if obj or frame=="intr" or frame=="motion" or head.content and default_frame=="intr" then
        if not head.content then return end
        return "о том, что " .. clause(ctx,pos+(marker and 1 or 0),boundary-1,1),boundary,true
    end
    local pron=lex.adjective(ctx.data,"который",head.num,head.gender,object_case(frame),head.animate)
    return pron .. " " .. clause(ctx,pos+(marker and 1 or 0),boundary-1,1,true),boundary
end

clause = function(ctx, first, last, depth, gap, inherited, inherited_label)
    if first>last then return "" end
    if depth>8 then return table.concat((function()
        local result={}
        for i=first,last do result[#result+1]=ctx.t[i].raw end
        return result
    end)()," ") end
    local t,data=ctx.t,ctx.data
    if not inherited and t[first].word=="if" then
        for j=first+1,last-1 do
            if t[j].raw=="," then
                return "если "..clause(ctx,first+1,j-1,depth+1)..", "..clause(ctx,j+1,last,depth+1)
            end
        end
    end
    local opening, after_opening
    if not inherited then
        opening,after_opening=place(ctx,first,last,false,true)
        if not opening and (t[first].word=="after" or t[first].word=="before" or t[first].word=="that") then
            local front,after=np(ctx,first+1,last)
            local body=after and t[after] and t[after].raw=="," and after+1 or after
            if front and existential_at(ctx,body,last) then
                local preposition=preps[t[first].word]
                if preposition then
                    opening=preposition[1].." "..noun(ctx,front,preposition[2],true)
                    after_opening=after
                else
                    local nominal=candidate(data,front.token,"n")
                    if nominal and nominal.frame=="time" then
                        opening=lex.adjective(data,"тот",front.num,front.gender,"i",front.animate).." "..noun(ctx,front,"i")
                        after_opening=after
                    end
                end
            end
        end
    end
    if opening and t[after_opening] and t[after_opening].raw=="," then after_opening=after_opening+1 end
    local lead=opening and after_opening or first
    local sentence_adverb
    local adv_map={only="только",even="даже",just="просто",also="тоже",perhaps="возможно",probably="вероятно",merely="лишь"}
    if not inherited and adv_map[t[lead].word] and lead<last
        and t[lead].pos.r and (articles[t[lead+1].word] or np(ctx,lead+1,last)) then
        sentence_adverb=adv_map[t[lead].word]; lead=lead+1
    end
    if not inherited and vtoken(t[lead]) and t[lead].pos.v.feature=="past"
        and lead<last and (preps[t[lead+1].word] or t[lead+1].raw==",")
        and not t[lead].pos.n then
        local ptok=t[lead]
        local senses=lexical(data,ptok,"v")
        local pp_form
        local default_subj={num="s",gender="m",person="3"}
        for _,s in ipairs(senses) do
            local vp=lex.paradigm(data,s.word,"v")
            if vp and vp.flags:sub(4,4)=="f" then
                local pp=lex.passive(data,s.word,default_subj)
                if pp and pp~=s.word then pp_form=pp; break end
            end
        end
        if not pp_form then
            local adj=ptok.pos.a and candidate(data,ptok,"a")
            if adj then pp_form=adj.word
            else
                local vs=candidate(data,ptok,"v")
                if vs then pp_form=lex.passive(data,vs.word,default_subj) or vs.word end
            end
        end
        if pp_form then
            local comma_pos
            for j=lead+1,last do
                if t[j].raw=="," then comma_pos=j; break end
            end
            local out={}
            local function put(s) if s and s~="" then out[#out+1]=s end end
            if sentence_adverb then put(sentence_adverb) end
            put(pp_form)
            local pp_end=comma_pos and comma_pos-1 or last
            local j=lead+1
            while j<=pp_end do
                local pw=t[j].word
                if (pw=="with" or pw=="in") and preps[pw] then
                    local pp_np,pp_after=np(ctx,j+1,pp_end)
                    if pp_np then put(noun(ctx,pp_np,"i")); j=pp_after
                    else put(single(ctx,t[j])); j=j+1 end
                elseif preps[pw] then
                    local loc,loc_end=place(ctx,j,pp_end,false)
                    if loc then put(loc); j=loc_end
                    else
                        local pp_np,pp_after=np(ctx,j+1,pp_end)
                        if pp_np then
                            put(preps[pw][1])
                            put(noun(ctx,pp_np,preps[pw][2],true))
                            j=pp_after
                        else put(single(ctx,t[j])); j=j+1 end
                    end
                else put(single(ctx,t[j])); j=j+1 end
            end
            if comma_pos and comma_pos<last then
                put(",")
                put(clause(ctx,comma_pos+1,last,(depth or 0)+1))
            end
            return tokenize.format(out)
        end
    end
    local subject, i=np(ctx,lead,last)
    if subject and not inherited and subject.token and subject.token.word=="that"
        and subject.lemma==subject.token.raw and #subject.mods==0
        and i and i<=last and (vtoken(t[i]) or t[i].aux) then
        subject={lemma="это",num="s",person="3",gender="n",animate="-",mods={},token=t[lead]}
        i=lead+1
    end
    if inherited then subject,i=inherited,first end
    local rel, is_content
    if subject and i and i<last and not vtoken(t[i]) then
        local part,post,content=relative(ctx,subject,i,last)
        if not part then part,post=subject_relative(ctx,subject,i,last,depth or 0) end
        if not part and t[i].word=="where" then
            local w_subj,w_after=np(ctx,i+1,last)
            local w_vs=w_subj and w_after or i+1
            local _,w_ve=verb(ctx,w_vs,last)
            if w_ve then
                local stop=w_ve
                while stop<=last and not joins[t[stop].word] and t[stop].raw~="," do
                    if vtoken(t[stop]) then break end
                    stop=stop+1
                end
                part="где "..clause(ctx,i+1,stop-1,(depth or 0)+1)
                post=stop
            end
        end
        if part then rel,i,is_content=part,post,content end
    end
    local existential, ex_end
    if not inherited then existential,ex_end=existential_at(ctx,lead,last) end
    local ex=existential~=nil
    if ex then subject,i=nil,lead+1 end
    local v,nextpos=verb(ctx,i or lead,last)
    local deferred_pp
    local pre_verb_adverb
    if v and not v.token.aux and v.token.pos.r and nextpos<=last and vtoken(t[nextpos]) then
        local try_v,try_next=verb(ctx,nextpos,last)
        if try_v then pre_verb_adverb=single(ctx,t[i]); v,nextpos=try_v,try_next end
    end
    if subject and not v and not ex and not inherited and i and i<=last then
        if preps[t[i].word] or is_place(t[i].word) or (t[i].raw:match("^%u") and not vtoken(t[i]))
            or (t[i].pos.r and not vtoken(t[i])) then
            local search_start=i+1
            if preps[t[i].word] then
                local pp_obj,pp_end=np(ctx,i+1,last)
                if pp_obj then search_start=pp_end end
            end
            for j=search_start,math.min(last,i+8) do
                local try_v,try_next=verb(ctx,j,last)
                if try_v then deferred_pp=i; v,nextpos=try_v,try_next; break end
            end
        end
    end
    local coord_subject
    if subject and not v and not ex and not inherited and i and i<=last
        and (t[i].word=="and" or t[i].word=="or") then
        local second,second_end=np(ctx,i+1,last)
        if second then
            local try_v,try_next=verb(ctx,second_end,last)
            if try_v then
                coord_subject=second; v,nextpos=try_v,try_next
            end
        end
    end
    local inverted
    if opening and (not v or not subject or t[lead] and t[lead].aux) then
        local candidate_verb, start=verb(ctx,lead,last)
        local group,finish
        if candidate_verb then group,finish=tail_np(ctx,start,last) end
        if group then subject,v,nextpos,inverted=group,candidate_verb,finish,true end
    end
    if not ex and not inherited and ctx.question
        and t[lead] and t[lead].aux=="be" then
        local question_verb, start=verb(ctx,lead,last)
        if question_verb and question_verb.root=="be" then
            local group,finish=np(ctx,start,last)
            local extra
            if group and finish<last and t[finish].word=="and" then extra,finish=np(ctx,finish+1,last) end
            if group and place(ctx,finish,last,false) then
                if extra then
                    inherited_label=noun(ctx,group,"n").." и "..noun(ctx,extra,"n")
                    group.num, group.person="p","3"
                end
                subject,v,nextpos=group,question_verb,finish
            end
        end
    end
    if ex then v,nextpos=existential,ex_end end
    local imperative=false
    if v and subject and not inherited and not opening and i==first+1 and subject.num=="s" and subject.person=="3" and
        not v.token.pos.v.feature and not v.token.aux and vtoken(t[first]) then
        subject=nil; v,nextpos=verb(ctx,first,last); imperative=true
    end
    if not v and not subject and first<=last and vtoken(t[first]) then
        v,nextpos=verb(ctx,first,last); imperative=true
    elseif v and not subject and not ex and not opening then
        imperative=true
    elseif not v and subject and vtoken(t[first]) and first<last
        and #subject.mods==0 and not subject.gen_owner then
        subject=nil
        v,nextpos=verb(ctx,first,last); imperative=true
    end
    if not v then
        local words={}
        if opening then words[#words+1]=opening end
        if subject then words[#words+1]=noun(ctx,subject,"n") end
        local j=subject and i or (opening and lead or first)
        while j<=last do
            local pp=preps[t[j].word]
            if pp or is_place(t[j].word) then
                local loc,loc_end=place(ctx,j,last,false)
                if loc then words[#words+1]=loc; j=loc_end
                elseif pp then
                    local group,following=np(ctx,j+1,last)
                    if group then
                        if pp[1] ~= "" then words[#words+1]=pp[1] end
                        words[#words+1]=noun(ctx,group,pp[2],true)
                        j=following
                    else words[#words+1]=single(ctx,t[j]); j=j+1 end
                else words[#words+1]=single(ctx,t[j]); j=j+1 end
            elseif joins[t[j].word] and j<last then
                words[#words+1]=joins[t[j].word]
                j=j+1
            elseif t[j].raw=="," and j+1<=last and possessives[t[j+1].word] then
                words[#words+1]=","; j=j+1
                local poss_word=possessives[t[j].word]
                if t[j].word=="your" and ctx.formal then poss_word="ваш" end
                if t[j].word=="its" and subject and subject.gender=="f" then poss_word="её" end
                j=j+1
                local abs_head,abs_end=np(ctx,j,last)
                if not abs_head and j<=last and t[j].pos.n then
                    local s=candidate(data,t[j],"n")
                    if s then
                        local par=lex.paradigm(data,s.word,"n")
                        abs_head={lemma=s.word,num="s",person="3",
                            gender=par and par.flags:sub(1,1) or "m",
                            animate=par and par.flags:sub(2,2) or "-",
                            mods={},word=t[j].word,token=t[j]}
                        abs_end=j+1
                    end
                end
                if abs_head then
                    abs_head.possessive=poss_word
                    words[#words+1]=noun(ctx,abs_head,"n")
                    j=abs_end
                    while j<=last do
                        if not t[j] or not t[j].pos then break end
                        if t[j].pos.r and not t[j].pos.a then
                            words[#words+1]=single(ctx,t[j]); j=j+1
                        elseif t[j].pos.a and not is_place(t[j].word) then
                            local adj=candidate(data,t[j],"a")
                            if adj then
                                words[#words+1]=lex.adjective(data,adj.word,abs_head.num,abs_head.gender,"n",abs_head.animate or "-")
                            else words[#words+1]=single(ctx,t[j]) end
                            j=j+1
                            if j<=last and (t[j].word=="with" or t[j].word=="in") then
                                local pp_np,pp_after=np(ctx,j+1,last)
                                if pp_np then words[#words+1]=noun(ctx,pp_np,"i"); j=pp_after end
                            end
                        elseif vtoken(t[j]) and t[j].pos.v.feature=="ing" then
                            local vs=candidate(data,t[j],"v")
                            if vs then
                                words[#words+1]=lex.adjective(data,vs.word,abs_head.num,abs_head.gender,"n",abs_head.animate or "-")
                            else words[#words+1]=single(ctx,t[j]) end
                            j=j+1
                        elseif vtoken(t[j]) and t[j].pos.v.feature=="past" then
                            local adj=t[j].pos.a and candidate(data,t[j],"a")
                            if adj then
                                words[#words+1]=lex.adjective(data,adj.word,abs_head.num,abs_head.gender,"n",abs_head.animate or "-")
                            else
                                local abs_subj={num=abs_head.num,gender=abs_head.gender,person="3"}
                                local senses=lexical(data,t[j],"v")
                                local pp_out
                                for _,s in ipairs(senses) do
                                    local vp=lex.paradigm(data,s.word,"v")
                                    if vp and vp.flags:sub(4,4)=="f" then
                                        local pp=lex.passive(data,s.word,abs_subj)
                                        if pp and pp~=s.word then pp_out=pp; break end
                                    end
                                end
                                if not pp_out then
                                    local vs=candidate(data,t[j],"v")
                                    if vs then pp_out=lex.passive(data,vs.word,abs_subj) end
                                end
                                words[#words+1]=pp_out or single(ctx,t[j])
                            end
                            j=j+1
                            if j<=last and (t[j].word=="with" or t[j].word=="in") then
                                local pp_np,pp_after=np(ctx,j+1,last)
                                if pp_np then words[#words+1]=noun(ctx,pp_np,"i"); j=pp_after end
                            end
                        else break end
                    end
                else words[#words+1]=single(ctx,t[j]); j=j+1 end
            elseif t[j].pos.a and not t[j].pos.r and not is_place(t[j].word) and subject then
                local adj=candidate(data,t[j],"a")
                if adj then
                    local sf=subject or default_subject
                    words[#words+1]=lex.adjective(data,adj.word,sf.num,sf.gender,"n",sf.animate or "-")
                else words[#words+1]=single(ctx,t[j]) end
                j=j+1
                if j<=last and (t[j].word=="with" or t[j].word=="in") then
                    local pp_np,pp_after=np(ctx,j+1,last)
                    if pp_np then words[#words+1]=noun(ctx,pp_np,"i"); j=pp_after end
                end
            else words[#words+1]=single(ctx,t[j]); j=j+1 end
        end
        return tokenize.format(words)
    end
    i=nextpos
    local need_to = v.root=="need" and t[i] and t[i].word=="to" and i+1<=last
        and vtoken(t[i+1]) and not t[i+1].aux
    local seem_to = v.root=="seem" and t[i] and t[i].word=="to" and i+1<=last
        and vtoken(t[i+1]) and not t[i+1].aux
    local copula,possess = v.root=="be",v.root=="have"
    local sentential=t[i] and t[i].word=="that" and i<last and
        (ctx.t[i+1].pos.n or pronouns[ctx.t[i+1].word] or existential_at(ctx,i+1,last))
    local content_start=sentential and i+1
    if not content_start and existential_at(ctx,i,last) then
        for _,entry in ipairs(lexical(data,v.token,"v")) do
            if entry.frame=="content" then content_start=i; break end
        end
    end
    local obj,after
    local language = candidate(data,t[i],"r")
    local speech = false
    if language and language.frame=="language" then
        for _,entry in ipairs(lexical(data,v.token,"v")) do
            if entry.frame=="speech" then speech=true; break end
        end
    end
    local location=place(ctx,i,last,false)
    if not content_start and not speech and not location then obj,after=tail_np(ctx,i,last) end
    if not obj and not content_start and t[i] and t[i].word=="of" then
        obj,after=tail_np(ctx,i+1,last)
    end
    local linking = copula or linking_verbs[v.root]
    if obj and linking and obj.token and obj.token.pos.a and not obj.child then obj=nil end
    if obj and t[i].word=="nothing" and not copula then v.neg=true end
    local directional=false
    v.location=(opening~=nil or place(ctx,i,last,false)~=nil) and subject and subject.animate=="-"
        and not pronouns[subject.token.word]
    for j=i,last do
        if place_particle(t,j,last) and (j==i or not preps[t[j-1].word]) or
            dir_preps[t[j].word] and t[j+1] and
            (lexical_head(t[j+1]) or articles[t[j+1].word]) then
            directional=true; break
        end
    end
    if imperative then v.tense="imperative" end
    local lemma,frame=sense(ctx,v,obj,gap,directional)
    local features=subject or default_subject
    if coord_subject then features={num="p",person="3",gender=features.gender,animate=features.animate} end
    local out={}
    local function put(s) if s and s~="" then out[#out+1]=s end end
    if opening then put(opening) end
    if ex and obj and after then
        local location, finish=place(ctx,after,last,false)
        if location and (finish==last+1 or t[finish].raw=="," or joins[t[finish].word]) then
            put(location); after=finish
        end
    end
    if subject and not inverted then
        put(sentence_adverb)
        if inherited_label then put(inherited_label)
        elseif possess and obj then put("у " .. noun(ctx,subject,"g",true))
        elseif copula and subject.token and subject.token.word=="it" then put("это")
        elseif need_to then put(noun(ctx,subject,"d"))
        else put(noun(ctx,subject,"n")) end
        if coord_subject then put("и"); put(noun(ctx,coord_subject,"n")) end
        if seem_to then put(",") end
        if rel then if not is_content then put(",") end; put(rel); put(",") end
        if deferred_pp then
            if preps[t[deferred_pp].word] then
                local pp_text=place(ctx,deferred_pp,last,false)
                if pp_text then put(pp_text) end
            else
                for j=deferred_pp,nextpos-1 do
                    if vtoken(t[j]) then break end
                    put(single(ctx,t[j]))
                end
            end
        end
    end
    local neg=v.neg or obj and (obj.neg or negative_pronouns[obj.word])
    put(pre_verb_adverb)
    if ex or possess and obj then
        local ex_features=neg and {num="s",gender="n",person="3"} or obj or features
        local copula_word=v.tense=="past" and lex.verb(data,"быть",ex_features,"past")
            or v.tense=="future" and lex.verb(data,"быть",ex_features,"future")
            or neg and "нет" or "есть"
        if neg and v.tense~="present" then put("не") end
        put(copula_word)
    elseif copula and not v.modal then
        if v.neg then put("не") end
        if v.tense~="present" then put(lex.verb(data,"быть",features,v.tense))
        elseif obj and subject and not pronouns[subject.token.word] and subject.word~="this"
            and not obj.token.pos.a then put("—") end
    elseif need_to then
        if neg then put("не") end
        put("нужно")
        if v.tense=="past" then put("было")
        elseif v.tense=="future" then put("будет") end
        local inf_obj,inf_end
        if i+2<=last then inf_obj,inf_end=tail_np(ctx,i+2,last) end
        local inf_dir=false
        for j=inf_obj and inf_end or i+2,math.min(last,i+6) do
            if place_particle(t,j,last) or
                dir_preps[t[j].word] and t[j+1] and
                (lexical_head(t[j+1]) or articles[t[j+1].word]) then
                inf_dir=true; break end
        end
        local inf_word,inf_frame=sense(ctx,{token=t[i+1],tense="inf"},inf_obj,false,inf_dir)
        put(inf_word); i=i+2
        if inf_obj and inf_frame~="intr" and inf_frame~="motion" then
            put(noun(ctx,inf_obj,object_case(inf_frame))); i=inf_end
        end
    elseif seem_to then
        put("кажется,")
        if neg then put("не") end
        local comp_obj,comp_end
        if i+2<=last then comp_obj,comp_end=tail_np(ctx,i+2,last) end
        local comp_dir=false
        for j=comp_obj and comp_end or i+2,math.min(last,i+6) do
            if place_particle(t,j,last) or
                dir_preps[t[j].word] and t[j+1] and
                (lexical_head(t[j+1]) or articles[t[j+1].word]) then
                comp_dir=true; break end
        end
        local comp_lemma,comp_frame=sense(ctx,{token=t[i+1],tense=v.tense},comp_obj,false,comp_dir)
        put(lex.verb(data,comp_lemma,features,v.tense)); i=i+2
        if comp_obj and comp_frame~="intr" and comp_frame~="motion" then
            put(noun(ctx,comp_obj,object_case(comp_frame))); i=comp_end
        end
    else
        if neg then put("не") end
        if v.modal and not v.passive then
            local mw=modals[v.modal]
            if v.modal=="can" then put(lex.verb(data,mw,features,v.tense))
            elseif v.modal=="must" then put(lex.short(data,mw,features) or mw)
            else put(mw) end
        end
        local conjugated = lex.verb(data,lemma,imperative and {num=ctx.formal and "p" or "s",person="2",gender="m"} or features,
            v.modal and "inf" or imperative and "imperative" or v.tense)
        if v.passive and frame ~= "passive" then
            local function modal_word()
                if v.modal=="can" then return lex.verb(data,modals.can,features,v.tense)
                elseif v.modal=="must" then return lex.short(data,modals.must,features) or modals.must
                else return modals[v.modal] end
            end
            local generated = lex.passive(data,lemma,features)
            if generated then
                conjugated=generated
                if v.modal then put(modal_word()); put("быть")
                elseif v.tense~="present" then put(lex.verb(data,"быть",features,v.tense)) end
            elseif v.modal then
                put(modal_word())
            end
        end
        put(conjugated)
    end
    if inverted then
        put(noun(ctx,subject,"n"))
        if i<=last then
            local part,post=subject_relative(ctx,subject,i,last,depth)
            if part then put(","); put(part); i=post end
        end
    end
    if copula and not obj and i<=last then
        local modifier
        if i<last and t[i].pos.r and t[i+1].pos.a and not is_place(t[i].word) then
            modifier=candidate(data,t[i],"r").word; i=i+1
        end
        if t[i].pos.a and not is_place(t[i].word) and (i==last or follows_group(t[i+1]) or t[i+1].pos.r) then
            local pred=candidate(data,t[i],"a").word
            put(modifier)
            put(v.tense=="present" and lex.short(data,pred,features) or
                lex.adjective(data,pred,features.num,features.gender,v.tense=="present" and "n" or "i",features.animate or "-"))
            i=i+1
            while i<=last and (t[i].word=="and" or t[i].word=="or")
                and i+1<=last and t[i+1].pos.a and not is_place(t[i+1].word) do
                put(joins[t[i].word])
                local coord_adj=candidate(data,t[i+1],"a")
                if coord_adj then
                    put(v.tense=="present" and lex.short(data,coord_adj.word,features) or
                        lex.adjective(data,coord_adj.word,features.num,features.gender,
                            v.tense=="present" and "n" or "i",features.animate or "-"))
                else put(single(ctx,t[i+1])) end
                i=i+2
            end
            if i<=last and t[i].word=="to" and i+1<=last and vtoken(t[i+1]) and not t[i+1].aux then
                if modifier=="слишком" then put(","); put("чтобы") end
                put(sense(ctx,{token=t[i+1],tense="inf"},nil,true,false))
                i=i+2
            end
        elseif modifier then i=i-1 end
    elseif obj then
        local indirect
        if frame=="dobj" then
            local second,following=tail_np(ctx,after,last)
            if second then indirect,obj,after=obj,second,following end
        end
        if indirect then put(noun(ctx,indirect,"d")) end
        if frame=="toward" then put("на") end
        if prep_frames[frame] then put(prep_frames[frame][1]) end
        local obj_case=(ex or possess) and (neg and "g" or "n") or copula and "n"
            or negative_pronouns[obj.word] and "g" or object_case(frame)
        put(noun(ctx,obj,obj_case))
        i=after
        if i and i<=last then
            local part, post=subject_relative(ctx,obj,i,last,depth)
            local content
            if not part and i<last and not vtoken(t[i]) then part,post,content=relative(ctx,obj,i,last,true) end
            if not part and t[i].word=="where" then
                local w_subj,w_after=np(ctx,i+1,last)
                local w_vs=w_subj and w_after or i+1
                local _,w_ve=verb(ctx,w_vs,last)
                if w_ve then
                    local stop=w_ve
                    while stop<=last and not joins[t[stop].word] and t[stop].raw~="," do
                        if vtoken(t[stop]) then break end
                        stop=stop+1
                    end
                    part="где "..clause(ctx,i+1,stop-1,(depth or 0)+1)
                    post=stop
                end
            end
            if part then if not content then put(",") end; put(part); i=post end
        end
    end
    if ex and obj and neg then
        while i<last and (t[i].word=="and" or t[i].word=="or") do
            local item,after=tail_np(ctx,i+1,last)
            if not item or after<=last and vtoken(t[after]) then break end
            put(joins[t[i].word]); put(noun(ctx,item,"g")); i=after
        end
    end
    if content_start then put(","); put("что"); put(clause(ctx,content_start,last,depth+1)); i=last+1 end
    while i<=last do
        local w=t[i].word
        local pp=preps[w]
        local linked_subject, linked_verb
        if joins[w] or w=="as" then linked_subject, linked_verb=np(ctx,i+1,last) end
        local compound_join=w=="as" and i<last and (t[i+1].word=="if" or t[i+1].word=="though")
            and joins["as "..t[i+1].word]
        if compound_join then
            if out[#out]~="," then put(",") end
            put(compound_join); put(clause(ctx,i+2,last,depth+1)); break
        elseif w=="as" and linked_subject and linked_verb and vtoken(t[linked_verb]) then
            if out[#out]~="," then put(",") end
            put("когда"); put(clause(ctx,i+1,last,depth+1)); break
        elseif w=="as" and linked_subject then
            put(noun(ctx,linked_subject,"i")); i=linked_verb
        elseif w=="right" and place(ctx,i+1,last,frame=="motion") then
            put("прямо"); i=i+1
        elseif (w=="and" or w=="or") and linked_subject
            and not (linked_subject and linked_verb and vtoken(t[linked_verb])) then
            local tail_case=obj and (copula and "n" or object_case(frame)) or "n"
            put(joins[w]); put(noun(ctx,linked_subject,tail_case)); i=linked_verb or i+1
        elseif joins[w] and (not pp or linked_subject and vtoken(t[linked_verb])) then
            if w~="and" and w~="or" and out[#out]~="," then put(",") end
            put(joins[w])
            local compound_pred=(w=="and" or w=="or") and subject and i+1<=last
                and vtoken(t[i+1]) and not articles[t[i+1].word]
                and not possessives[t[i+1].word] and not pronouns[t[i+1].word]
                and not (t[i+1].raw:match("^%u") and not vtoken(t[i+1]))
            if compound_pred and not (linked_subject and vtoken(t[linked_verb])) then
                put(clause(ctx,i+1,last,depth+1,nil,subject,""))
            else
                put(clause(ctx,i+1,last,depth+1))
            end
            break
        elseif w=="with" and v.passive then
            local wg,wa=tail_np(ctx,i+1,last)
            if wg then put(noun(ctx,wg,"i")); i=wa
            else put(single(ctx,t[i])); i=i+1 end
        elseif pp or is_place(w) then
            local location, location_end=place(ctx,i,last,frame=="motion")
            local group,following=np(ctx,i+1,last)
            if location and not (w=="at" and group and group.word=="home")
                and not (w=="to" and i+1<=last
                    and vtoken(t[i+1]) and not t[i+1].aux) then
                put(location)
                i=location_end
            elseif is_place(w) then
                put(single(ctx,t[i]))
                i=i+1
            elseif w=="before" and vtoken(t[i+1]) and t[i+1].pos.v.feature=="ing" then
                put(",")
                put(joins.before)
                put(sense(ctx,{token=t[i+1],tense="future"},nil,true,false))
                i=i+2
            elseif w=="to" and i+1<=last and vtoken(t[i+1]) and not t[i+1].aux then
                local inf_obj,inf_end
                if i+2<=last then inf_obj,inf_end=tail_np(ctx,i+2,last) end
                local inf_dir=false
                for j=inf_obj and inf_end or i+2,math.min(last,i+6) do
                    if place_particle(t,j,last) or
                        dir_preps[t[j].word] and t[j+1] and
                        (lexical_head(t[j+1]) or articles[t[j+1].word]) then
                        inf_dir=true; break end
                end
                local inf_word,inf_frame=sense(ctx,{token=t[i+1],tense="inf"},inf_obj,false,inf_dir)
                put(inf_word); i=i+2
                if inf_obj and inf_frame~="intr" and inf_frame~="motion" then
                    put(noun(ctx,inf_obj,object_case(inf_frame))); i=inf_end
                end
            elseif group then
                if group.word=="home" and w=="at" then put(bare_place.home.static)
                else
                    put(pp[1])
                    put(noun(ctx,group,pp[3] and frame=="motion" and pp[3] or pp[2],true))
                end
                i=following
            else
                local adv=t[i].pos.r and candidate(data,t[i],"r")
                put(adv and adv.word or pp[1])
                i=i+1
            end
        elseif t[i].raw=="," and i<last and vtoken(t[i+1]) and t[i+1].pos.v.feature=="ing"
            and subject then
            local ving=t[i+1]
            local vsense=candidate(data,ving,"v")
            local gerund=vsense and lex.gerund(data,vsense.word)
            if gerund then
                put(","); i=i+2
                if v and v.neg then put("не") end
                put(gerund)
                while i<=last do
                    if preps[t[i].word] or is_place(t[i].word) then
                        local loc,loc_end=place(ctx,i,last,false)
                        if loc then put(loc); i=loc_end else put(single(ctx,t[i])); i=i+1 end
                    elseif lexical_head(t[i]) or articles[t[i].word] or possessives[t[i].word]
                        or (t[i].pos.a and not t[i].pos.r and lexical_head(t[i+1])) then
                        local gnp,gend=tail_np(ctx,i,last)
                        if gnp then
                            local _,gframe=sense(ctx,{token=ving,tense="present"},gnp,false,false)
                            if prep_frames[gframe] then put(prep_frames[gframe][1]) end
                            if gframe=="toward" then put("на") end
                            put(noun(ctx,gnp,object_case(gframe))); i=gend
                        else put(single(ctx,t[i])); i=i+1 end
                    else put(single(ctx,t[i])); i=i+1 end
                end
                break
            end
            put(","); put(clause(ctx,i+1,last,depth+1,nil,subject,"")); break
        elseif t[i].raw=="," and i+1<last and possessives[t[i+1].word] then
            put(","); i=i+1
            local abs_np, abs_end=np(ctx,i,last)
            if abs_np then
                if t[i].word=="its" and subject and subject.gender=="f" then abs_np.possessive="её" end
                put(noun(ctx,abs_np,"n")); i=abs_end
                while i<=last do
                    if t[i].pos.r and not t[i].pos.a then
                        put(single(ctx,t[i])); i=i+1
                    elseif t[i].pos.a and not is_place(t[i].word) then
                        local adj=candidate(data,t[i],"a")
                        if adj then
                            put(lex.adjective(data,adj.word,abs_np.num,abs_np.gender,"n",abs_np.animate or "-"))
                        else put(single(ctx,t[i])) end
                        i=i+1
                        if i<=last and (t[i].word=="with" or t[i].word=="in") then
                            local pp_np,pp_after=np(ctx,i+1,last)
                            if pp_np then put(noun(ctx,pp_np,"i")); i=pp_after end
                        end
                    elseif vtoken(t[i]) and t[i].pos.v.feature=="ing" then
                        local vs=candidate(data,t[i],"v")
                        if vs then
                            put(lex.adjective(data,vs.word,abs_np.num,abs_np.gender,"n",abs_np.animate or "-"))
                        else put(single(ctx,t[i])) end
                        i=i+1
                    elseif vtoken(t[i]) and t[i].pos.v.feature=="past" then
                        local abs_subj={num=abs_np.num,gender=abs_np.gender,person="3"}
                        local senses=lexical(data,t[i],"v")
                        local pp_out
                        for _,s in ipairs(senses) do
                            local p=lex.paradigm(data,s.word,"v")
                            if p and p.flags:sub(4,4)=="f" then
                                local pp=lex.passive(data,s.word,abs_subj)
                                if pp and pp~=s.word then pp_out=pp; break end
                            end
                        end
                        if not pp_out then
                            local adj=candidate(data,t[i],"a")
                            if adj then
                                pp_out=lex.adjective(data,adj.word,abs_np.num,abs_np.gender,"n",abs_np.animate or "-")
                            end
                        end
                        if not pp_out then
                            for _,s in ipairs(senses) do
                                local pp=lex.passive(data,s.word,abs_subj)
                                if pp and pp~=s.word then pp_out=pp; break end
                            end
                        end
                        put(pp_out or single(ctx,t[i]))
                        i=i+1
                        if i<=last and (t[i].word=="with" or t[i].word=="in") then
                            local pp_np,pp_after=np(ctx,i+1,last)
                            if pp_np then put(noun(ctx,pp_np,"i")); i=pp_after end
                        end
                    else break end
                end
            else put(single(ctx,t[i])); i=i+1 end
        elseif t[i].pos.a and not t[i].pos.r and not is_place(t[i].word) and subject then
            local adj=candidate(data,t[i],"a")
            if adj then
                if t[i].pos.a.feature=="comp" then put("более") end
                local adj_case=linking and "i" or "n"
                put(lex.adjective(data,adj.word,features.num,features.gender,adj_case,features.animate or "-"))
            else put(single(ctx,t[i])) end
            i=i+1
            if linking then
                while i<=last and (t[i].word=="and" or t[i].word=="or")
                    and i+1<=last and t[i+1].pos.a and not is_place(t[i+1].word) do
                    put(joins[t[i].word])
                    local coord_adj=candidate(data,t[i+1],"a")
                    if coord_adj then
                        if t[i+1].pos.a and t[i+1].pos.a.feature=="comp" then put("более") end
                        put(lex.adjective(data,coord_adj.word,features.num,features.gender,"i",features.animate or "-"))
                    else put(single(ctx,t[i+1])) end
                    i=i+2
                end
            end
        else put(single(ctx,t[i])); i=i+1 end
    end
    return tokenize.format(out)
end

function M.sentence(data, words, options, question)
    local ctx={data=data,t=analyse_words(data,words),formal=options.formal,question=question}
    local text
    if options.kind=="heading" or options.kind=="label" then
        local location,after=place(ctx,1,#ctx.t,false,true)
        if location and after==#ctx.t+1 then text=location
        else
            local group,nextpos=np(ctx,1,#ctx.t)
            if group and nextpos==#ctx.t+1 then text=noun(ctx,group,"n") end
            if group and nextpos==#ctx.t then
                local head,finish=np(ctx,nextpos,#ctx.t)
                if head and finish==#ctx.t+1 then text=noun(ctx,head,"n").." "..noun(ctx,group,"g") end
            end
        end
    end
    text=text or clause(ctx,1,#ctx.t,0)
    return text,ctx.t
end

return M
