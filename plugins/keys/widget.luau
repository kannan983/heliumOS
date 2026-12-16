-- Bar button that opens the keybinding list
barWidget.setGlyph("keyboard")
barWidget.setTooltip("Keybindings (Super+K)")

function onClick()
  noctalia.togglePanel("helium/keys:panel")
end
