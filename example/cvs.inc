#if defined _cvs_included
    #endinput
#endif
#define _cvs_included

native CVS_Init(port = 0);
native CVS_AddModel(customid, baseid, const dff[], const txd[]);
native CVS_GetBase(customid);
native CVS_ModelCount();
native CVS_AddWeaponModel(customid, weaponid, const dff[], const txd[]);
native CVS_GetWeaponBase(customid);
native CVS_WeaponModelCount();
native CVS_GetWeaponModel(weaponid);
native CVS_SetVehicle(vehicleid, customid);
native CVS_UpdateVehicle(vehicleid, Float:x, Float:y, Float:z);
native CVS_ClearVehicle(vehicleid);
native CVS_SetModelAnim(customid, const ifp[]);
native CVS_AddPlayerAnim(const ifp[], const group[], const anim[]);
native CVS_LoadModels();
native CVS_GetDownloadDialog(const playerName[], caption[], capLen, body[], bodyLen);
native CVS_BeginDownload(const playerName[]);
native CVS_EndDownload(const playerName[]);
native CVS_ToggleModelsPanel(const playerName[]);

// Stock animation used as the fallback and the trigger for the bundled dance IFP.
// PED/TAP_HAND is a rarely used ped animation whose block is always loaded, so
// ApplyAnimation behaves identically on every client (DANCING/dance_loop is not
// usable on SA-MP 0.3.DL-R1 clients without an assoc group).
#define CVS_DANCE_IFP   "cvs_dance.ifp"
#define CVS_DANCE_GROUP "PED"
#define CVS_DANCE_ANIM  "TAP_HAND"

stock CVS_AddDanceAnim(const ifp[])
{
    return CVS_AddPlayerAnim(ifp, CVS_DANCE_GROUP, CVS_DANCE_ANIM);
}

// Bundled Qinghai Yao dance IFP (1050 frames, GTA V "qhy" retargeted to SA).
// IDLE_HBHB is another rare, always-loaded PED animation used as the stock trigger.
#define CVS_QHY_IFP     "cvs_qinghaiyao.ifp"
#define CVS_QHY_GROUP   "PED"
#define CVS_QHY_ANIM    "IDLE_HBHB"

stock CVS_AddQinghaiyaoAnim(const ifp[])
{
    return CVS_AddPlayerAnim(ifp, CVS_QHY_GROUP, CVS_QHY_ANIM);
}

// Bundled breakdance IFP (from ped.ifp WEAPON_crouch, 37.43 s).
// car_hookertalk is a rare, always-loaded PED animation used as the trigger.
#define CVS_BHR_IFP     "cvs_breakdance.ifp"
#define CVS_BHR_GROUP   "PED"
#define CVS_BHR_ANIM    "car_hookertalk"

stock CVS_AddBreakdanceAnim(const ifp[])
{
    return CVS_AddPlayerAnim(ifp, CVS_BHR_GROUP, CVS_BHR_ANIM);
}

// Bundled See Tinh ("少女舞") IFP by J16D (453 frames, 30.23 s).
#define CVS_SEETINH_IFP   "cvs_seetinh.ifp"
#define CVS_SEETINH_GROUP "PED"
#define CVS_SEETINH_ANIM  "IDLE_taxi"

stock CVS_AddSeeTinhAnim(const ifp[])
{
    return CVS_AddPlayerAnim(ifp, CVS_SEETINH_GROUP, CVS_SEETINH_ANIM);
}

// Bundled Ievan Polkka ("甩葱舞") IFP by A74 (4540 frames, 151.30 s).
#define CVS_POLKKA_IFP   "cvs_polkka.ifp"
#define CVS_POLKKA_GROUP "PED"
#define CVS_POLKKA_ANIM  "gum_eat"

stock CVS_AddPolkkaAnim(const ifp[])
{
    return CVS_AddPlayerAnim(ifp, CVS_POLKKA_GROUP, CVS_POLKKA_ANIM);
}

#define CVS_SYNC_INTERVAL 300
#if !defined CVS_DIALOG_ID
    #define CVS_DIALOG_ID 32700
#endif

static gCVS_VehModel[MAX_VEHICLES + 1];
static gCVS_PlayerName[MAX_PLAYERS][MAX_PLAYER_NAME];
static gCVS_Timer = -1;

forward CVS_SyncTimer();
public CVS_SyncTimer()
{
    new Float:x, Float:y, Float:z;
    #if defined _INC_open_mp
    for (new v = 1; v <= MAX_VEHICLES; v++)
    #else
    for (new v = 1, m = GetVehiclePoolSize(); v <= m; v++)
    #endif
    {
        if (gCVS_VehModel[v] == 0) continue;
        if (!GetVehiclePos(v, x, y, z))
        {
            gCVS_VehModel[v] = 0;
            CVS_ClearVehicle(v);
            continue;
        }
        CVS_UpdateVehicle(v, x, y, z);
    }

    static cap[128], body[2048];
    #if defined _INC_open_mp
    for (new p = 0; p < MAX_PLAYERS; p++)
    #else
    for (new p = 0, mp = GetPlayerPoolSize(); p <= mp; p++)
    #endif
    {
        if (gCVS_PlayerName[p][0] == '\0') continue;
        if (!IsPlayerConnected(p) || IsPlayerNPC(p)) continue;
        new st = CVS_GetDownloadDialog(gCVS_PlayerName[p], cap, sizeof(cap), body, sizeof(body));
        if (st == 2)
        {
            CallLocalFunction("OnPlayerCVSDownloadFinish", "i", p);
        }
    }
    return 1;
}

stock CVS_StartPlayerDownload(playerid)
{
    GetPlayerName(playerid, gCVS_PlayerName[playerid], MAX_PLAYER_NAME);
    CVS_BeginDownload(gCVS_PlayerName[playerid]);
    if (CVS_ModelCount() <= 0)
    {
        CallLocalFunction("OnPlayerCVSDownloadFinish", "i", playerid);
    }
    return 1;
}

stock CVS_ClearPlayerDownload(playerid)
{
    if (gCVS_PlayerName[playerid][0] == '\0') return 0;
    new r = CVS_EndDownload(gCVS_PlayerName[playerid]);
    gCVS_PlayerName[playerid][0] = '\0';
    return r;
}

stock CVS_ShowModelsPanel(playerid)
{
    if (gCVS_PlayerName[playerid][0] != '\0')
    {
        return CVS_ToggleModelsPanel(gCVS_PlayerName[playerid]);
    }
    new name[MAX_PLAYER_NAME];
    GetPlayerName(playerid, name, sizeof(name));
    return CVS_ToggleModelsPanel(name);
}

stock CVS_Start(port = 0)
{
    if (gCVS_Timer != -1) KillTimer(gCVS_Timer);
    gCVS_Timer = SetTimer("CVS_SyncTimer", CVS_SYNC_INTERVAL, true);
    if (port <= 0)
    {
        #if defined _INC_open_mp
            port = GetConsoleVarAsInt("network.port");
            if (port <= 0) port = GetConsoleVarAsInt("port");
        #elseif defined GetConsoleVarAsInt
            port = GetConsoleVarAsInt("port");
        #else
            port = GetServerVarAsInt("port");
        #endif
    }
    return CVS_Init(port);
}

#if defined _INC_open_mp
stock CVS_CreateVehicle(customid, Float:x, Float:y, Float:z, Float:angle, color1 = -1, color2 = -1, respawn_delay = -1, bool:addsiren = false)
{
    new base = CVS_GetBase(customid);
    if (base < 400 || base > 611) return INVALID_VEHICLE_ID;
    new vehicleid = CreateVehicle(base, x, y, z, angle, color1, color2, respawn_delay, addsiren);
    if (vehicleid == INVALID_VEHICLE_ID) return INVALID_VEHICLE_ID;
    gCVS_VehModel[vehicleid] = customid;
    CVS_SetVehicle(vehicleid, customid);
    CVS_UpdateVehicle(vehicleid, x, y, z);
    return vehicleid;
}
#else
stock CVS_CreateVehicle(customid, Float:x, Float:y, Float:z, Float:angle, color1 = -1, color2 = -1, respawn_delay = -1, addsiren = 0)
{
    new base = CVS_GetBase(customid);
    if (base < 400 || base > 611) return INVALID_VEHICLE_ID;
    new vehicleid = CreateVehicle(base, x, y, z, angle, color1, color2, respawn_delay, addsiren);
    if (vehicleid == INVALID_VEHICLE_ID) return INVALID_VEHICLE_ID;
    gCVS_VehModel[vehicleid] = customid;
    CVS_SetVehicle(vehicleid, customid);
    CVS_UpdateVehicle(vehicleid, x, y, z);
    return vehicleid;
}
#endif

stock CVS_DestroyVehicle(vehicleid)
{
    if (vehicleid < 1 || vehicleid > MAX_VEHICLES) return 0;
    gCVS_VehModel[vehicleid] = 0;
    CVS_ClearVehicle(vehicleid);
    return DestroyVehicle(vehicleid) ? 1 : 0;
}

stock CVS_GetVehicleModel(vehicleid)
{
    if (vehicleid < 1 || vehicleid > MAX_VEHICLES) return 0;
    return gCVS_VehModel[vehicleid];
}

stock CVS_GivePlayerWeapon(playerid, customid, ammo)
{
    new weaponid = CVS_GetWeaponBase(customid);
    if (weaponid == 0) return 0;
    #if defined _INC_open_mp
    return GivePlayerWeapon(playerid, WEAPON:weaponid, ammo);
    #else
    return GivePlayerWeapon(playerid, weaponid, ammo);
    #endif
}
