// Example filterscript: three more bundled dances.
//
//   /bhr [playerid]          breakdance          (models/cvs_breakdance.ifp)
//   /breakdance [playerid]   alias
//   /seetinh [playerid]      See Tinh / 少女舞   (models/cvs_seetinh.ifp)
//   /shaonv [playerid]       alias
//   /polkka [playerid]       Ievan Polkka / 甩葱舞 (models/cvs_polkka.ifp)
//   /cong [playerid]         alias
//
// Install:
//   1. Copy models/cvs_breakdance.ifp, models/cvs_seetinh.ifp and
//      models/cvs_polkka.ifp to the server's models/ folder.
//   2. Compile this file and put cvs_more_dances.amx in filterscripts/.
//   3. Add "cvs_more_dances" to filterscripts in server.cfg.
//   4. Restart the server with the updated CVS plugin; clients need vehskin.asi.
//
// The commands only call stock PED animations. Plugin clients override them
// through CVS_AddPlayerAnim; other clients see the short stock fallback clips
// (PED/car_hookertalk, PED/IDLE_taxi, PED/gum_eat).

#include <a_samp>
#include "cvs"

public OnFilterScriptInit()
{
    new bhr = CVS_AddBreakdanceAnim(CVS_BHR_IFP);
    new see = CVS_AddSeeTinhAnim(CVS_SEETINH_IFP);
    new pol = CVS_AddPolkkaAnim(CVS_POLKKA_IFP);
    printf("[CVS more] registered: breakdance=%s on %s/%s (id=%d), seetinh=%s on %s/%s (id=%d), polkka=%s on %s/%s (id=%d)",
           CVS_BHR_IFP, CVS_BHR_GROUP, CVS_BHR_ANIM, bhr,
           CVS_SEETINH_IFP, CVS_SEETINH_GROUP, CVS_SEETINH_ANIM, see,
           CVS_POLKKA_IFP, CVS_POLKKA_GROUP, CVS_POLKKA_ANIM, pol);
    return 1;
}

stock GetTargetFromCommand(playerid, cmdtext[])
{
    new i = 1;
    while (cmdtext[i] != '\0' && cmdtext[i] != ' ') i++;
    while (cmdtext[i] == ' ') i++;
    if (cmdtext[i] == '\0') return playerid;
    return strval(cmdtext[i]);
}

stock NotifyTarget(playerid, target, const action[])
{
    new msg[160];
    if (target == playerid)
    {
        format(msg, sizeof(msg), "[CVS] Started %s.", action);
        SendClientMessage(playerid, 0x66CCFFFF, msg);
    }
    else
    {
        new name[MAX_PLAYER_NAME];
        GetPlayerName(target, name, sizeof(name));
        format(msg, sizeof(msg), "[CVS] Started %s on %s (id %d).", action, name, target);
        SendClientMessage(playerid, 0x66CCFFFF, msg);
        format(msg, sizeof(msg), "[CVS] %s started for you.", action);
        SendClientMessage(target, 0x66CCFFFF, msg);
    }
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    new action = -1;
    if (strcmp(cmdtext, "/bhr", true, 4) == 0 || strcmp(cmdtext, "/breakdance", true, 11) == 0)
        action = 0;
    else if (strcmp(cmdtext, "/seetinh", true, 8) == 0 || strcmp(cmdtext, "/shaonv", true, 7) == 0)
        action = 1;
    else if (strcmp(cmdtext, "/polkka", true, 7) == 0 || strcmp(cmdtext, "/cong", true, 5) == 0)
        action = 2;
    if (action < 0) return 0;

    new target = GetTargetFromCommand(playerid, cmdtext);
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target))
    {
        SendClientMessage(playerid, 0xFF4444FF, "[CVS] Invalid player id.");
        return 1;
    }

    printf("[CVS more] cmd=%s target=%d", cmdtext, target);
    if (action == 0)
    {
        ApplyAnimation(target, CVS_BHR_GROUP, CVS_BHR_ANIM, 4.0, 1, 0, 0, 0, 0, 1);
        NotifyTarget(playerid, target, "breakdance (BHR)");
    }
    else if (action == 1)
    {
        ApplyAnimation(target, CVS_SEETINH_GROUP, CVS_SEETINH_ANIM, 4.0, 1, 0, 0, 0, 0, 1);
        NotifyTarget(playerid, target, "See Tinh (girl dance)");
    }
    else
    {
        ApplyAnimation(target, CVS_POLKKA_GROUP, CVS_POLKKA_ANIM, 4.0, 1, 0, 0, 0, 0, 1);
        NotifyTarget(playerid, target, "Ievan Polkka (leek dance)");
    }
    return 1;
}
