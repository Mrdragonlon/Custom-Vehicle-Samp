// Example filterscript: bundled Qinghai Yao dance IFP.
//
// Install:
//   1. Copy models/cvs_qinghaiyao.ifp to the server's models/ folder.
//   2. Copy this .amx to filterscripts/ and add "cvs_qinghaiyao" to filterscripts in server.cfg.
//   3. Make sure the CVS plugin and the main gamemode (CVS_Start / CVS_LoadModels) are loaded.
//
// Usage: /qhy               -> yourself
//        /qhy <playerid>    -> another player
//        /qinghaiyao ...    -> alias
//
// The command only calls the stock ApplyAnimation("PED", "IDLE_HBHB").
// Clients without vehskin.asi therefore see the original stock animation;
// plugin clients replace it with cvs_qinghaiyao.ifp locally.

#include <a_samp>
#include "cvs"

public OnFilterScriptInit()
{
    new id = CVS_AddPlayerAnim(CVS_QHY_IFP, CVS_QHY_GROUP, CVS_QHY_ANIM);
    if (id > 0)
        printf("[CVS qhy] registered custom Qinghai Yao IFP %s on %s/%s (id=%d)",
               CVS_QHY_IFP, CVS_QHY_GROUP, CVS_QHY_ANIM, id);
    else
        printf("[CVS qhy] failed to register %s (missing models/%s?)",
               CVS_QHY_IFP, CVS_QHY_IFP);
    return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    new isQhy = (strcmp(cmdtext, "/qhy", true, 4) == 0 || strcmp(cmdtext, "/qinghaiyao", true, 11) == 0);
    if (!isQhy) return 0;

    new target = playerid;
    new i = 1;
    while (cmdtext[i] != '\0' && cmdtext[i] != ' ') i++;
    while (cmdtext[i] == ' ') i++;
    if (cmdtext[i] != '\0') target = strval(cmdtext[i]);

    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target))
    {
        SendClientMessage(playerid, 0xFF4444FF, "[CVS qhy] Invalid player id.");
        return 1;
    }

    // Stock SA-MP animation = fallback for clients without the plugin.
    // Plugin clients override PED/IDLE_HBHB with cvs_qinghaiyao.ifp.
    ApplyAnimation(target, CVS_QHY_GROUP, CVS_QHY_ANIM, 4.0, 1, 0, 0, 0, 0, 1);
    SendClientMessage(target, 0x66CCFFFF, "[CVS qhy] Started Qinghai Yao dance (stock PED/IDLE_HBHB for clients without vehskin.asi).");
    if (target != playerid)
    {
        new msg[128], tname[MAX_PLAYER_NAME];
        GetPlayerName(target, tname, sizeof(tname));
        format(msg, sizeof(msg), "[CVS qhy] Made %s (id %d) dance Qinghai Yao.", tname, target);
        SendClientMessage(playerid, 0x66CCFFFF, msg);
    }
    return 1;
}
