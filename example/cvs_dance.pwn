// Example filterscript: bundled custom dance IFP.
//
// Install:
//   1. Copy models/cvs_dance.ifp to the server's models/ folder.
//   2. Copy this .amx to filterscripts/ and add "cvs_dance" to filterscripts in server.cfg.
//   3. Make sure the CVS plugin and the main gamemode (CVS_Start / CVS_LoadModels) are loaded.
//
// Usage: /dance            -> yourself
//        /dance <playerid> -> another player
//        /cvsdance ...     -> alias
//
// The command only calls the stock ApplyAnimation("PED", "TAP_HAND").
// Clients without vehskin.asi therefore see the original stock animation; plugin
// clients replace that animation with the custom cvs_dance.ifp locally.

#include <a_samp>
#include "cvs"

public OnFilterScriptInit()
{
    new id = CVS_AddPlayerAnim(CVS_DANCE_IFP, CVS_DANCE_GROUP, CVS_DANCE_ANIM);
    if (id > 0)
        printf("[CVS dance] registered custom dance IFP %s on %s/%s (id=%d)",
               CVS_DANCE_IFP, CVS_DANCE_GROUP, CVS_DANCE_ANIM, id);
    else
        printf("[CVS dance] failed to register %s (missing models/%s?)",
               CVS_DANCE_IFP, CVS_DANCE_IFP);
    return 1;
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    new isDance = (strcmp(cmdtext, "/dance", true, 6) == 0 || strcmp(cmdtext, "/cvsdance", true, 9) == 0);
    if (!isDance) return 0;

    new target = playerid;
    new i = 1;
    while (cmdtext[i] != '\0' && cmdtext[i] != ' ') i++;
    while (cmdtext[i] == ' ') i++;
    if (cmdtext[i] != '\0') target = strval(cmdtext[i]);

    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target))
    {
        SendClientMessage(playerid, 0xFF4444FF, "[CVS dance] Invalid player id.");
        return 1;
    }

    // Stock SA-MP animation = fallback for clients without the plugin.
    // Plugin clients override PED/TAP_HAND with cvs_dance.ifp.
    ApplyAnimation(target, CVS_DANCE_GROUP, CVS_DANCE_ANIM, 4.0, 1, 0, 0, 0, 0, 1);
    SendClientMessage(target, 0x66CCFFFF, "[CVS dance] Started custom dance (stock PED/TAP_HAND for clients without vehskin.asi).");
    if (target != playerid)
    {
        new msg[128], tname[MAX_PLAYER_NAME];
        GetPlayerName(target, tname, sizeof(tname));
        format(msg, sizeof(msg), "[CVS dance] Made %s (id %d) dance.", tname, target);
        SendClientMessage(playerid, 0x66CCFFFF, msg);
    }
    return 1;
}
