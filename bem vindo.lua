

UI.Separator()




warn("Bem-Vindo Lancelltoh")
zzf = modules.game_bot.contentsPanel
zzf:setImageSource("/imagens/alarme")

modules.game_textmessage.displayStatusMessage('Lancelloth')


modules.game_interface.addMenuHook("category", tr("@Lancelloth"),

  function()
  end,
  function(menuPosition, lookThing, useThing, creatureThing)
    if creatureThing and creatureThing == player then
      return true
    end
    return false
  end
)