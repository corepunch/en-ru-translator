local engine = require "en_ru.engine"
local locale = require("en_ru.adventure").new()
local options = {lexicon = engine.load()}
local count = 0
local function check(en, ru)
    local got = engine.translate(en, options)
    assert(got == ru, ("%s\n  want %s\n  got  %s"):format(en, ru, got))
    count = count + 1
end

-- New prepositions: beneath, upon, along, among, around, against, within, onto.
check("The floor creaks beneath your feet.", "Пол скрипит под твоими ногами.")
check("The sword lies upon the table.", "Меч лежит на столе.")
check("He walked along the corridor.", "Он гулял вдоль коридора.")

-- "like" conjunction for similes (interactive fiction description staple).
check("Sawdust covers the floor like a golden blanket.",
    "Опилки покрывают пол, как золотое одеяло.")

-- "as if" compound conjunction.
assert(engine.translate("She stopped, as if someone called.", options)
    :find("как будто", 1, true), "as-if compound")

-- Indefinite pronouns.
check("Everyone is here.", "Все здесь.")
check("Someone left.", "Кто-то ушёл.")

-- "until" as preposition (not conjunction) before a noun.
check("They waited until dawn.", "Они ждали до рассвета.")

-- Post-nominal prepositional phrase before verb.
assert(engine.translate("A clock on the wall ticks softly.", options)
    :find("на стене", 1, true), "PP between subject and verb")

-- Authored verbs override wrong bulk-lexicon primaries.
check("The enormous workbench towers above you.",
    "Гигантский верстак возвышается над тобой.")
check("Scratches cover the walls.", "Царапины покрывают стены.")
check("Moonlight streams through the window.", "Лунный свет течёт через окно.")
check("Stairs lead back down.", "Лестница ведёт обратно вниз.")

-- NP ambiguity: noun+verb preferred over adj+noun when inflected verb follows.
assert(engine.translate("Golden light creeps at the eastern horizon.", options)
    :find("свет", 1, true), "light is noun, not adjective")

-- Adjective paradigm agreement in number.
check("Broken toys lie beneath the snow.", "Сломанные игрушки лежат под снегом.")

-- Document-prose scene vocabulary and grammar combined.
check("The paper workshop trembles in the open book.",
    "Бумажная мастерская дрожит в открытой книге.")

-- V-ing adjective agreement (participle paradigms).
check("Burning candles line the walls.", "Горящие свечи выстилают стены.")
check("Dripping water echoes in the darkness.", "Капающая вода отдаётся в темноте.")

-- Proper noun transliteration at sentence start.
assert(engine.translate("Ashworth sits here.", options)
    :find("Ашуорт", 1, true), "proper noun transliterated at position 1")

-- Compound noun fallback (N + N → genitive modifier).
assert(engine.translate("A key hook hangs near the door.", options)
    :find("крючок", 1, true), "compound N+N becomes genitive")

-- Passive voice with perfective short participles.
check("The door is locked.", "Дверь заперта.")
check("A note is pinned to the wall.", "Записка приколота к стене.")
check("The room was filled with smoke.", "Комната была наполнена дымом.")
check("The ground is covered with snow.", "Земля покрыта снегом.")

-- Plural-only noun overrides: verb agrees in number.
check("Curtains hang motionless.", "Занавески висят неподвижно.")
check("Papers are scattered everywhere.", "Бумаги разбросаны повсюду.")

-- Subject-relative clauses (who/that + verb).
assert(engine.translate("The man who lives here sits by the fire.", options)
    :find("который живёт", 1, true), "who-relative clause")
assert(engine.translate("A door that leads north opens slowly.", options)
    :find("которая ведёт", 1, true), "that-relative clause")

-- Where-relative clauses.
assert(engine.translate("The place where he died was dark.", options)
    :find("где он", 1, true), "where-relative clause")

-- Linking verb adjective complement.
assert(engine.translate("She looked pale.", options)
    :find("бледн", 1, true), "linking verb + adjective")

-- Coordinated NP subject before verb.
check("Papers and broken glass cover the floor.",
    "Бумаги и сломанное стекло покрывают пол.")

-- "as" temporal conjunction (not "as if", not "as a NP").
assert(engine.translate("The gaslight flickers as you enter.", options)
    :find("когда ты входишь", 1, true), "as temporal conjunction")

-- Comma-clause possessive adjective agreement.
assert(engine.translate("A cabinet stands here, its door slightly ajar.", options)
    :find("приоткрытая", 1, true), "comma-clause adj agrees with possessive NP")

-- NP past participle prefers adjective entry over imperfective passive.
check("A box, its lid closed.", "Ящик, его крышка закрытая.")

-- "beyond" as sentence-final adverb (not bare preposition).
assert(engine.translate("The road stretches beyond.", options)
    :find("дальше", 1, true), "beyond as adverb at end of clause")

-- Pre-verb adverb does not steal verb slot.
assert(engine.translate("She still stands here.", options)
    :find("стоит", 1, true), "adverb before verb")

-- "its" gender agrees with feminine subject.
assert(engine.translate("A door stands here, its handle broken.", options)
    :find("её", 1, true), "its → её for feminine subject")

-- Coordinated predicate adjectives after linking verb.
assert(engine.translate("The air is dusty and still.", options)
    :find("неподвижный", 1, true), "adjective coordination after copula")

-- "most" as determiner with genitive noun.
assert(engine.translate("Most doors hang open.", options)
    :find("Большинство", 1, true), "most as determiner")

-- "most" as superlative marker.
assert(engine.translate("The most dangerous path.", options)
    :find("амая", 1, true), "most as superlative")

-- Perfective passive in NP participle.
assert(engine.translate("A note pinned to the wall.", options)
    :find("приколот", 1, true), "NP participle uses perfective passive")

-- Multi-word possessive: title + proper noun + 's.
assert(engine.translate("Grandfather Tolliver's workshop.", options)
    :find("дедушки", 1, true), "title+name possessive: title in genitive")
assert(engine.translate("Grandfather Tolliver's workshop.", options)
    :find("Толливера", 1, true), "title+name possessive: name in genitive")

-- Perfective infinitive after "to" complement.
assert(engine.translate("He tries to open the door.", options)
    :find("открыть", 1, true), "to-infinitive prefers perfective")

-- Participial phrase as modifier at clause start.
assert(engine.translate("Filled with smoke, the room feels oppressive.", options)
    :find("аполнен", 1, true), "participial phrase: filled with")
assert(engine.translate("Covered in dust.", options)
    :find("окрыт", 1, true), "participial phrase: covered in")

-- "with" after past participle becomes instrumental without preposition.
assert(not engine.translate("A surface cluttered with tools.", options)
    :find(" с ", 1, true), "with after participle uses bare instrumental")

-- "it" with copula becomes "это", not "оно".
check("It is not a real streetlamp.", "Это не настоящий уличный фонарь.")

-- "that" as demonstrative pronoun before verb.
assert(engine.translate("That was a mistake.", options)
    :find("Это", 1, true), "that as demonstrative pronoun")

-- Sentence-initial adverb before subject NP.
assert(engine.translate("Only the detective knows.", options)
    :find("Только", 1, true), "only as sentence adverb")

-- Hyphenated compound adjective from verb participle.
assert(engine.translate("A blood-stained knife lies here.", options)
    :find("апятнанн", 1, true), "compound adj from verb passive participle")

-- Title abbreviation translation (Dr., Mr., Mrs., etc.)
check("Dr. Moriarty enters the room.", "Доктор Мориарти входит в комнату.")
assert(engine.translate("Mr. Hudson was here.", options)
    :find("Мистер", 1, true), "Mr. → мистер")
assert(engine.translate("Mrs. Hudson opens the door.", options)
    :find("Миссис", 1, true), "Mrs. → миссис")

-- "need to" becomes dative + нужно + infinitive.
check("You need to find the key.", "Тебе нужно найти ключ.")
assert(engine.translate("She needs to leave.", options)
    :find("нужно уйти", 1, true), "need to: 3rd person dative + infinitive")
assert(engine.translate("He needed to open the door.", options)
    :find("нужно было", 1, true), "need to: past tense uses было")

-- "seem to" becomes parenthetical кажется with conjugated complement.
assert(engine.translate("She seems to know.", options)
    :find("кажется,", 1, true), "seem to: parenthetical кажется")

-- Linking verb adjective uses instrumental case (not nominative).
assert(engine.translate("The air grows colder.", options)
    :find("холодным", 1, true), "linking verb: comparative adj in instrumental")
assert(engine.translate("The room becomes dark.", options)
    :find("тёмной", 1, true), "linking verb: adj in instrumental")

-- Adventure adapter headings.
local function heading(en, ru)
    local got = locale.heading(en)
    assert(got == ru, ("heading %s\n  want %s\n  got  %s"):format(en, ru, got))
    count = count + 1
end
heading("Workshop Floor", "Пол мастерской")
heading("Snowy Alley", "Заснеженный переулок")
heading("Sanitarium Gate", "Ворота санатория")

print(count .. " book-prose and heading assertions passed")
