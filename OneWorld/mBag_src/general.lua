local general = {}

function general.parseStringInWords(data)
    local words = {}
    for word in data.pString:gmatch(data.rStr) do
        table.insert(words, word)
    end
    return words
end

return general
