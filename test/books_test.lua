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
    "Опилка покрывает пол, как золотое одеяло.")

-- "as if" compound conjunction.
assert(engine.translate("She stopped, as if someone called.", options)
    :find("как будто", 1, true), "as-if compound")

-- Indefinite pronouns.
check("Everyone is here.", "Все здесь.")
check("Someone left.", "Кто-то уходил.")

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
