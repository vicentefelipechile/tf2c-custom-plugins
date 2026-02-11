#include <sourcemod>
#include <sdktools>
#include <morecolors>

#pragma semicolon 1
#pragma newdecls required

#define PLUGIN_VERSION "1.0"

public Plugin myinfo =
{
    name        = "Set Health & Add Health",
    author      = "Antigravity",
    description = "Allows admins to set or add health to players.",
    version     = PLUGIN_VERSION,
    url         = ""
};

public void OnPluginStart()
{
    LoadTranslations("common.phrases");

    RegAdminCmd("sm_sethealth", Command_SetHealth, ADMFLAG_SLAY, "Sets a player's health. Usage: sm_sethealth <#userid|name> <amount> or sm_sethealth <amount> (for self)");
    RegAdminCmd("sm_setvida", Command_SetHealth, ADMFLAG_SLAY, "Alias for sm_sethealth");

    RegAdminCmd("sm_addhealth", Command_AddHealth, ADMFLAG_SLAY, "Adds health to a player. Usage: sm_addhealth <#userid|name> <amount> or sm_addhealth <amount> (for self)");
    RegAdminCmd("sm_addvida", Command_AddHealth, ADMFLAG_SLAY, "Alias for sm_addhealth");
}

public Action Command_SetHealth(int client, int args)
{
    if (args < 1)
    {
        CReplyToCommand(client, "{orange}[SetHealth] {default}Usage: !sethealth <target> <amount> OR !sethealth <amount>");
        return Plugin_Handled;
    }

    char arg1[32];
    GetCmdArg(1, arg1, sizeof(arg1));

    int  amount;
    int  target_count;
    int  target_list[MAXPLAYERS];
    char target_name[MAX_TARGET_LENGTH];
    bool tn_is_ml;

    // Check if first argument is a number (implies self-target)
    if (args == 1 && StringToIntEx(arg1, amount) > 0)
    {
        // Self-target
        if (client == 0)
        {
            CReplyToCommand(client, "{red}[SetHealth] {default}Console must specify a target.");
            return Plugin_Handled;
        }

        SetPlayerHealth(client, amount);
        CReplyToCommand(client, "{green}[SetHealth] {default}You set your health to {lightgreen}%d{default}.", amount);
        return Plugin_Handled;
    }

    // Two arguments or first arg is not just a number (Target + Amount)
    if (args < 2)
    {
        CReplyToCommand(client, "{orange}[SetHealth] {default}Usage: !sethealth <target> <amount>");
        return Plugin_Handled;
    }

    char arg2[32];
    GetCmdArg(2, arg2, sizeof(arg2));
    amount = StringToInt(arg2);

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

    for (int i = 0; i < target_count; i++)
    {
        int target = target_list[i];
        SetPlayerHealth(target, amount);
        LogAction(client, target, "\"%L\" set health of \"%L\" to %d", client, target, amount);
    }

    if (tn_is_ml)
    {
        CShowActivity2(client, "{green}[SetHealth] {default}", "Set health of {lightgreen}%t{default} to {lightgreen}%d{default}.", target_name, amount);
    }
    else
    {
        CShowActivity2(client, "{green}[SetHealth] {default}", "Set health of {lightgreen}%s{default} to {lightgreen}%d{default}.", target_name, amount);
    }

    return Plugin_Handled;
}

public Action Command_AddHealth(int client, int args)
{
    if (args < 1)
    {
        CReplyToCommand(client, "{orange}[AddHealth] {default}Usage: !addhealth <target> <amount> OR !addhealth <amount>");
        return Plugin_Handled;
    }

    char arg1[32];
    GetCmdArg(1, arg1, sizeof(arg1));

    int  amount;
    int  target_count;
    int  target_list[MAXPLAYERS];
    char target_name[MAX_TARGET_LENGTH];
    bool tn_is_ml;

    // Check if first argument is a number (implies self-target)
    if (args == 1 && StringToIntEx(arg1, amount) > 0)
    {
        if (client == 0)
        {
            CReplyToCommand(client, "{red}[AddHealth] {default}Console must specify a target.");
            return Plugin_Handled;
        }

        AddPlayerHealth(client, amount);
        CReplyToCommand(client, "{green}[AddHealth] {default}You added {lightgreen}%d{default} health to yourself.", amount);
        return Plugin_Handled;
    }

    if (args < 2)
    {
        CReplyToCommand(client, "{orange}[AddHealth] {default}Usage: !addhealth <target> <amount>");
        return Plugin_Handled;
    }

    char arg2[32];
    GetCmdArg(2, arg2, sizeof(arg2));
    amount = StringToInt(arg2);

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

    for (int i = 0; i < target_count; i++)
    {
        int target = target_list[i];
        AddPlayerHealth(target, amount);
        LogAction(client, target, "\"%L\" added %d health to \"%L\"", client, amount, target);
    }

    if (tn_is_ml)
    {
        CShowActivity2(client, "{green}[AddHealth] {default}", "Added {lightgreen}%d{default} health to {lightgreen}%t{default}.", amount, target_name);
    }
    else
    {
        CShowActivity2(client, "{green}[AddHealth] {default}", "Added {lightgreen}%d{default} health to {lightgreen}%s{default}.", amount, target_name);
    }

    return Plugin_Handled;
}

void SetPlayerHealth(int client, int amount)
{
    if (amount <= 0) amount = 1;    // Prevent insta-kill if 0, though maybe user wants 0? usually 0 is invalid for maxhealth logic.

    // If setting health higher than current max, increase max health first
    int currentMax = GetEntProp(client, Prop_Data, "m_iMaxHealth");
    if (amount > currentMax)
    {
        SetEntProp(client, Prop_Data, "m_iMaxHealth", amount);
    }

    SetEntityHealth(client, amount);
}

void AddPlayerHealth(int client, int amount)
{
    int currentHealth = GetClientHealth(client);
    int newHealth     = currentHealth + amount;

    SetPlayerHealth(client, newHealth);
}
