#include <sourcemod>
#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "1.0"

ConVar g_cvDelay;

public Plugin myinfo =
{
    name        = "Civilian Boss",
    author      = "Antigravity",
    description = "Turns a player into a giant Civilian with 5000 HP",
    version     = PLUGIN_VERSION,
    url         = ""
};

public void OnPluginStart()
{
    g_cvDelay = CreateConVar("sm_civilianboss_delay", "5.0", "Delay in seconds before turning the player into a Civilian Boss.", FCVAR_NOTIFY);

    RegAdminCmd("sm_civilianboss", Command_CivilianBoss, ADMFLAG_SLAY, "Turns a target player into a giant Civilian after a delay.");

    LoadTranslations("common.phrases");
}

public Action Command_CivilianBoss(int client, int args)
{
    if (args < 1)
    {
        ReplyToCommand(client, "[SM] Usage: sm_civilianboss <target>");
        return Plugin_Handled;
    }

    char arg1[32];
    GetCmdArg(1, arg1, sizeof(arg1));

    char target_name[MAX_TARGET_LENGTH];
    int  target_list[MAXPLAYERS], target_count;
    bool tn_is_ml;

    if ((target_count = ProcessTargetString(
             arg1,
             client,
             target_list,
             MAXPLAYERS,
             COMMAND_FILTER_ALIVE,
             target_name,
             sizeof(target_name),
             tn_is_ml))
        <= 0)
    {
        ReplyToTargetError(client, target_count);
        return Plugin_Handled;
    }

    float delay = g_cvDelay.FloatValue;

    for (int i = 0; i < target_count; i++)
    {
        int target = target_list[i];
        if (IsClientInGame(target))
        {
            DataPack pack = new DataPack();
            pack.WriteCell(GetClientUserId(target));
            CreateTimer(delay, Timer_MakeCivilianBoss, pack);
            ShowActivity2(client, "[CivilianBoss] ", "Preparing to turn %N into a Civilian Boss in %.1f seconds!", target, delay);
        }
    }

    return Plugin_Handled;
}

public Action Timer_MakeCivilianBoss(Handle timer, DataPack pack)
{
    pack.Reset();
    int userid = pack.ReadCell();
    delete pack;

    int client = GetClientOfUserId(userid);
    if (client > 0 && IsClientInGame(client) && IsPlayerAlive(client))
    {
        // Change class to Civilian
        SetEntProp(client, Prop_Send, "m_iClass", 10);
        SetEntProp(client, Prop_Send, "m_iDesiredPlayerClass", 10);

        // Regenerate to apply class changes and loadout, assuming TF2_RegeneratePlayer handles this
        // If TF2C specific regen is needed, it might be TF2C_RegeneratePlayer, but standard is TF2_RegeneratePlayer
        // TF2_RegeneratePlayer(client);

        // Set Health to 5000
        int maxHealth = 5000;
        SetEntProp(client, Prop_Data, "m_iMaxHealth", maxHealth);
        SetEntityHealth(client, maxHealth);

        // Make Giant (Scale 1.75 is a common "Mini-Boss" size, 2.0+ is larger)
        SetEntPropFloat(client, Prop_Send, "m_flModelScale", 1.75);

        // Force model update (sometimes needed)
        // SetEntProp(client, Prop_Send, "m_bForcedSkin", 1);

        PrintToChat(client, "[CivilianBoss] You have become the Civilian Boss!");
        PrintToChatAll("[CivilianBoss] %N has become the Civilian Boss!", client);
    }

    return Plugin_Stop;
}
