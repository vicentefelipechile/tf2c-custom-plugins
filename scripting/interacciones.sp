#pragma semicolon 1

#include <sourcemod>
#include <sdktools>
#include <morecolors>

#define PLUGIN_VERSION "1.0.0"

public Plugin myinfo =
{
    name        = "[TF2] Interacciones",
    author      = "Antigravity",
    description = "Interacciones divertidas entre jugadores",
    version     = PLUGIN_VERSION,
    url         = ""
};

// Interaction Constants
#define ACTION_HUG        0
#define ACTION_KISS       1
#define ACTION_WHIP       2
#define ACTION_BURN       3
#define ACTION_DOX        4
#define ACTION_DISCONNECT 5

#define SOUND_HUG         "vo/pyro_cheers01.mp3"
#define SOUND_KISS        "vo/scout_specialcompleted02.mp3"    // Replacing fictional kiss sound with a cheer
#define SOUND_WHIP        "weapons/cbar_hit1.wav"
#define SOUND_BURN        "ambient/fire/fire_med_loop1.wav"
#define SOUND_DOX         "vo/spy_laugh01.mp3"
#define SOUND_DISCONNECT  "buttons/button15.wav"

char g_sActionNames[6][] = {
    "Abrazar",
    "Besar",
    "Latigar",
    "Quemar",
    "Doxear (IP falsa)",
    "Desconectar (Fake)"
};

char g_sActionDesc[6][] = {
    "Abraza a alguien para mostrar afecto.",
    "Besa a un jugador (con respeto).",
    "Dale un latigazo a alguien.",
    "Prende fuego a alguien (metaforicamente).",
    "Muestra una IP falsa en el chat.",
    "Muestra un mensaje falso de desconexion."
};

public void OnPluginStart()
{
    RegConsoleCmd("sm_interacciones", Command_Interacciones, "Abre el menu de interacciones");
}

public void OnMapStart()
{
    PrecacheSound(SOUND_HUG);
    PrecacheSound(SOUND_KISS);
    PrecacheSound(SOUND_WHIP);
    PrecacheSound(SOUND_BURN);
    PrecacheSound(SOUND_DOX);
    PrecacheSound(SOUND_DISCONNECT);
}

public Action Command_Interacciones(int client, int args)
{
    if (client == 0)
    {
        ReplyToCommand(client, "[SM] Este comando solo puede ser usado dentro del juego.");
        return Plugin_Handled;
    }

    Menu menu = new Menu(Handler_MainMenu);
    menu.SetTitle("Selecciona una interaccion:");

    for (int i = 0; i < 6; i++)
    {
        char sInfo[4];
        IntToString(i, sInfo, sizeof(sInfo));
        menu.AddItem(sInfo, g_sActionNames[i]);
    }

    menu.Display(client, MENU_TIME_FOREVER);
    return Plugin_Handled;
}

public int Handler_MainMenu(Menu menu, MenuAction action, int param1, int param2)
{
    if (action == MenuAction_Select)
    {
        int  client = param1;
        char sInfo[4];
        menu.GetItem(param2, sInfo, sizeof(sInfo));
        int interactionType = StringToInt(sInfo);

        // Show definition/confirmation or go straight to player select?
        // User asked: "cuando presione una interaccion, se le llevara a un panel donde se mostraran todos los jugadores a seleccionar con la accion y la descripcion de para que sirve la interaccion."
        ShowPlayerSelectMenu(client, interactionType);
    }
    else if (action == MenuAction_End)
    {
        delete menu;
    }
    return 0;
}

void ShowPlayerSelectMenu(int client, int interactionType)
{
    Menu menu = new Menu(Handler_PlayerSelect);

    char sTitle[128];
    Format(sTitle, sizeof(sTitle), "%s\n%s", g_sActionNames[interactionType], g_sActionDesc[interactionType]);
    menu.SetTitle(sTitle);

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && !IsFakeClient(i) && i != client)
        {
            char sUserId[16];
            char sName[MAX_NAME_LENGTH];
            GetClientName(i, sName, sizeof(sName));

            // Format: "INTERACTION_USERID"
            Format(sUserId, sizeof(sUserId), "%d_%d", interactionType, GetClientUserId(i));

            menu.AddItem(sUserId, sName);
        }
    }

    if (menu.ItemCount == 0)
    {
        CPrintToChat(client, "{red}[SM] No hay otros jugadores disponibles.");
        delete menu;
    }
    else
    {
        menu.Display(client, MENU_TIME_FOREVER);
    }
}

public int Handler_PlayerSelect(Menu menu, MenuAction action, int param1, int param2)
{
    if (action == MenuAction_Select)
    {
        int  client = param1;
        char sInfo[16];
        menu.GetItem(param2, sInfo, sizeof(sInfo));

        char sParts[2][8];
        ExplodeString(sInfo, "_", sParts, 2, 8);

        int interaction  = StringToInt(sParts[0]);
        int targetUserId = StringToInt(sParts[1]);
        int target       = GetClientOfUserId(targetUserId);

        if (target > 0 && IsClientInGame(target))
        {
            PerformInteraction(client, target, interaction);
        }
        else
        {
            CPrintToChat(client, "{red}[SM] El jugador ya no esta disponible.");
        }
    }
    else if (action == MenuAction_End)
    {
        delete menu;
    }
    return 0;
}

void PerformInteraction(int client, int target, int interaction)
{
    char sName[MAX_NAME_LENGTH];
    char sTargetName[MAX_NAME_LENGTH];
    GetClientName(client, sName, sizeof(sName));
    GetClientName(target, sTargetName, sizeof(sTargetName));

    switch (interaction)
    {
        case ACTION_HUG:
        {
            CPrintToChatAll("{green}%s {default}ha abrazado a {green}%s{default}!", sName, sTargetName);
            EmitSoundToAll(SOUND_HUG, target);
        }
        case ACTION_KISS:
        {
            CPrintToChatAll("{pink}%s {default}ha besado apasionadamente a {pink}%s{default}!", sName, sTargetName);
            EmitSoundToAll(SOUND_KISS, target);
        }
        case ACTION_WHIP:
        {
            CPrintToChatAll("{red}%s {default}ha latigado a {red}%s{default}! Ouch!", sName, sTargetName);
            EmitSoundToAll(SOUND_WHIP, target);
        }
        case ACTION_BURN:
        {
            CPrintToChatAll("{orange}%s {default}le ha prendido fuego a {orange}%s{default}!", sName, sTargetName);
            EmitSoundToAll(SOUND_BURN, target);
        }
        case ACTION_DOX:
        {
            // Generate fake IP
            int ip1 = GetRandomInt(1, 255);
            int ip2 = GetRandomInt(0, 255);
            int ip3 = GetRandomInt(0, 255);
            int ip4 = GetRandomInt(0, 255);
            CPrintToChatAll("{red}%s {default}ha doxeado a {red}%s{default}: {grey}%d.%d.%d.%d{default}", sName, sTargetName, ip1, ip2, ip3, ip4);
            EmitSoundToAll(SOUND_DOX, target);
        }
        case ACTION_DISCONNECT:
        {
            CPrintToChatAll("Player %s left the game (Disconnect by user).", sTargetName);
            // Maybe play a custom sound or just the standard disconnect sound if possible, but we are using a button sound as placeholder or specific sound.
            // Actually, let's make it look like a real disconnect message if possible, but distinct enough.
            EmitSoundToAll(SOUND_DISCONNECT, target);
        }
    }
}
