/*=======================================================//
// cmnd.QC - CustomTF 3.2.OfN			   - 18/3/2004 - //
// by Sergio FumaÒa Grunwaldt - OfteN [cp]				 //
=========================================================//
 Client Command stuff - Requires PROZAC qwsv
=========================================================//
 This is a giant command system that expands the possible
 commands from users without using aliases, neither
 having almost any limitation.
 --------------------------------------------------------
 Our server code will call ClientCommand() function with
 the appropiate arguments set after a client enters
 any command in console with the "cmd" prefix.
=========================================================*/

// Flags

// Settings

#define CMD_MSGRATE 0.4  // Minimum delay to occur between error and help prints
#define CMD_MAX_ADMINATTEMPTS 5 // Maximum times a client is allowed to attempt admin password
#define CMD_MAX_MAPREQUESTS 5 // Maximum custom map requests

#define MAX_SNAME_LEN 24 // WARNING: Our qwsv max for perm strings is 32 chars

#define SECS_SNAMECHANGE_THRES 15
#define NUM_SNAMECHANGE_THRES 3
#define TIME_SNAME_INHIBITED 30

#define CMD_DEFAULT_MUTE_TIME 20
#define CMD_DEFAULT_CUFF_TIME 10

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For player entity:
------------------

.option2		- Controls the flow of messages displayed to client (some messages skip this check)
.ex_skill_max	- Controls the flow of client commands (avoids multiple commands to be executed)
.ex_skill_min	- Counter of the times the user attempted to be admin by supplying a bad password
.t_s_h; 		- Monster 1 name string (string using permanent buffer) (#sname1)
.t_s_m; 		- Monster 2 name string (string using permanent buffer) (#sname2)
.t_s_c; 		- Monster 3 name string (string using permanent buffer) (#sname3)
.increase_team1 - Holds number of custom map voting requests this user have made
.increase_team2 - Number of monster name changes this user has performed consecutively
.increase_team3 - Time of silent monster name changes for user or time of last change

================================================================================================

 Commands Structure:
 -------------------

help
  (command)

admin
  login passsword
  logout
  online (shows logged admins)
  tell

  // the following are only accessible by a current admin
  ceasefire [1/on|0/off] (if no argument, just toggle)
  get [user]  
  kick [user]
  ban [user] 
  mute [user [time]]
  curse [user]
  team 1|2|3|4 [user]
  cmnd "command/s" [user]
  TODO: getalias

  // exist but never shown on help, even if an admin
  debug
  infos
  daylight
  storm
  earthquake
  daytime
  runes
  killstuff
  endgame
  silence

  stuff
	makefree ITEM PAGE|all
	delfree ITEM PAGE|all
	disable ITEM PAGE|all
	enable ITEM PAGE|all

vote
  map xxxxxx
	neo // Neo mode
	agr // PZ - Attackers Go Red mode
  nextmap xxxx
	neo // Neo mode
	agr // PZ
  kick xxxxx
  curse xxxx
  ban xxxxx
  mute xxxx

Cheater xxxxx "reasons for accusing.."

game
	//summon xxxxx
	sname x monstername
	build xxxxxxx
	fgens [1/on|0/off] (if no argument just toggle)
	//det x
	//disguise x
	//spyskin x
	drop
		items
		runes
		rune x
		cells x
		rockets x
		nails x
		shells x	

==========================================================================================*/

float(string mapstr) validatemap;
void(string subst) SpawnMapListEnt;
float(float chk_af, float chk_det, float chk_job, float chk_cf, float chk_cam) SelfIsInValidState;
float(float itemnum, float page, float permanent) DisableItem;
float(float itemnum, float page, float permanent) EnableItem;

void(entity p) RTD_Begin; // STAL: RTD - see rtd.qc
void(entity p, float pick) RTD_ForceEffect; // STAL: Admin cmd to force RTD status effect

float(float itemnum,float page, float permanent) MakeFree;
float(float itemnum,float page, float permanent) DelFree;

// External functions
void(float oldrunes) UpdateRuneStuff;
float(entity player, float runenum) DropSpecificRune;

//======================================================================================
// The following is used to crash the server, yeah
// I wanted to see server crashing with ents >512 error to test crash logging on qwsv

#ifdef CRASH_TEST
void() CrashThink =
{
	newmis = spawn();
	self.nextthink = time + 0.1;
};

void() StartCrash =
{
	local entity ent;
	ent = spawn();
	ent.think = CrashThink;
	ent.nextthink = time + 0.1;
};
#endif

//====================================================================================
// To avoid problems, error and help messages on client commands have a limited rate

void(string text) CmdMsg =
{
	if (self.option2 > time)
		return;

	self.option2 = time + #CMD_MSGRATE;
	sprint(self,#PRINT_HIGH,text);
};

// Possible help command requests:

#define CMDHELP_DEFAULT 			0 // displays all avaliable commands
	
#define CMDHELP_ADMIN				1 // admin commands
	// Any player allowed admin commmands
	#define CMDHELP_ADMIN_LOGIN 	2
	#define CMDHELP_ADMIN_LOGOUT	3
	#define CMDHELP_ADMIN_ONLINE	4
	#define CMDHELP_ADMIN_TELL		5
	// Admin-only allowed admin commmands
	#define CMDHELP_ADMIN_CEASEFIRE 16
	#define CMDHELP_ADMIN_GET		17
	#define CMDHELP_ADMIN_KICK		18
	#define CMDHELP_ADMIN_BAN		19
	#define CMDHELP_ADMIN_MUTE		20
	#define CMDHELP_ADMIN_CUFF		21
	#define CMDHELP_ADMIN_CURSE 	22
	#define CMDHELP_ADMIN_TEAM		23
	#define CMDHELP_ADMIN_CMND		24
	#define CMDHELP_ADMIN_ENDGAME	25
	#define CMDHELP_ADMIN_CHECK 	26
    #define CMDHELP_ADMIN_SKIN		27
	#define CMDHELP_ADMIN_SETLEFT	28 // STAL backport

// Voting
#define CMDHELP_VOTE				32
	#define CMDHELP_MAP 			33
	#define CMDHELP_NEXTMAP 		34
	#define CMDHELP_KICK			35
	#define CMDHELP_BAN 			36
	#define CMDHELP_MUTE			37
	#define CMDHELP_CURSE			38
	#define CMDHELP_CUFF			39
	// May 2023
	#define CMDHELP_TIMELIMIT			40
	#define CMDHELP_EXTEND			41
	#define CMDHELP_SHRINK			42
	#define CMDHELP_MISC			43 // December 2023

// Misc
#define CMDHELP_CHEATER 			64
#define CMDHELP_TIME				81
#define CMDHELP_VERSION				82
#define CMDHELP_MAPLIST				83

// Game commands
#define CMDHELP_GAME				128
	#define CMDHELP_BUILD			129
//	  #define CMDHELP_SUMMON		  130
	#define CMDHELP_SNAME			131
	#define CMDHELP_DROP			132
	#define CMDHELP_SETTINGS		133
	#define CMDHELP_SCORE			134
	#define CMDHELP_WEAPON			135
	#define CMDHELP_DISGUISE		136

// Special commands
#define CMDHELP_SPECIAL 			160
	#define CMDHELP_GETLIT			161
	#define CMDHELP_INFO			164


//=========================================================================
// Displays help about specific command or subcommand

float special_cmdhelp; // This TRUE if strcat() is not enough for the help strings

void(string cmdstr, string helpstr, string cmdlist, string finalstr) CmdHelpParse =
{
	local string xstr;

	if (special_cmdhelp) // STAL backport: pieces, strcat() stops at 254 characters
	{
		cmdlist = colstr(cmdlist,#COLSTR_RED);
		sprint(self,#PRINT_HIGH,"Command ¢",cmdstr,"¢ description:\n",helpstr);
		sprint(self,#PRINT_HIGH,"[",cmdlist,"]\n",finalstr);
		return;
	}

	xstr = "";

	if (cmdstr != "")
	{
		xstr = strcat("Command ¢",cmdstr);
		xstr = strcat(xstr,"¢ description:\n");
	}

	xstr = strcat(xstr,helpstr);

	if (cmdlist != "")
	{
		xstr = strcat(xstr,"[");
		cmdlist = colstr(cmdlist,#COLSTR_RED);
		xstr = strcat(xstr,cmdlist);
		xstr = strcat(xstr,"]\n");
	}

	if (finalstr != "")
	{
		xstr = strcat(xstr,finalstr);
	}

	CmdMsg(xstr);
};

#define CMDS "Help Game Vote Admin Special Cheater Time MapList Version"
#define CMDS_ADMIN_ADMIN "LogOut OnLine Get Team Skin Kick Ban Mute Cuff CeaseFire Use Rtd SetLeft SetNext Mask PM EndVote GetError"
#define CMDS_ADMIN_USER "OnLine Tell LogIn LogOut"
#define CMDS_BUILD "Sentry Tesla MiniTurret Camera Sensor Teleporter Dispenser FieldGen"
#define CMDS_GAME "Drop Weapon Disguise SName Build DelMini Settings Score" // summon
#define CMDS_WEAPON "Hook Axe Medikit Knife Spanner Rifle AutoRifle PlasmaGun Shotgun SuperShotgun Nailgun LightAssault Grenades Pipes Flamethrower Rocketlauncher Cluster Incendiary Assault Lightning Daedalus Tranq Railgun Mauser Airfist LaserCannon ZGGun SuperNailgun"
#define CMDS_DISGUISE "Scout Sniper Soldier Demo Medic HWGuy Pyro Spy Engineer"
#define CMDS_VOTE "Map NextMap Kick Ban Mute Curse Cuff Use TimeLimit Extend Shrink Misc"
#define CMDS_MISC "FragLimit Night Daylight Money EndGame"
#define CMDS_SPECIAL "Info GetLit GetSky GetHRT"

void(float command) CmdHelp =
{
	special_cmdhelp = #FALSE;

	if (command == #CMDHELP_DEFAULT)
		CmdHelpParse("","Possible client commands are∫\n",#CMDS,"To get help on specific commands just type ¢cmd help COMMAND¢\n");
	else if (command == #CMDHELP_BUILD)
		CmdHelpParse("Build","Builds an item if you are able to, possible items are:\n",#CMDS_BUILD,"");
	/*else if (command == #CMDHELP_SUMMON)
		CmdMsg("Command ¢Summon¢ Description∫\nSummons a monster or teleports a soldier if you are able to, the parameter for this command should be one of:\n(”„Ú·Á –ÈÚ·ÓË· ∆ÈÂÓ‰ ”Ë·Ì‚ÏÂÚ ”ÔÏ‰ÈÂÚ)\n");
	*/
	else if (command == #CMDHELP_ADMIN)
	{
		if (self.admin_flag)
			CmdHelpParse("Admin","Performs several admin actions, this command requires a subcommand to be one of:\n",#CMDS_ADMIN_ADMIN,"");
		else
			CmdHelpParse("Admin","Admin related actions, this command requires a subcommand to be one of:\n",#CMDS_ADMIN_USER,"You must log in to use the other admin commands.\n");
	}
	else if (command == #CMDHELP_ADMIN_LOGIN)
		CmdHelpParse("LogIn","Logs in as an administrator, you must supply a valid password.\n","","");
	else if (command == #CMDHELP_ADMIN_LOGOUT)
		CmdHelpParse("LogOut","Logs out as an administrator.\n","","");
	else if (command == #CMDHELP_ADMIN_ONLINE)
		CmdHelpParse("OnLine","Displays list of current admins that logged on server.\n","","");
	else if (command == #CMDHELP_ADMIN_TELL)
		CmdHelpParse("Tell","Tells a private message to all admins logged on server, if any.\nSyntax∫ cmd admin tell \"message to admins\"\n","","");
	else if (command == #CMDHELP_ADMIN_CEASEFIRE)
		CmdHelpParse("CeaseFire","Forces a ceasefire on the server, players will not be able to attack until ceasefire ends.\nSyntax∫ cmd admin ceasefire [on|off]\n","","");
	else if (command == #CMDHELP_ADMIN_TEAM)
		CmdHelpParse("Team","Assign given player to the specified team.\nSyntax∫ cmd admin team n [user]\n","","");
    else if (command == #CMDHELP_ADMIN_SKIN)
		CmdHelpParse("Skin","Assign given player a specified skin.\nSyntax∫ cmd admin skin neo [user]\n","","");
	else if (command == #CMDHELP_ADMIN_CMND)
		CmdHelpParse("Cmnd","Executes given commands for the currently selected or specified client.\nSyntax∫ cmd admin cmnd \"commands\" [user]\n","","");
	else if (command == #CMDHELP_ADMIN_GET)
		CmdHelpParse("Get","Tries to select the given client as target for admin actions, if no parameter is supplied just cycles thru possible clients.\nSyntax∫ cmd admin get [user]\n","","");
	else if (command == #CMDHELP_ADMIN_KICK)
		CmdHelpParse("Kick","Kicks given client, if none specified, currently selected one.\nSyntax∫ cmd admin kick [user]\n","","");
	else if (command == #CMDHELP_ADMIN_BAN)
		CmdHelpParse("Ban","Bans given client from server, if none is specified uses currently selected one.\nSyntax∫ cmd admin ban [user]\n","","");
	else if (command == #CMDHELP_ADMIN_MUTE)
		CmdHelpParse("Mute","Mutes a client, if none is specified uses currently selected one.\nSyntax∫ cmd admin mute [user [time]]\n","","");
	else if (command == #CMDHELP_ADMIN_CUFF)
		CmdHelpParse("Cuff","Cuffs a client for the specified time.\nSyntax∫ cmd admin cuff [user [time]]\n","","");
	else if (command == #CMDHELP_ADMIN_CURSE)
		CmdHelpParse("Curse","Curses given player, if none is specified uses currently selected one.\nSyntax∫ cmd admin curse [user]\n","","");
	else if (command == #CMDHELP_ADMIN_ENDGAME)
		CmdHelpParse("EndGame","Ends the current map.\n","","");
	else if (command == #CMDHELP_ADMIN_CHECK)
		CmdHelpParse("Check","Prints information about the specified client.\n","","");
	else if (command == #CMDHELP_ADMIN_SETLEFT)
        CmdHelpParse("SetLeft","Adjusts timelimit cvar on server to match the specified time left.\nSyntax∫ cmd admin setleft (desiredTimeLeft)\n","","");
	else if (command == #CMDHELP_CHEATER)
		CmdHelpParse("Cheater","Accuses given player of cheating, warning other users and logging it on server.\nSyntax∫ cmd cheater (user) [\"Reasons for accusation\"]\n","","");
	else if (command == #CMDHELP_TIME)
        CmdHelpParse("Time","Displays the server local time.\n","","");
	else if (command == #CMDHELP_MAPLIST)
		CmdHelpParse("MapList","List available maps, if an argument is given, it displays files matching that substring.\n","","");
	else if (command == #CMDHELP_VERSION)
        CmdHelpParse("Version","Displays the version of the running mod.\n","","");
	else if (command == #CMDHELP_VOTE)
		CmdHelpParse("Vote","Commands for starting several kind of votes.\nAvaliable vote types are:\n",#CMDS_VOTE,"");
	else if (command == #CMDHELP_MAP)
		CmdHelpParse("Map","Starts voting for a switch to the specified map.\nSyntax∫ cmd vote map (MapName)\n","",""); // PZ - added AGR and Neo mode... then STAL removed them
	else if (command == #CMDHELP_NEXTMAP)
		CmdHelpParse("NextMap","Suggests the specified map as next map.\nSyntax∫ cmd vote nextmap (MapName)\n","",""); // PZ - added AGR and Neo mode... then STAL removed them
	else if (command == #CMDHELP_KICK)
		CmdHelpParse("Kick","Proposes to kick the specified user from server.\nSyntax∫ cmd vote kick (user)\n","","");
	else if (command == #CMDHELP_CURSE)
		CmdHelpParse("Curse","Proposes to curse the specified player.\nSyntax∫ cmd vote curse (user)\n","","");
	else if (command == #CMDHELP_BAN)
		CmdHelpParse("Ban","Proposes to ban the specified user from server.\nSyntax∫ cmd vote ban (user)\n","","");
	else if (command == #CMDHELP_MUTE)
		CmdHelpParse("Mute","Proposes to mute the specified client.\nSyntax∫ cmd vote mute (user)\n","","");
	else if (command == #CMDHELP_CUFF)
		CmdHelpParse("Cuff","Proposes to cuff the specified player.\nSyntax∫ cmd vote cuff (user)\n","","");
	else if (command == #CMDHELP_TIMELIMIT)
        CmdHelpParse("TimeLimit","Starts a vote for setting a new timelimit on current map, a minutes argument should be supplied.\n","","");
	else if (command == #CMDHELP_EXTEND)
        CmdHelpParse("Extend","Starts a vote for extending current timelimit, default with no argument is 15 minutes.\n","","");
	else if (command == #CMDHELP_SHRINK)
        CmdHelpParse("Shrink","Starts a vote for shrinking current timelimit, default with no argument is 5 minutes.\n","","");
	else if (command == #CMDHELP_MISC)
		CmdHelpParse("Misc", "Miscellaneous vote kinds, accepted vote types are:\n", #CMDS_MISC,"In some cases the vote kind requires an obvious parameter.\n");
	else if (command == #CMDHELP_GAME)
		CmdHelpParse("Game","Several in-game related commands.\nAvaliable commands are:\n",#CMDS_GAME,"");
	else if (command == #CMDHELP_SNAME)
		CmdHelpParse("SName","Displays or changes the custom names for summons and army soldiers.\nSyntax∫ cmd game sname n [\"CustomName\"]\n","","");
	else if (command == #CMDHELP_DROP)
		CmdHelpParse("Drop","Drops items, runes or ammo. Depending on what to be dropped a number should be specified.\nSyntax∫ cmd game drop (items|runes|rune n|shells n|nails n|rockets n|cells n)\n","","");
	else if (command == #CMDHELP_DISGUISE)
	{
		special_cmdhelp = #TRUE;
		CmdHelpParse("Disguise","When having spy features, disguises to enemy color and to the specified class. Only works on maps with 2 teams.\nSyntax∫ cmd game disguise (ClassName)\nValid Class-Names are:\n",#CMDS_DISGUISE,"");
	}
	else if (command == #CMDHELP_WEAPON)
	{
		special_cmdhelp = #TRUE;
		CmdHelpParse("Weapon","Selects the specified weapon. The argument this command takes should be a selectable weapon. Valid items are:\n",#CMDS_WEAPON,"");
	}
	else if (command == #CMDHELP_SETTINGS)
		CmdHelpParse("Settings","Display the current game server settings\n","",""); 
	else if (command == #CMDHELP_SCORE)
		CmdHelpParse("Score","Displays your current game valuation. Red number means lame, golden means awesome.\n","","");
	else if (command == #CMDHELP_SPECIAL)
		CmdHelpParse("Special","Several special actions, a subcommand must be one of:\n",#CMDS_SPECIAL,"");
	else if (command == #CMDHELP_GETLIT)
		CmdHelpParse("GetLit","Attempts to download a coloured lighting file for current map, if it exists.\n","","");
	else if (command == #CMDHELP_INFO)
        CmdHelpParse("Info","Displays the currently available map \"extra\" files, like LIT, SKY and HRT downloads. The last 2 require PROZAC client support.\n","","");
};

//========================================================================
// Reports a bad argument error

void(string text1, string badarg, string text2) CmdBadArg =
{
	local string tmp;

	tmp = strcat(text1, badarg);
	tmp = strcat(tmp,text2);

	CmdMsg(tmp);
};

//========================================================================
// Reports an invalid string as target client for admin or vote command

void(string text) CmdClientErr =
{
	sprint(self,#PRINT_HIGH,"Can't find an unique match for ¢");
	sprint(self,#PRINT_HIGH,text);
	sprint(self,#PRINT_HIGH,"¢!\nYou must specify an user ID or name substring.\n");	
};

//==============================================================
// Returns TRUE if self should be able to start a map vote

float() HisMapVoteAllowed =
{	 
	if (self.goal_no > time)
	{
		CmdMsg("You just have ran a vote!\n");
		return #FALSE;
	}

	if (current_voteent != world)
	{
		CmdMsg("Already running a vote!\n");
		return #FALSE;
	}

	if (time/60 < #MIN_MINUTES_TOVOTEMAP)
	{
		CmdMsg("Too early for a map change!\n");
		return #FALSE;
	}

	if (ServerUpdating())
	{
		CmdMsg("Server update is taking place, no map changes are allowed!\n");
		return #FALSE;
	}

	return #TRUE;
};

//==============================================================
// Returns TRUE if self has a "punisheable" valid client

float() IsVoteAllowedGeneric = {
	if ( current_voteent != world ) {
		CmdMsg( "Already running a vote!\n" );
		return #FALSE;
	}
	return #TRUE;
};

//===================================================================

float() HisPunishmentAllowed =
{	 
	if (self.goal_no > time)
	{
		CmdMsg("You just have ran a vote!\n");
		return #FALSE;
	}
	else if (current_voteent != world)
	{
		CmdMsg("Already running a vote!\n");
		return #FALSE;
	}
	else if (self.admin_kick == world)
	{
		CmdMsg("No user selected!\n");
		return #FALSE;
	}
	else if (!self.admin_kick.is_connected)
	{
		CmdMsg("User has left the server!\n");
		return #FALSE;
	}
	#ifndef VOTING_TEST
	else if (self.admin_kick == self)
	{
		CmdMsg("Are you trying to punish yourself? weird..\n");
		self.admin_kick = world;
		return #FALSE;
	}
	#endif
	else if (self.g_a == #PUNISH_CURSE)
	{
		if (self.admin_kick.classname=="spec")
		{
			CmdMsg("Can't curse spectators!\n");
			return #FALSE;
		}
		else if (self.admin_kick.playerclass == #PC_UNDEFINED)
		{
			CmdBadArg("Player ",self.admin_kick.netname," is observing the game!\n");
			return #FALSE;
		}
		else if (self.admin_kick.done_custom & #CUSTOM_BUILDING)
		{
			CmdBadArg("Player ",self.admin_kick.netname," is still customizing!\n");
			return #FALSE;
		}
	}
	else if (self.g_a == #PUNISH_CUFF)
	{
		if (self.admin_kick.classname=="spec")
		{
			CmdMsg("Can't cuff spectators!\n");
			return #FALSE;
		}
	}
	
	if (self.admin_kick.classname != "spec" && self.admin_kick.classname != "player")
	{
		CmdMsg("Invalid user selected!\n");
		return #FALSE;
	}
	
	return #TRUE;
};

//===================================================================
// This is the anti-spam mechanism used for monster name changes
// Also used for anti-spam on "cheater" commands

float() MonsterNameAllowed =
{
	if (self.increase_team3 < time)
	{
		if (time - self.increase_team3 < #SECS_SNAMECHANGE_THRES)
		{
			self.increase_team2 = self.increase_team2 +1;
			if (self.increase_team2 >= #NUM_SNAMECHANGE_THRES)
				self.increase_team3 = time + #TIME_SNAME_INHIBITED; 					   
		}
		else
		{
			self.increase_team2 = 0;
			self.increase_team3 = time;
		}

		return #TRUE;
	}
	else
	{
		CmdMsg("Don't spam the server please!\n");
		return #FALSE;
	}
};

//===========================================================================================
// A client just typed a command and server hasn't found a regular command handler for it
// If this function returns 0 (FALSE), unhandling is assumed, and "Bad user command" message is shown
// It should return a non-zero value (like TRUE) if it processes the command, even with errors,
// which should be reported by this function itself

float(float num_args, string arg1, string arg2, string arg3, string arg4, string arg5, string arg6, string arg7) ClientCommand =
{
	// First of all, check if we allow a client command from this user right now..
	if (self.ex_skill_max > time)
		return #TRUE; // dont report anything!
		
	if (self.flags & #FL_FINALIZED)
		return #TRUE;
	
	if (intermission_running)
	{
		CmdMsg("No client commands are allowed during an intermission!\n");
		return #TRUE;
	}
	
	if (!self.is_connected)
		return #FALSE;
	 
	if (self.classname != "player" && self.classname != "spec")
		return #TRUE;

	if (num_args <= 0) //NOT NEEDED
		return #FALSE; 

	#ifdef CRASH_TEST
	if (!strcasecmp(arg1,"crash"))
	{
		sprint(self,#PRINT_HIGH,"Crashing server... just a few seconds :P\n");
		StartCrash();
		return #TRUE;
	}
	#endif

	//============ Standarization commands =================
	if (!strcasecmp(arg1,"version") || !strcasecmp(arg1,"ver"))
	{
		PrintProzacIntro(#FALSE); // STAL backport: current compiler being used has no build date strings yet
		return #TRUE;
	}

	if (!strcasecmp(arg1,"time"))
	{
		local string localtime;
		localtime = getlocaltime();
		localtime = colstr(localtime,#COLSTR_NUMBER);
		localtime = colstr(localtime,#COLSTR_RED);		
		sprint(self,#PRINT_HIGH,"”ÂÚˆÂÚ local ÙÈÌÂ is ", localtime, "\n");
		return #TRUE;
	}
	if (!strcasecmp(arg1,"maplist"))
	{
		if (FindMy(self, "maplist_timer"))
		{
			sprint(self, #PRINT_HIGH, "Don't flood-spam the server please!\n");
			return #TRUE;
		}

		if (getmaplist(0,arg2))
			SpawnMapListEnt(arg2);
		return #TRUE;
	}

	local entity targ;
	local string st;
	local float tmpf, tmpf2;

	// Player/Spectator valid commands:
	if (!strcasecmp(arg1,"admin")) // ADMIN
	{
		// No arguments
		if (num_args < 2)
		{
			CmdHelp(#CMDHELP_ADMIN);
			return #TRUE;
		}

		// Any-player admin commands				
		if (!strcasecmp(arg2,"login")) // ADMIN - LOGIN
		{
			// Check if client is trying to hack the admin password
			if (self.ex_skill_min >= #CMD_MAX_ADMINATTEMPTS)
			{
				CmdMsg("Go away, hacker wannabe!\n");
				return #TRUE;
			}

			// No argument
			if (num_args < 3)
			{
				CmdHelp(#CMDHELP_ADMIN_LOGIN);
				return #TRUE;
			}

			st = infokey(world,"adminpwd");

			// If no adminpwd is set, abort and report it
			if (st == "")
			{
				CmdMsg("Unable to log in as admin, no password has been set!\n");
				return #TRUE;
			}

			if (arg3 == st)
			{
				if (self.admin_flag)
				{
					CmdMsg("Already logged as admin!\n");
					return #TRUE;
				}
				else
				{
					PrintAdmins(#FALSE,#TRUE); // show our colleagues, if any					 
					sprint(self,#PRINT_PRIVATE,"Loginç You logged in as admin.\n");
					PlayClientSound(self,"doors/baseuse.wav");
					AdminLoggedIn(self);
					self.admin_flag = #TRUE;
					return #TRUE;
				}
			}
			else
			{
				CmdMsg("Loginç Bad admin password!\n"); 
				PlayClientSound(self,"doors/basetry.wav");
			   
				if (!self.admin_flag) // Not an admin?
					self.ex_skill_max = time + 5; // then do not allow another attempt for x seconds from this user
				else // he was an admin lol
					AdminLoggedOut(self);	 
				
				// increase our hacker detection counter :)
				self.ex_skill_min = self.ex_skill_min + 1;

				self.admin_flag = #FALSE;
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"logout")) // ADMIN - LOGOUT
		{
			if (self.admin_flag)
			{
				sprint(self,#PRINT_HIGH,"You logged out as admin.\n");
				self.admin_flag = #FALSE;
				AdminLoggedOut(self);
				return #TRUE;
			}
			else
			{
				CmdMsg("Not logged as admin!\n");
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"online")) // ADMIN - Show online admins
		{
			if (self.option2 < time)
			{
				PrintAdmins(#TRUE,#FALSE);
				self.option2 = time + #CMD_MSGRATE;
			}
			
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"tell"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_ADMIN_TELL);
				return #TRUE;
			}

			if (num_args > 3)
			{
				CmdMsg("Use your message text inside \"quotes like this\"!\n");
				return #TRUE;
			}
			
			Admin_Tell(self,arg3);
			return #TRUE;
		}

		// Admin-only admin commands
		if (self.admin_flag)
		{
			if (mutedtime(self))
			{
				CmdMsg("You have been muted beeing an admin, now think about why...\n");
				return #TRUE;
			}

			if (!strcasecmp(arg2,"get"))
			{
				if (num_args == 2)
				{
					Admin_Kick_Cycle();
					return #TRUE;
				}
				
				targ = getclient(arg3);
				
				if (targ)
				{
					self.admin_kick = targ; //Set current selected person

					if (self.admin_kick.classname == "spec")
						sprint(self, #PRINT_PRIVATE, "√ÏÈÂÓÙ ®Spectator©: ");
					else
						sprint(self, #PRINT_PRIVATE, "√ÏÈÂÓÙ: ");

					sprint(self, #PRINT_PRIVATE, self.admin_kick.netname);
					sprint(self, #PRINT_PRIVATE, " selected ®");

					st = ftos(getuid(self.admin_kick));
					st = colstr(st,#COLSTR_NUMBER);

					sprint(self, #PRINT_PRIVATE, "’ÛÂÚ…ƒ∫",st," …–∫"); 
					st = infokey(self.admin_kick,"ip");
					st = colstr(st,#COLSTR_NUMBER);
					sprint(self,#PRINT_PRIVATE,st,"©\n");

					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"debug"))
			{
				MakeMeDebug(self);
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"infos"))
			{
				UpdateInfos(#FALSE);
				if (debug_target!=self) sprint(self,#PRINT_HIGH,"Localinfos updated succesfully.\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"light"))
			{
				st = ftos(current_brightness);

				sprint(self,#PRINT_HIGH,"Current Brightness = ",st,"\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"endgame"))
			{
				Admin_EndGame();
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"killstuff"))
			{
				if (num_args == 2)
				{					 
					Admin_KillStuff();
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_KillStuff();					  
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			#ifdef STORM_TEST
			else if (!strcasecmp(arg2,"thunder"))
			{
				StormSpecialEvent(self);
				return #TRUE;
			}
			#endif
			else if (!strcasecmp(arg2,"storm"))
			{
				if (num_args == 2)
				{
					st = ftos(storm);

					sprint(self,#PRINT_HIGH,"Storm setting is ",st,"\n");
					return #TRUE;
				}

				tmpf = storm;

				storm = stof(arg3);

				if (storm < 0 || storm > 1)
				{
					sprint(self,#PRINT_HIGH,"Invalid storm setting!\n");
					storm = tmpf;
					return #TRUE;
				}

				if (storm != tmpf)
				{
					sprint(self,#PRINT_HIGH,"New storm setting is applied\n");
					UpdateEnvironment(tmpf,earthquake,daytime,runes);
					return #TRUE;
				}

				sprint(self,#PRINT_HIGH,"No change on storm setting!\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"earthquake"))
			{
				if (num_args == 2)
				{
					st = ftos(earthquake);

					sprint(self,#PRINT_HIGH,"Earthquake setting is ",st,"\n");
					return #TRUE;
				}

				tmpf = earthquake;

				earthquake = stof(arg3);

				if (earthquake < 0 || earthquake > 1)
				{
					sprint(self,#PRINT_HIGH,"Invalid earthquake setting!\n");
					storm = tmpf;
					return #TRUE;
				}

				if (earthquake != tmpf)
				{
					sprint(self,#PRINT_HIGH,"New earthquake setting is applied\n");
					UpdateEnvironment(storm,tmpf,daytime,runes);
					return #TRUE;
				}

				sprint(self,#PRINT_HIGH,"No change on earthquake setting!\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"runes"))
			{
				if (num_args == 2)
				{
					st = ftos(runes);

					sprint(self,#PRINT_HIGH,"Runes setting is ",st,"\n");
					return #TRUE;
				}

				// Neo mode: don't allow admins to spawn runes
				if (neo)
				{
					sprint(self, #PRINT_HIGH, "Rune-spawning command is disabled in Neo mode.\nIn Neo mode, it doesn't work right.\n");
					return #TRUE;
				}

				tmpf = runes;

				runes = floor(stof(arg3));

				if (runes < 0 || runes > 4)
				{
					sprint(self,#PRINT_HIGH,"Invalid runes setting! (0-4 allowed)\n");
					runes = tmpf;
					return #TRUE;
				}

				if (runes != tmpf)
				{
					sprint(self,#PRINT_HIGH,"New runes setting is applied\n");
					UpdateEnvironment(storm,earthquake,daytime,tmpf);
					return #TRUE;
				}

				sprint(self,#PRINT_HIGH,"No change on the runes setting!\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"daytime"))
			{
				if (num_args == 2)
				{
					st = ftos(daytime);

					sprint(self,#PRINT_HIGH,"DayTime setting is ",st,"\n");
					return #TRUE;
				}

				tmpf = daytime;

				daytime = stof(arg3);

				if (daytime < 0 || daytime > 360)
				{
					sprint(self,#PRINT_HIGH,"Invalid daytime setting!\n");
					daytime = tmpf;
					return #TRUE;
				}

				if (daytime != tmpf)
				{
					sprint(self,#PRINT_HIGH,"New DayTime setting is applied\n");
					UpdateEnvironment(storm,earthquake,tmpf,runes);
					return #TRUE;
				}

				sprint(self,#PRINT_HIGH,"No change on DayTime setting!\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"daylight"))
			{
				if (daytime != 0)
				{
					sprint(self,#PRINT_HIGH,"Unable to adjust brighness with DayTime enabled!\n");
					return #TRUE;
				}
				
				if (num_args == 2)
				{
					st = ftos(daylight);
					sprint(self,#PRINT_HIGH,"Daylight intensity is ",st,"\n");
					return #TRUE;
				}
				
				tmpf = stof(arg3);
				tmpf = rint(tmpf);

				if (tmpf < 0 || tmpf > 25)
				{
					sprint(self,#PRINT_HIGH,"Valid daylight value ranges from 0 to 25!\n");
					return #TRUE;
				}
				
				targ = FadeWorld(tmpf,0,0,0);

				if (targ)
					targ.has_teleporter = 3; // Set daylight along with fade

				return #TRUE;
			}
			else if (!strcasecmp(arg2,"silence"))
			{
				if (num_args == 2)
				{
					Admin_Silence(0,#DEFAULT_SILENCE_TIME);
					return #TRUE;
				}

				tmpf = stof(arg3);

				if (num_args == 3)
				{
					Admin_Silence(0,tmpf);
					return #TRUE;
				}

				if (!strcasecmp(arg4,"players"))
				{
					Admin_Silence(1,tmpf);
					return #TRUE;
				}
				else if (!strcasecmp(arg4,"specs") || !strcasecmp(arg4,"spectators"))
				{
					Admin_Silence(2,tmpf);
					return #TRUE;
				}

				sprint(self,#PRINT_HIGH,"Bad syntax!\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"cuff"))
			{
				st = ftos(#CMD_DEFAULT_CUFF_TIME);
				
				if (num_args == 2)
				{					 
					Admin_Cuff(st);
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;

					if (num_args == 3)
						Admin_Cuff(st);
					else
						Admin_Cuff(arg4);

					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"sermon"))
			{				 
				if (num_args < 4)
				{					 
					sprint(self,#PRINT_HIGH,"Sermon command syntax is: cmd admin sermon (player) \"Sermon text\" [kick|ban]\n");
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					
					if (num_args > 4)
					{
						if (!strcasecmp(arg5,"ban"))
							Admin_Sermon(arg4,2);	 
						else if (!strcasecmp(arg5,"kick"))
							Admin_Sermon(arg4,1);	 
						else
							Admin_Sermon(arg4,0);
					}	 
					else
						Admin_Sermon(arg4,0);

					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"mute"))
			{
				st = ftos(#CMD_DEFAULT_MUTE_TIME);
				
				if (num_args == 2)
				{					 
					Admin_Mute(st);
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;

					if (num_args == 3)
						Admin_Mute(st);
					else
						Admin_Mute(arg4);

					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"curse"))
			{
				if (num_args == 2)
				{
					Admin_Curse();
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Curse();
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"kick"))
			{
				if (num_args == 2)
				{
					Admin_Kick_Person();
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Kick_Person();
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"ban"))
			{
				if (num_args == 2)
				{
					Admin_Ban_Person();
					return #TRUE;
				}

				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Ban_Person();
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"mask"))// September 2023
			{
				if (number_of_teams < 3)
				{
					sprint(self,#PRINT_HIGH,"The \"mask\" command only makes sense on games with 3 or 4 teams!\n");
					return #TRUE;
				}

				tmpf = stof(arg3);
				tmpf = floor(tmpf);

				st = ftos(tmpf);

				if (tmpf < 1 || tmpf > 4)
				{
					sprint(self,#PRINT_HIGH,"You must provide a team number between 1 and 4!\n");
					return #TRUE;
				}

				if (num_args != 4)
				{
					sprint(self,#PRINT_HIGH,"Syntax: cmd admin mask (team) (bit-mask)\n");
					return #TRUE;
				}

				tmpf2 = stof(arg4);
				tmpf2 = floor(tmpf2);

				if (tmpf == 1)
					friends1_mask = tmpf2;
				else if (tmpf == 2)
					friends2_mask = tmpf2;
				else if (tmpf == 3)
					friends3_mask = tmpf2;
				else
					friends4_mask = tmpf2;

				sprint(self,#PRINT_HIGH,"Team friendly mask for team ", st, " is set to ", arg4, "\n");

				return #TRUE;
			}
			else if (!strcasecmp(arg2,"ceasefire"))
			{
				// No argument.. so just toggle it
				if (num_args == 2)
				{
					Admin_Call_Ceasefire();
					return #TRUE;
				}

				if (arg3=="0" || !strcasecmp("off",arg3))
				{
					if (ceasefire)
					{
						Admin_Call_Ceasefire(); 					   
						return #TRUE;
					}
					else
					{
						sprint(self,#PRINT_HIGH,"Ceasefire is already off!\n");
						return #TRUE;
					}
				}
				else if (arg3=="1" || !strcasecmp("on",arg3))
				{
					if (!ceasefire)
					{
						Admin_Call_Ceasefire();
						return #TRUE;
					}
					else
					{
						sprint(self,#PRINT_HIGH,"Already on a Ceasefire!\n");
						return #TRUE;
					}
				}

				// bad ceasefire argument 
				CmdBadArg("√Â·ÛÂ∆ÈÚÂ: Bad parameter ¢",arg3,"¢ passed in!\nType ¢cmd help ceasefire¢ to see possible parameters.\n");
				return #TRUE;
			}
			// April 2025, Ivko's idea, admins disabling stats for the rest of the map...
			else if (!strcasecmp(arg2,"no_flog"))
			{
				if (stats_off_formap)
				{
					sprint(self,#PRINT_HIGH,"Frag logging already disabled!\n");
					return #TRUE;
				}

				bprint(#PRINT_HIGH, "The Admin ", self.netname," has disabled frag logging for the rest of the map...\n");
				stats_off_formap = #TRUE;
				return #TRUE;
			}
			// January 2023
			else if (!strcasecmp(arg2,"checklogs"))
			{
				GetLastValidFLog();
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"getlog"))
			{
				if (num_args == 2)
				{
					sprint(self,#PRINT_HIGH,"You must specify a frag-log number to download!\n");
					return #TRUE;
				}

				tmpf = floor(stof(arg3));
				st = GetFragLogFilename(tmpf);

				if (!validatefile(st))
				{
					sprint(self, #PRINT_HIGH, "Server doesn't have a ", st," file!\n");
					return #TRUE;
				}
				else
				{
					sprint(self, #PRINT_HIGH, "Attempting to download ",st,"\n");
					stuffcmd2(self,"download ");
					stuffcmd2(self,st);
					stuffcmd2(self,"\n");
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2, "islogging"))
			{
				if (isfraglogging())
					sprint(self,#PRINT_HIGH,"Frag logging is enabled and writting!\n");
				else
					sprint(self,#PRINT_HIGH,"Frag logging is currently disabled.\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"setnext"))
			{
				if (num_args != 3 || arg3 == "")
				{
					sprint(self,#PRINT_HIGH,"You must specify a map name!\n");
					return #TRUE;
				}

				if (IsBmodelBSP(arg3))
				{
					sprint(self,#PRINT_HIGH,"Not a valid bsp map!\n");
					return #TRUE;
				}

				if (validatemap(arg3))
				{
					st = colstr(arg3,#COLSTR_RED);
					sprint(self,#PRINT_HIGH,"Setting ",st, " as next map!\n");
					// STAL: always Neo Mode, as our map votes
					localcmd("localinfo agr \"\"\n");
					localcmd("localinfo neo 1\n");
					localcmd("localinfo nmap ");
					localcmd(arg3);
					localcmd("\n");
					return #TRUE;
				}
				else
				{
					sprint(self,#PRINT_HIGH,"Server doesn't have the ",arg3,".bsp map file\n");
					return #TRUE;
				}
			}
			// May 2023 - Private messaging
			else if (!strcasecmp(arg2,"private") || !strcasecmp(arg2,"pm"))
			{
				if (num_args == 2)
				{
					sprint(self,#PRINT_HIGH,"Private message command syntax: cmd admin private \"quoted text\" [user]\n");
					return #TRUE;
				}

				if (num_args == 3)
				{
					Admin_Private(self.admin_kick, arg3);
					return #TRUE;
				}

				if (num_args > 4)
				{
					CmdMsg("Use your message text inside \"quotes like this\"!\n");
					return #TRUE;
				}

				targ = getclient(arg4);

				if (targ)
				{
					self.admin_kick = targ;

					Admin_Private(self.admin_kick,arg3);
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg4);
					return #TRUE;
				}
			}
			// June 2023
			else if (!strcasecmp(arg2,"endvote"))
			{
				if (!ValidVoteEnt())
				{
					sprint(self, #PRINT_HIGH, "Not voting currently!\n");
					return #TRUE;
				}
				
				bprint(#PRINT_HIGH,"Votingç The admin ", self.netname, " ends the current vote!\n");
				BroadcastSound("misc/runekey");
			    ResetVoteEnt();
				return #TRUE;
			}
			// December 2024 - Download crashes.log
			else if (!strcasecmp(arg2,"geterror"))
			{
				st = "fraglogs/crashes.log";
				if (!validatefile(st))
				{
					sprint(self,#PRINT_HIGH,"No error log present!\n");
					return #TRUE;
				}
				else
				{
					sprint(self,#PRINT_HIGH,"Attempting to download \"crashes.log\"...\n");
					st = strcat("download ",st);
					st = strcat(st,"\n");
					stuffcmd2(self, st);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2,"team")) // Team assignmnent
			{
				// No argument
				if (num_args == 2)
				{
					CmdHelp(#CMDHELP_ADMIN_TEAM); // so show help
					return #TRUE;
				}

				// Neo mode: don't allow admins to assign teams to players
				if (neo)
				{
					sprint(self, #PRINT_HIGH, "Team assignment command is disabled in Neo mode.\nIn Neo mode, it doesn't work right and there should be no use for it.\n");
					return #TRUE;
				}

				// Check if valid team number parameter
				tmpf = stof(arg3);

				if (tmpf < 1 || tmpf > 4)
				{
					CmdBadArg("‘Â·Ì: Bad team number ¢",arg3,"¢ passed in!\nType ¢cmd help team¢ to see possible parameters.\n");
					return #TRUE;
				}

				// No client argument
				if (num_args == 3)
				{
					Admin_Assign(tmpf);
					return #TRUE;
				}

				// Parse Given client argument
				targ = getclient(arg4);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Assign(tmpf);
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg4);
					return #TRUE;
				}
			}
			else if (!strcasecmp(arg2, "use")) {
				Admin_Use ();
				return #TRUE;
			}
			else if (!strcasecmp(arg2,"rtd")) // STAL: force a rtd dice roll status on a player
			{
				// No effect number argument: print usage.
				if (num_args == 2)
				{
					sprint(self, #PRINT_HIGH, "Usage: cmd admin rtd <effect_num> [player]\n");
					sprint(self, #PRINT_HIGH, "Effect number is an integer. See rtd.qc for the list.\n");
					sprint(self, #PRINT_HIGH, "Player defaults to yourself if omitted.\n");
					return #TRUE;
				}

				// Validate the effect number.
				tmpf = stof(arg3);
				if (tmpf < 0 || tmpf >= #RTD_NUM_EFFECTS) // STAL: was > 24
				{
					CmdBadArg("RTD: Bad effect number ¢",arg3,"¢ passed in!\nValid range is 0-28.\n");
					return #TRUE;
				}

				// No player argument: apply to self.
				if (num_args == 3)
				{
					RTD_ForceEffect(self, tmpf);
					return #TRUE;
				}

				// Resolve the target player.
				targ = getclient(arg4);
				if (targ)
				{
					if (targ.classname != "player")
					{
						sprint(self, #PRINT_HIGH, "RTD: Target must be a player.\n");
						return #TRUE;
					}
					RTD_ForceEffect(targ, tmpf);
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg4);
					return #TRUE;
				}
			}
            else if (!strcasecmp(arg2,"skin")) // Skin assignment
			{
				// No argument
				if (num_args == 2)
				{
					CmdHelp(#CMDHELP_ADMIN_SKIN); // so show help
					return #TRUE;
				}

				// Validate the skin name. "reset" / "off" / "default" all reset.
				if (!strcasecmp(arg3,"neo") &&
					!strcasecmp(arg3,"asmith") &&
					!strcasecmp(arg3,"reset") &&
					!strcasecmp(arg3,"off") &&
					!strcasecmp(arg3,"default"))
				{
					CmdBadArg("Bad skin name ",arg3," passed in!\nAllowed skins: neo, asmith (or reset).\n");
					return #TRUE;
				}

				// Normalize "reset"/"off"/"default" to an empty string,
				// which Admin_SetSkin treats as a reset.
				if (!strcasecmp(arg3,"reset") ||
					!strcasecmp(arg3,"off") ||
					!strcasecmp(arg3,"default"))
				{
					arg3 = "";
				}

				// No client argument -- act on currently selected target
				if (num_args == 3)
				{
					Admin_SetSkin(arg3);
					return #TRUE;
				}

				// Parse given client argument
				targ = getclient(arg4);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_SetSkin(arg3);
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg4);
					return #TRUE;
				}
			}
            else if (!strcasecmp(arg2,"cmnd")) // CMND
			{
				// No argument
				if (num_args == 2)
				{
					CmdHelp(#CMDHELP_ADMIN_CMND); // so show help
					return #TRUE;
				}
				
				// No client argument
				if (num_args == 3)
				{
					Admin_Cmd(arg3);
					return #TRUE;
				}

				// Parse Given client argument
				targ = getclient(arg4);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Cmd(arg3);
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg4);
					return #TRUE;
				}				 
			}
			else if (!strcasecmp(arg2,"check")) // Check
			{
				if (num_args == 2)
				{
					if (!self.admin_kick)
					{
						CmdHelp(#CMDHELP_ADMIN_CHECK);
						return #TRUE;
					}
					else
					{
						Admin_Check();
						return #TRUE;
					}
				}

				// Parse Given client argument
				targ = getclient(arg3);
				if (targ)
				{
					self.admin_kick = targ;
					Admin_Check();
					return #TRUE;
				}
				else
				{
					CmdClientErr(arg3);
					return #TRUE;
				}

			}
			else if (!strcasecmp(arg2,"setleft")) // SetLeft (adjusts timelimit cvar to match the specified time left)
			{
				if (num_args == 2)
				{
					CmdHelp(#CMDHELP_ADMIN_SETLEFT);
					return #TRUE;					
				}

				local float desiredleft, fresult, minselapsed;
				local string result;

				desiredleft = stof(arg3);

				if (desiredleft < 0) // sanity check
					desiredleft = 0;

				minselapsed = (timelimit - time)/60;
				fresult = desiredleft + ((timelimit/60) - minselapsed);

				if (fresult < 0) // sanity check
					fresult = 0;

				result = ftos(fresult);

				cvar_set("timelimit",result);

				sprint(self,#PRINT_HIGH,"Adjusting time limit for ", arg3, " minutes left, resulting in a ", result," timelimit cvar value on the server\n"); 

				return #TRUE;
			}
			else if (!strcasecmp(arg2,"stuff")) // Stuff
			{
				if (num_args == 2)
				{
					sprint(self,#PRINT_HIGH,"Syntax: cmd admin stuff disable|enable|makefree|delfree (item) (page) [permanent]\n");
					return #TRUE;
				}

				if (!strcasecmp(arg3,"disable"))
				{
					if (num_args < 5)
					{
						sprint(self,#PRINT_HIGH,"You need to specify a page and item number!\n");
						return #TRUE;
					}

					tmpf = stof(arg4);
					tmpf2 = stof(arg5);

					if (tmpf2 < 1 || tmpf2 > 15 || tmpf < 1 || tmpf > 7)
					{
						sprint(self,#PRINT_HIGH,"Invalid page/item specified!\n");
						return #TRUE;
					}

					sprint(self,#PRINT_HIGH,"Item ",arg4," in page ",arg5," has been disabled");

					if (!(strcasecmp(arg6,"perm")) || !(strcasecmp(arg6,"permanent")))
					{
						sprint(self,#PRINT_HIGH," permanently");
						tmpf = DisableItem(tmpf,tmpf2,#TRUE);
					}
					else
						tmpf = DisableItem(tmpf,tmpf2,#FALSE);

					if (tmpf)
						sprint(self,#PRINT_HIGH,".\n");
					else
						sprint(self,#PRINT_HIGH," (no change).\n");
						
					return #TRUE;					 
				}
				else if(!strcasecmp(arg3,"enable"))
				{
					if (num_args < 5)
					{
						if (num_args == 4)
						if (!strcasecmp(arg4,"all"))
						{
							if (disabledstuff1 | disabledstuff2 | disabledstuff3 | disabledstuff4 | disabledstuff5)
							{
								disabledstuff1 = disabledstuff2 = disabledstuff3 = disabledstuff4 = disabledstuff5 = 0;
								sprint(self,#PRINT_HIGH,"All items have been enabled.\n");
							}
							else
								sprint(self,#PRINT_HIGH,"No items disabled currently!\n");
							
							return #TRUE;
						}

						sprint(self,#PRINT_HIGH,"You need to specify a page and item number!\n");
						return #TRUE;
					}

					tmpf = stof(arg4);
					tmpf2 = stof(arg5);

					if (tmpf2 < 1 || tmpf2 > 15 || tmpf < 1 || tmpf > 7)
					{
						sprint(self,#PRINT_HIGH,"Invalid page/item specified!\n");
						return #TRUE;
					}

					sprint(self,#PRINT_HIGH,"Item ",arg4," in page ",arg5," has been enabled");

					if (!(strcasecmp(arg6,"perm")) || !(strcasecmp(arg6,"permanent")))
					{
						sprint(self,#PRINT_HIGH," permanently");
						tmpf = EnableItem(tmpf,tmpf2,#TRUE);
					}
					else
						tmpf = EnableItem(tmpf,tmpf2,#FALSE);

					if (tmpf)
						sprint(self,#PRINT_HIGH,".\n");
					else
						sprint(self,#PRINT_HIGH," (no change).\n");

					return #TRUE;
				}
				else if(!strcasecmp(arg3,"makefree"))
				{
					if (num_args < 5)
					{
						sprint(self,#PRINT_HIGH,"You need to specify a page and item number!\n");
						return #TRUE;
					}

					tmpf = stof(arg4);
					tmpf2 = stof(arg5);

					if (tmpf2 < 1 || tmpf2 > 15 || tmpf < 1 || tmpf > 7)
					{
						sprint(self,#PRINT_HIGH,"Invalid page/item specified!\n");
						return #TRUE;
					}

					sprint(self,#PRINT_HIGH,"Item ",arg4," in page ",arg5," is now free");

					if (!(strcasecmp(arg6,"perm")) || !(strcasecmp(arg6,"permanent")))
					{
						sprint(self,#PRINT_HIGH," permanently");
						tmpf = MakeFree(tmpf,tmpf2,#TRUE);
					}
					else
						tmpf = MakeFree(tmpf,tmpf2,#FALSE);

					if (tmpf)
						sprint(self,#PRINT_HIGH,".\n");
					else
						sprint(self,#PRINT_HIGH," (no change).\n");
						
					return #TRUE;
				}
				else if(!strcasecmp(arg3,"delfree"))
				{
					if (num_args < 5)
					{
						if (num_args == 4)
						if (!strcasecmp(arg4,"all"))
						{
							if (givenstuff1 | givenstuff2 | givenstuff3 | givenstuff4 | givenstuff5)
							{
								givenstuff1 = givenstuff2 = givenstuff3 = givenstuff4 = givenstuff5 = 0;
								sprint(self,#PRINT_HIGH,"All free items removed.\n");
							}
							else
								sprint(self,#PRINT_HIGH,"No free items currently!\n");
							
							return #TRUE;
						}

						sprint(self,#PRINT_HIGH,"You need to specify a page and item number!\n");
						return #TRUE;
					}

					tmpf = stof(arg4);
					tmpf2 = stof(arg5);

					if (tmpf2 < 1 || tmpf2 > 15 || tmpf < 1 || tmpf > 7)
					{
						sprint(self,#PRINT_HIGH,"Invalid page/item specified!\n");
						return #TRUE;
					}

					sprint(self,#PRINT_HIGH,"Item ",arg4," in page ",arg5," has been removed from free items");

					if (!(strcasecmp(arg6,"perm")) || !(strcasecmp(arg6,"permanent")))
					{
						sprint(self,#PRINT_HIGH," permanently");
						tmpf = DelFree(tmpf,tmpf2,#TRUE);
					}
					else
						tmpf = DelFree(tmpf,tmpf2,#FALSE);

					if (tmpf)
						sprint(self,#PRINT_HIGH,".\n");
					else
						sprint(self,#PRINT_HIGH," (no change).\n");

					return #TRUE;
				}

				return #TRUE;
			}
		}

		// non-valid admin command 
		CmdBadArg("¡‰ÌÈÓ: Bad admin command ¢",arg2,"¢ passed in!\nType ¢cmd help admin¢ to see possible admin commands.\n");
		return #TRUE;
	}
	else if (!strcasecmp(arg1,"help")) // HELP
	{
		// Main help (no argument)
		if (num_args == 1)
		{
			CmdHelp(#CMDHELP_DEFAULT);
			return #TRUE;
		}
		
		// help items
		/*if (!strcasecmp(arg2,"build"))
		{
			CmdHelp(#CMDHELP_BUILD);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"summon"))
		{
			CmdHelp(#CMDHELP_SUMMON);
			return #TRUE;
		}*/

		if (!strcasecmp(arg2,"maplist"))
		{
			CmdHelp(#CMDHELP_MAPLIST);
			return #TRUE;
		}

		if (!strcasecmp(arg2,"version") || !strcasecmp(arg2,"ver"))
		{
			CmdHelp(#CMDHELP_VERSION);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"time"))
		{
			CmdHelp(#CMDHELP_TIME);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"special"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_SPECIAL);
				return #TRUE;
			}

			if (!strcasecmp(arg3,"getlit"))
			{
				CmdHelp(#CMDHELP_GETLIT);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"info"))
			{
				CmdHelp(#CMDHELP_INFO);
				return #TRUE;
			}

			CmdBadArg("»ÂÏ: Invalid special command ¢",arg3,"¢ passed in!\nType ¢cmd help special¢ to see possible commands.\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"cheater"))
		{
			CmdHelp(#CMDHELP_CHEATER);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"game"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_GAME);
				return #TRUE;
			}

			if (!strcasecmp(arg3,"build"))
			{
				CmdHelp(#CMDHELP_BUILD);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"sname"))
			{
				CmdHelp(#CMDHELP_SNAME);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"drop"))
			{
				CmdHelp(#CMDHELP_DROP);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"disguise"))
			{
				CmdHelp(#CMDHELP_DISGUISE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"weapon"))
			{
				CmdHelp(#CMDHELP_WEAPON);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"settings"))
			{
				CmdHelp(#CMDHELP_SETTINGS);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"score"))
			{
				CmdHelp(#CMDHELP_SCORE);
				return #TRUE;
			}

			// Unknown game command help request
			CmdBadArg("»ÂÏ: Invalid game command ¢",arg3,"¢ passed in!\nType ¢cmd help game¢ to see possible commands.\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"vote"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_VOTE);
				return #TRUE;
			}

			if (!strcasecmp(arg3,"map"))
			{
				CmdHelp(#CMDHELP_MAP);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"nextmap"))
			{
				CmdHelp(#CMDHELP_NEXTMAP);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"kick"))
			{
				CmdHelp(#CMDHELP_KICK);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"ban"))
			{
				CmdHelp(#CMDHELP_BAN);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"cuff"))
			{
				CmdHelp(#CMDHELP_CUFF);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"curse"))
			{
				CmdHelp(#CMDHELP_CURSE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"mute"))
			{
				CmdHelp(#CMDHELP_MUTE);
				return #TRUE;
			}

			else if (!strcasecmp(arg3,"timelimit"))
			{
				CmdHelp(#CMDHELP_TIMELIMIT);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"extend"))
			{
				CmdHelp(#CMDHELP_EXTEND);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"shrink"))
			{
				CmdHelp(#CMDHELP_SHRINK);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"misc"))
			{
				CmdHelp(#CMDHELP_MISC);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"use")) // STAL: help for the ported use vote
			{
				CmdMsg("Aim at a door, plat, train or button and type cmd vote use to vote to work it.\n");
				return #TRUE;
			}

			// Unknown vote command help request
			CmdBadArg("»ÂÏ: Invalid vote command ¢",arg3,"¢ passed in!\nType ¢cmd help vote¢ to see possible commands.\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"admin"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_ADMIN);
				return #TRUE;
			}

			if (!strcasecmp(arg3,"login"))
			{
				CmdHelp(#CMDHELP_ADMIN_LOGIN);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"logout"))
			{
				CmdHelp(#CMDHELP_ADMIN_LOGOUT);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"online"))
			{
				CmdHelp(#CMDHELP_ADMIN_ONLINE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"ceasefire"))
			{
				CmdHelp(#CMDHELP_ADMIN_CEASEFIRE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"get"))
			{
				CmdHelp(#CMDHELP_ADMIN_GET);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"kick"))
			{
				CmdHelp(#CMDHELP_ADMIN_KICK);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"ban"))
			{
				CmdHelp(#CMDHELP_ADMIN_BAN);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"mute"))
			{
				CmdHelp(#CMDHELP_ADMIN_MUTE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"curse"))
			{
				CmdHelp(#CMDHELP_ADMIN_CURSE);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"team"))
			{
				CmdHelp(#CMDHELP_ADMIN_TEAM);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"cmnd"))
			{
				CmdHelp(#CMDHELP_ADMIN_CMND);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"cuff"))
			{
				CmdHelp(#CMDHELP_ADMIN_CUFF);
				return #TRUE;
			}

			else if (!strcasecmp(arg3,"setleft"))
			{
				CmdHelp(#CMDHELP_ADMIN_SETLEFT);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"setnext"))
			{
				CmdMsg("Sets the next map. Syntax: cmd admin setnext (MapName)\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"mask"))
			{
				CmdMsg("Sets the friends of a team: 1 blue, 2 red, 4 yellow, 8 green, added up. Syntax: cmd admin mask (team) (bit-mask)\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"pm"))
			{
				CmdMsg("Sends a private message. Syntax: cmd admin pm \"quoted text\" [user]\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"endvote"))
			{
				CmdMsg("Cancels the vote in progress, if any.\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"geterror"))
			{
				CmdMsg("Downloads crashes.log, the errors that stopped the server.\n");
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"use")) // STAL: help for the ported admin use
			{
				CmdMsg("Aim at a door, plat, train or button and type cmd admin use to work it.\n");
				return #TRUE;
			}

			// Unknown admin command help request
			CmdBadArg("»ÂÏ: Invalid admin command ¢",arg3,"¢ passed in!\nType ¢cmd help admin¢ to see possible commands.\n");
			return #TRUE;
		}

		// Unknown command help request
		CmdBadArg("»ÂÏ: Unknown command ¢",arg2,"¢ passed in!\nType ¢cmd help¢ to see possible commands.\n");
		return #TRUE;
	}
	else if (!strcasecmp("cheater",arg1))
	{
		// If this player is muted, go away
		if (mutedtime(self))
		{
			CmdMsg("Don't spam the server, please.\n");
			return #TRUE;
		}

		// Extra anti-spam safety
		if (!MonsterNameAllowed())
			return #TRUE;
		
		if (num_args == 1) // no arguments?
		{
			CmdHelp(#CMDHELP_CHEATER); // then show help
			return #TRUE;
		}

		targ = getclient(arg2);
		if (targ)
		{
			#ifndef VOTING_TEST
			if (targ == self)
			{
				CmdMsg("You want to accuse yourself of cheating? weird..\n");
				return #TRUE;
			}
			#endif

			if (targ.classname != "player")
			{
				CmdMsg("You can only accuse of cheating a player!\n");
				return #TRUE;
			}
			
			RPrint(self.netname);
			RPrint(" accuses ");
			RPrint(targ.netname);
			if (num_args == 2)
				RPrint(" of cheating\n");
			else
			{
				RPrint(" of cheating. Reason:\n");
				RPrint(arg3);
				RPrint("\n");
			}
			
			bprint(#PRINT_HIGH,"®logged© ");
			bprint(#PRINT_HIGH,self.netname);
			bprint(#PRINT_HIGH," accuses ");
			bprint(#PRINT_HIGH,targ.netname);

			if (num_args == 2)
				bprint(#PRINT_HIGH," of √»≈¡‘…Œ«!\n");
			else
			{
				bprint(#PRINT_HIGH," of √»≈¡‘…Œ«!\n“Â·ÛÔÓ/Û: ");
				bprint(#PRINT_HIGH,arg3);
				bprint(#PRINT_HIGH,"\n");
			}

			st = GetClientDescription(targ);

			bprint(#PRINT_HIGH,"[",targ.netname," claims to be using ",st,"]\n");

			BroadcastSound("zombie/z_hit");
			putsaytime(self);
			return #TRUE;
		}
		else
		{
			CmdClientErr(arg2);
			return #TRUE;
		}		 
	}
	else if (!strcasecmp("vote",arg1))
	{
		if (num_args == 1)
		{
			CmdHelp(#CMDHELP_VOTE);
			return #TRUE;
		}

		if (mutedtime(self))
		{
			CmdMsg("You are muted, unable to vote!\n");
			return #TRUE;
		}		 

		// June 2023 - Disallow start voting for suspicious ip's
		if (self.cutf2_flags & #CUTF2_SUSPICIOUS)
		{
			sprint(self,#PRINT_HIGH,"You can't vote from several clients!\n");
			return #TRUE;
		}

		// December 2023 - Anyone doubts I'm for democracy?
		if (!strcasecmp("misc", arg2))
		{
			CommandToStartMiscVote(arg3, arg4);
			return #TRUE;
		}
		// End December 2023

		// May 2023
		if (!strcasecmp("timelimit", arg2) || !strcasecmp("time", arg2))
		{
			if (num_args == 2)
			//	Start_TimeChange_Vote(#VOTE_TIMELIMIT, -1); // -1 means default use
				sprint(self,#PRINT_HIGH,"You must specify a desired timelimit for the voting!\n");
			else
			{
				tmpf = stof(arg3);
				Start_TimeChange_Vote(#VOTE_TIMELIMIT, tmpf);
			}

			return #TRUE;
		}
		else if (!strcasecmp("extend", arg2))
		{
			if (num_args == 2)
				Start_TimeChange_Vote(#VOTE_EXTEND, -1); // -1 means default use
			else
			{
				tmpf = stof(arg3);
				Start_TimeChange_Vote(#VOTE_EXTEND, tmpf);
			}

			return #TRUE;
		}
		else if (!strcasecmp("shrink", arg2))
		{
			if (num_args == 2)
				Start_TimeChange_Vote(#VOTE_SHRINK, -1); // -1 means default use
			else
			{
				tmpf = stof(arg3);
				Start_TimeChange_Vote(#VOTE_SHRINK, tmpf);
			}

			return #TRUE;
		}

		if (!strcasecmp("nextmap",arg2))
		{
			if (num_args == 2 || arg3 == "")
			{	
				CmdHelp(#CMDHELP_NEXTMAP);
				return #TRUE;
			}

			if (HisMapVoteAllowed())
			{
				if (self.increase_team1 < #CMD_MAX_MAPREQUESTS)
				{
					if (validatemap(arg3))
					{	
						if (arg4 != "") // PZ - begin AGR code
						{	
							if (!strcasecmp(arg4, "neo"))
								self.group_no = 2; // next map in Neo mode
							else if (!strcasecmp(arg4, "agr"))
								self.group_no = 4; // next map in AGR mode
							else
							{
								sprint3(self, #PRINT_HIGH, "Unrecognized command argument: ", arg4, "\n");
								return #TRUE;
							}
						}
						else			// PZ - end AGR code
							self.group_no = 0; // next map mode 

						StartVoteMap(0,arg3);						 
						return #TRUE;
					}
					else
					{
						sprint(self,#PRINT_HIGH,"The server doesn't have the ¢");
						sprint(self,#PRINT_HIGH,arg3);
						sprint(self,#PRINT_HIGH,"¢ map\n");
					}

					self.increase_team1 = self.increase_team1 + 1;
					return #TRUE;
				}
				else
				{
					st = ftos(#CMD_MAX_MAPREQUESTS);
					st = strcat("Only ",st);
					st = strcat(st," custom map requests per game is allowed, sorry\n");
					CmdMsg(st);
					return #TRUE;
				}
			}
			else
				return #TRUE;
		}
		else if (!strcasecmp("map",arg2))
		{
			if (num_args == 2 || arg3 == "")
			{	
				CmdHelp(#CMDHELP_MAP);
				return #TRUE;
			}			 

			if (HisMapVoteAllowed())
			{
				if (self.increase_team1 < #CMD_MAX_MAPREQUESTS)
				{
					if (validatemap(arg3))
					{
						if (arg4 != "") // PZ - begin AGR code
						{
							if (!strcasecmp(arg4, "neo"))
								self.group_no = 3; // switch map in Neo mode
							else if (!strcasecmp(arg4, "agr"))
								self.group_no = 5; // switch map in AGR mode
							else
							{
								sprint3(self, #PRINT_HIGH, "Unrecognized command argument: ", arg4, "\n");
								return #TRUE;
							}
						}
						else			// PZ - end AGR code
							self.group_no = 1; // switch to mode											 
						StartVoteMap(0,arg3);						 
						return #TRUE;
					}
					else
					{
						sprint(self,#PRINT_HIGH,"The server doesn't have the ¢");
						sprint(self,#PRINT_HIGH,arg3);
						sprint(self,#PRINT_HIGH,"¢ map\n");
					}

					self.increase_team1 = self.increase_team1 + 1;
					return #TRUE;
				}
				else
				{
					st = ftos(#CMD_MAX_MAPREQUESTS);
					st = strcat("Only ",st);
					st = strcat(st," custom map requests per game is allowed, sorry\n");
					CmdMsg(st);
					return #TRUE;
				}
			}
			else
				return #TRUE;
		}
		else if (!strcasecmp(arg2,"kick"))
		{
			if (num_args == 2)
			{	
				CmdHelp(#CMDHELP_KICK);
				return #TRUE;
			}

			targ = getclient(arg3);

			if (targ)
			{
				self.admin_kick = targ;
				self.g_a = #PUNISH_KICK;

				if (HisPunishmentAllowed())
					StartPunishmentVote();
				
				return #TRUE;
			}
			else
			{
				CmdClientErr(arg3);
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"curse"))
		{
			if (num_args == 2)
			{	
				CmdHelp(#CMDHELP_CURSE);
				return #TRUE;
			}

			targ = getclient(arg3);

			if (targ)
			{
				self.admin_kick = targ;
				self.g_a = #PUNISH_CURSE;

				if (HisPunishmentAllowed())
					StartPunishmentVote();
				
				return #TRUE;
			}
			else
			{
				CmdClientErr(arg3);
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"mute"))
		{
			if (num_args == 2)
			{	
				CmdHelp(#CMDHELP_MUTE);
				return #TRUE;
			}

			targ = getclient(arg3);

			if (targ)
			{
				self.admin_kick = targ;
				self.g_a = #PUNISH_MUTE;

				if (HisPunishmentAllowed())
					StartPunishmentVote();
				
				return #TRUE;
			}
			else
			{
				CmdClientErr(arg3);
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"cuff"))
		{
			if (num_args == 2)
			{	
				CmdHelp(#CMDHELP_CUFF);
				return #TRUE;
			}

			targ = getclient(arg3);

			if (targ)
			{
				self.admin_kick = targ;
				self.g_a = #PUNISH_CUFF;

				if (HisPunishmentAllowed())
					StartPunishmentVote();
				
				return #TRUE;
			}
			else
			{
				CmdClientErr(arg3);
				return #TRUE;
			}
		}
		else if (!strcasecmp(arg2,"ban"))
		{
			if (num_args == 2)
			{	
				CmdHelp(#CMDHELP_BAN);
				return #TRUE;
			}

			targ = getclient(arg3);

			if (targ)
			{
				self.admin_kick = targ;
				self.g_a = #PUNISH_BAN;

				if (HisPunishmentAllowed())
					StartPunishmentVote();
				
				return #TRUE;
			}
			else
			{
				CmdClientErr(arg3);
				return #TRUE;
			}
		}

		else if ( !strcasecmp( arg2, "use" ) ) {
			if (self.goal_no > time) // STAL backport: the per-user vote delay
				CmdMsg("You just have ran a vote!\n");
			else if ( IsVoteAllowedGeneric() )
				StartUseObjectVote ();
			return #TRUE;
		}

		// Unknown vote command
		CmdBadArg("÷ÔÙÂ: Unknown vote command ¢",arg2,"¢ passed in!\nType ¢cmd help vote¢ to see possible commands.\n");
		return #TRUE;
	}
	else if (!strcasecmp(arg1,"special"))
	{
		if (num_args == 1)
		{
			CmdHelp(#CMDHELP_SPECIAL);
			return #TRUE;
		}

		if (!strcasecmp(arg2,"getlit"))
		{
			if (self.cltype != #CLTYPE_PROZACQW && self.cltype != #CLTYPE_FUHQUAKE && self.cltype != #CLTYPE_AMFQUAKE)
			{
				CmdMsg("You must use a coloured lighting capable and compatible client to use this feature, sorry!\n");
				return #TRUE;
			}

			if (validatelit())
			{
				sprint(self,#PRINT_HIGH,"Attempting to download coloured lighting file for the map...\n");
				stuffcmd(self,"download maps/");
				stuffcmd(self,mapname);
				stuffcmd(self,".lit\n");
			}
			else
			{
				CmdMsg("The server doesn't have a coloured lighting file for this map!\n");
			}

			return #TRUE;
		}
		else if (!strcasecmp(arg2,"getsky"))
		{
			if (self.cltype != #CLTYPE_PROZACQW)
			{
				CmdMsg("Feature not compatible with your client, sorry!\n");	
				return #TRUE;
			}

			CmdMsg("Still unimplemented, sorry!\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"gethrt"))
		{
			if (self.cltype != #CLTYPE_PROZACQW)
			{
				CmdMsg("Feature not compatible with your client, sorry!\n");	
				return #TRUE;
			}

			CmdMsg("Still unimplemented, sorry!\n");
			return #TRUE;
		}
		
		else if (!strcasecmp(arg2,"info"))
		{
			sprint(self,#PRINT_HIGH,"\nQuerying server for any map \"extra\" files:\n");
			local float haslit, hassky, hashrt;

			haslit = validatelit();
			hassky = validatesky();
			hashrt = validatehrt();

			if (!haslit && !hassky && !hashrt)
			{
				sprint(self,#PRINT_HIGH,"No additional map files available at the moment.\n");
			}
			else
			{
				if (haslit)
				{
					sprint(self,#PRINT_HIGH,"Coloured lighting Ã…‘ file is available (type \"cmd special GetLIT\" to start downloading it).\n");
				}

				if (hassky)
				{
					if (self.cltype != #CLTYPE_PROZACQW)
					{
						sprint(self,#PRINT_HIGH,"Sky-Box texture packed ”ÀŸ file is available for this map, but you need client support to load or download it.\n");
					}
					else
					{
						sprint(self,#PRINT_HIGH,"Sky-Box ”ÀŸ file is available.\n");
					}
				}

				if (hashrt)
				{
					if (self.cltype != #CLTYPE_PROZACQW)
					{
						sprint(self,#PRINT_HIGH,"High Resolution Textures »“‘ packed file is available for this map, but you need client support to load or download it.\n");
					}
					else
					{
						sprint(self,#PRINT_HIGH,"High Resolution Textures »“‘ file is available.\n");
					}
				}
			}

			sprint(self,#PRINT_HIGH,"\n");

			return #TRUE;
		}
		
		// Unknown/invalid special command
		CmdBadArg("”Â„È·Ï: Unknown special command ¢",arg2,"¢ passed in!\nType ¢cmd help special¢ to see possible commands.\n");
		return #TRUE;
	}

	// if we are an spectator, go away.. (return FALSE --> will make server display error to client)
	if (self.classname != "player")
		return #FALSE;

	// Player-only commands:
	if (!strcasecmp(arg1, "game"))
	{
		if (num_args == 1)
		{
			CmdHelp(#CMDHELP_GAME);
			return #TRUE;
		}

		if (!strcasecmp(arg2,"drop"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_DROP);
				return #TRUE;
			}

			if (!strcasecmp(arg3,"items"))
			{				 
				tmpf = TeamFortress_DropItems();
				
				if (tmpf == 0)
					CmdMsg("You have no items to drop!\n");
				else
				{					 
					if (tmpf > 1)
					{	st = ftos(tmpf);
						st = strcat("You have dropped ",st);
						st = strcat(st," items.\n");
					}
					else
						st = "You have dropped one item.\n";
					
					CmdMsg(st);
				}

				return #TRUE;
			}
			else if (!strcasecmp(arg3,"runes"))
			{
				// Neo mode
				if (neo)
				{
					CmdMsg("This command is disabled in Neo mode.\n");
					return #TRUE;
				}

				if (self.#runes == 0)
				{
					CmdMsg("You have no runes to drop!\n");
					return #TRUE;
				}

				PlayerDropRunes(self);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"rune"))
			{
				// Neo mode
				if (neo)
				{
					CmdMsg("This command is disabled in Neo mode.\n");
					return #TRUE;
				}

				if (num_args == 3)
				{
					CmdMsg("You should specify which rune to drop!\n");
					return #TRUE;
				}

				tmpf = floor(stof(arg4));

				if (tmpf < 1 || tmpf > 4)
				{
					CmdMsg("Valid rune numbers are from 1 to 4!\n");
					return #TRUE;
				}

				if (DropSpecificRune(self,tmpf))
					return #TRUE;
				else
				{
					CmdMsg("You do not have that rune!\n");
					return #TRUE;
				}
			}
		}		 
		else if (!strcasecmp(arg2,"delmini")) // April 2021
		{
			if (num_args == 2) // No arguments, destroy any turret of our own
			{
				if (!DelMiniTurret(-1))
				{
					sprint(self,#PRINT_HIGH,"You have no mini-turrets up!\n");
					return #TRUE;
				}
				else
				{
					sprint(self,#PRINT_HIGH,"You detonate your mini-turret\n");
					return #TRUE;				
				}
			}
			
			tmpf = floor(stof(arg3));

			if (tmpf < 0 || tmpf > 2)
			{	
				sprint(self,#PRINT_HIGH,"Invalid mini-turret ID argument! Valid values are 0, 1 or 2\n");
				return #TRUE;
			}

			if (DelMiniTurret(tmpf))
			{
				sprint(self,#PRINT_HIGH,"You detonate your mini-turret\n");
				return #TRUE;				
			}
			else
			{
				sprint(self,#PRINT_HIGH,"You don't have any mini-turret of that kind up!\n");
				return #TRUE;				
			}

			return #TRUE;
		}
		else if (!strcasecmp(arg2,"disguise"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_DISGUISE);
				return #TRUE;
			}

			if (!SelfIsInValidState(#FALSE,#TRUE,#FALSE,#FALSE,#FALSE))
			{
				CmdMsg("Command not available in your current game state!\n");
				return #TRUE;
			}

			if (!(self.cutf_items & #CUTF_SPY_KIT))
			{
				CmdMsg("You are no Spy class and don't have the spy-kit either!\n");
				return #TRUE;
			}			

			if (number_of_teams != 2 || teamplay == 0 || self.team_no == 0)
			{
				CmdMsg("This command only works on maps with 2 teams!\n");
				return #TRUE;
			}

			if (num_args > 3)
			{
				CmdMsg("Error on 'ƒÈÛÁıÈÛÂ' command. Too many arguments passed in!\n");
				return #TRUE;
			}

			if (!strcasecmp(arg3, "scout"))
				tmpf2 = 1;
			else if (!strcasecmp(arg3, "sniper"))
				tmpf2 = 2;
			else if (!strcasecmp(arg3, "soldier"))
				tmpf2 = 3;
			else if (!strcasecmp(arg3, "demo") || !strcasecmp(arg3, "demoman"))
				tmpf2 = 4;
			else if (!strcasecmp(arg3, "medic"))
				tmpf2 = 5;
			else if (!strcasecmp(arg3, "hwguy"))
				tmpf2 = 6;
			else if (!strcasecmp(arg3, "pyro"))
				tmpf2 = 7;
			else if (!strcasecmp(arg3, "spy"))
				tmpf2 = 8;
			else if (!strcasecmp(arg3, "engineer"))
				tmpf2 = 9;
			else
			{
				CmdBadArg("ƒÈÛÁıÈÛÂ: Wrong class-name ¢",arg3,"¢ passed in!\nUse ¢cmd help game disguise¢ to see possible choices.\n");
				return #TRUE;
			}

			if (self.effects & (#EF_DIMLIGHT | #EF_BRIGHTLIGHT))
			{
				CmdMsg("You can't go undercover while glowing.\n");
				return #TRUE;
			}
			if (self.is_unabletospy == 1 || invis_only == #TRUE) // STAL backport: no disguises then
			{
				CmdMsg( "You can't go undercover right now.\n");
				return #TRUE;
			}			

			if (self.is_undercover == 2)
			{
				CmdMsg("Already disguising!\n");
				return #TRUE;
			}

			local float action, disdelay;
			action = 0;
			disdelay = 0;

			if (self.undercover_team == 0) // No undercover color
			{
				if (self.team_no == 1) // We are blue, turning red
					tmpf = 2;
				else if (self.team_no == 2) // We are red, turning blue
					tmpf = 1;

				action = action | 1;
				disdelay = #PC_SPY_GO_UNDERCOVER_TIME;
			}
			
			if (self.playerclass == #PC_SPY && tmpf2 == #PC_SPY && self.undercover_skin != #PC_SPY)
			{
				sprint (self, #PRINT_HIGH, "Skin reset.\n");
				self.undercover_skin = 0;
				TeamFortress_SetSkin(self);
			}
			else if (self.undercover_skin != tmpf2)
			{
				action = action | 2;
				disdelay = disdelay + #PC_SPY_GO_UNDERCOVER_TIME;
			}

			if (!action)
			{
				CmdMsg("No changes on disguise.\n");
				return #TRUE;
			}
			
			if ((action & 3) == 3) // Both skin/class and team/color
			{
				sprint(self, #PRINT_HIGH, "Going undercover... (disguising both class and to enemy's color)\n");
			}
			else if (action & 2) // skin/class only
			{
				st = TeamFortress_GetClassName(tmpf2);
				sprint(self, #PRINT_HIGH, "Going undercover... (disguising to ", st, " class only)\n");
			}
			else // Should be team/color only then..
			{
				st = GetTrueTeamName(tmpf);
				sprint(self, #PRINT_HIGH, "Going undercover... (disguising to ", st, " team color only)\n");
			}

			self.is_undercover = 2;

			// Start a timer, which changes the spy's disguise (color and/or skin) to the chosen ones
			targ = spawn();
			targ.classname = "timer";
			targ.owner = self;
			targ.think = TeamFortress_SpyUndercoverThink;
			targ.nextthink = time + disdelay;
			
			// Are we changing color?
			if (action & 1)
				targ.team = tmpf;

			// Are we changing skin?
			if (action & 2)
				targ.skin = tmpf2;
		
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"build")) // BUILD
		{
			if (num_args == 2) // We didnt specify something to build
			{
				CmdHelp(#CMDHELP_BUILD); //..so show help
				return #TRUE;
			}

			// What should we build?
			if (!strcasecmp(arg3,"sentry"))
			{
				TeamFortress_Build(#BUILD_SENTRYGUN,1);
				return #TRUE;
			} 
			else if (!strcasecmp(arg3,"tesla"))
			{
				TeamFortress_Build(#BUILD_TESLA,1);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"sensor"))
			{
			// TODO    TeamFortress_Build(#BUILD_SENSOR);
				SBBuildSensor();
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"camera"))
			{
				TeamFortress_Build(#BUILD_SECURITY_CAMERA,1);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"teleporter"))
			{
				TeamFortress_Build(#BUILD_TELEPORTER,1);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"fieldgen"))
			{
				TeamFortress_Build(#BUILD_FIELDGEN,1);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"dispenser"))
			{
				TeamFortress_Build(#BUILD_DISPENSER,1);
				return #TRUE;
			}
			else if (!strcasecmp(arg3,"miniturret"))
			{
				BuildMiniImpulse();
				return #TRUE;
			}
			
			// Not a valid item to build
			CmdBadArg("¬ıÈÏ‰: Bad item ¢",arg3,"¢ passed in!\nUse ¢cmd help game build¢ to see possible choices.\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"settings"))
		{
			PrintGameSettings(#FALSE);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"score"))
		{
			local float score;
			local string tstr;
			local string descscore;
			score = GetPersonalScore(self);

			tstr = ftos(score);

			if (score <= #CROWD_LAME_BELOW)
			{
				tstr = colstr(tstr, #COLSTR_RED);
				descscore = "®lame score!©";
				#ifdef CROWDY_SOUNDS
				local float volsnd;
				volsnd = GetVolumeForCrowdReaction(score);
				PlayClientSoundEx(self, "crowd/boo.wav",volsnd);
				#endif
			}
			else if (score >= #CROWD_COOL_ABOVE)
			{
				tstr = colstr(tstr, #COLSTR_NUMBER);
				descscore = "®cool score!©";
				#ifdef CROWDY_SOUNDS
				local float volsnd;
				volsnd = GetVolumeForCrowdReaction(score);
				PlayClientSoundEx(self, "crowd/ovation.wav",volsnd);
				#endif
			}
			else
				descscore = "®not relevant©";

			local string todisp;
			todisp = strcat("ŸÔıÚ „ıÚÚÂÓÙ Á·ÌÂ ˆ·Ïı·ÙÈÔÓ ÈÛ: ",tstr);
			todisp = strcat(todisp," ");
			todisp = strcat(todisp,descscore);
			todisp = strcat(todisp,"\n");

			//CmdMsg(todisp);
			sprint(self,#PRINT_HIGH,todisp);
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"sname"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_SNAME);
				return #TRUE;
			}

			tmpf = stof(arg3);
			tmpf = rint(tmpf);

			if (tmpf < 1 || tmpf > 3)
			{
				CmdBadArg("”Œ·ÌÂ: Bad name slot ¢",arg3,"¢ specified!\nUse ¢cmd help game sname¢ to see syntax.\n");
				return #TRUE;
			}
			
			if (num_args == 3) // Display name?
			{
				if (tmpf == 1)
				{
					if (self.#sname1 == "")
					{
						CmdMsg("No custom name on slot 1\n");	 
						return #TRUE;
					}
					else
					{
						st = strcat("SName 1 is: ",self.#sname1);
						st = strcat(st,"\n");
						CmdMsg(st);
						return #TRUE;
					}
				}
				else if (tmpf == 2)
				{
					if (self.#sname2 == "")
					{
						CmdMsg("No custom name on slot 2\n");	 
						return #TRUE;
					}
					else
					{
						st = strcat("SName 2 is: ",self.#sname2);
						st = strcat(st,"\n");
						CmdMsg(st);
						return #TRUE;
					}
				}
				else if (tmpf == 3)
				{
					if (self.#sname3 == "")
					{
						CmdMsg("No custom name on slot 3\n");	 
						return #TRUE;
					}
					else
					{
						st = strcat("SName 3 is: ",self.#sname3);
						st = strcat(st,"\n");
						CmdMsg(st);
						return #TRUE;
					}
				}
			}

			// Check for valid string length
			if (strlen(arg4) > #MAX_SNAME_LEN)
			{			
				CmdMsg("Custom name too long! (maximum is #MAX_SNAME_LEN chars)\n");
				return #TRUE;
			}

			// We should set the name then
			if (tmpf == 1)
			{				
				if (arg4 == "") // Empty string as name argument
				{
					if (self.#sname1 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 1 has been removed.\n");
						
						if (self.demon_one != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_one.increase_team2 = GetNameType(self,0,#TRUE); // default name type
							MakeMonsterName(self.demon_one);
							
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_one);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname1);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,self.demon_one.netname);
								bprint(#PRINT_HIGH,"\n");
							}
						}						 
						
						delstr(self.#sname1);						 
						self.#sname1 = "";
					}
					else
						CmdMsg("Custom name 1 is already empty!\n");
				}
				else // String with something as name argument
				{
					if (self.#sname1 == arg4)
					{
						CmdMsg("No changes on custom name 1\n");
						return #TRUE;
					}
					
					if (self.#sname1 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 1 has been changed.\n");
						
						if (self.demon_one != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_one);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname1);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}						   

						delstr(self.#sname1);
						self.#sname1 = makestr(arg4);
					}
					else // no custom name currently..
					{
						sprint(self,#PRINT_HIGH,"Custom name 1 has been set.\n");

						if (self.demon_one != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_one.increase_team2 = 0; // custom name type

							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_one);								
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.demon_one.netname);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}												 

						self.#sname1 = makestr(arg4);
						
						if (self.demon_one != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
							self.demon_one.netname = self.#sname1;
					}
				}
			}
			else if (tmpf == 2)
			{
				if (arg4 == "") // Empty string as name argument
				{
					if (self.#sname2 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 2 has been removed.\n");
						
						if (self.demon_two != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_two.increase_team2 = GetNameType(self,1,#TRUE); // default name type
							MakeMonsterName(self.demon_two);
							
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_two);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname2);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,self.demon_two.netname);
								bprint(#PRINT_HIGH,"\n");
							}
						}						 
						
						delstr(self.#sname2);						 
						self.#sname2 = "";
					}
					else
						CmdMsg("Custom name 2 is already empty!\n");
				}
				else // String with something as name argument
				{
					if (self.#sname2 == arg4)
					{
						CmdMsg("No changes on custom name 2\n");
						return #TRUE;
					}

					if (self.#sname2 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 2 has been changed.\n");
						
						if (self.demon_two != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_two);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname2);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}

						delstr(self.#sname2);
						self.#sname2 = makestr(arg4);
					}
					else // no custom name currently..
					{
						sprint(self,#PRINT_HIGH,"Custom name 2 has been set.\n");

						if (self.demon_two != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_two.increase_team2 = 0; // custom name type

							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_two);								
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.demon_two.netname);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}												 

						self.#sname2 = makestr(arg4);
						
						if (self.demon_two != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
							self.demon_two.netname = self.#sname2;
					}
				}
			}
			else
			{
				if (arg4 == "") // Empty string as name argument
				{
					if (self.#sname3 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 3 has been removed.\n");
						
						if (self.demon_three != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_one.increase_team2 = GetNameType(self,2,#TRUE); // default name type
							MakeMonsterName(self.demon_three);
							
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_three);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname3);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,self.demon_three.netname);
								bprint(#PRINT_HIGH,"\n");
							}
						}						 
						
						delstr(self.#sname3);						 
						self.#sname3 = "";
					}
					else
						CmdMsg("Custom name 3 is already empty!\n");
				}
				else // String with something as name argument
				{
					if (self.#sname3 == arg4)
					{
						CmdMsg("No changes on custom name 3\n");
						return #TRUE;
					}

					if (self.#sname3 != "") // he has a custom name set
					{
						sprint(self,#PRINT_HIGH,"Custom name 3 has been changed.\n");
						
						if (self.demon_three != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_three);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.#sname3);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}

						delstr(self.#sname3);
						self.#sname3 = makestr(arg4);
					}
					else // no custom name currently..
					{
						sprint(self,#PRINT_HIGH,"Custom name 3 has been set.\n");

						if (self.demon_three != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
						{
							self.demon_three.increase_team2 = 0; // custom name type
							
							if (MonsterNameAllowed())
							if (!mutedtime(self))
							{
								st = GetMonsterName(self.demon_three);
								bprint(#PRINT_HIGH,"The ");
								bprint(#PRINT_HIGH,st);
								bprint(#PRINT_HIGH," ");
								bprint(#PRINT_HIGH,self.demon_three.netname);
								bprint(#PRINT_HIGH," (");
								bprint(#PRINT_HIGH,self.netname);
								bprint(#PRINT_HIGH,") is now known as ");
								bprint(#PRINT_HIGH,arg4);
								bprint(#PRINT_HIGH,"\n");
							}
						}												 

						self.#sname3 = makestr(arg4);
						
						if (self.demon_three != world && HasJob(self, #JOB_WARLOCK | #JOB_ARMY))
							self.demon_three.netname = self.#sname3;
					}
				}
			}

			return #TRUE;
		}

		else if(!strcasecmp(arg2,"weapon"))
		{
			if (num_args == 2)
			{
				CmdHelp(#CMDHELP_WEAPON);
				return #TRUE;
			}

			if (!SelfIsInValidState(#TRUE,#TRUE,#FALSE,#FALSE,#TRUE)) // Observers and people customizing
			{
				CmdMsg("Command not available in your current game state!\n");
				return #TRUE;
			}

			// STAL backport: CuTF 09 weapon keys refuse these too
			local float chaplaning;
			chaplaning = HasJobAndActive(self, #JOB_CHAPLAN);
			if (chaplaning || self.is_building || self.is_feigning || self.penance_time > time)
			{
				CmdMsg("Command not available in your current game state!\n");
				return #TRUE;
			}

			local float success, hasweapon, enoughammo;
			success = #FALSE;
			hasweapon = #TRUE;
			enoughammo = #TRUE;

			if (!strcasecmp(arg3,"hook") || !strcasecmp(arg3,"grapple"))
			{
				if (!(self.weapons_carried & #WEAP_HOOK))
					hasweapon = #FALSE;
				else
				{
					self.current_weapon = #WEAP_HOOK;
					success = #TRUE;
				}
			}
			else if (!strcasecmp(arg3,"medikit"))
			{
				if (!(self.weapons_carried & #WEAP_MEDIKIT))
					hasweapon = #FALSE;
				else
				{
					self.current_weapon = #WEAP_MEDIKIT;
					success = #TRUE;
				}
			}
			else if (!strcasecmp(arg3,"spanner"))
			{
				if (!(self.weapons_carried & #WEAP_SPANNER))
					hasweapon = #FALSE;
				else
				{
					self.current_weapon = #WEAP_SPANNER;
					success = #TRUE;
				}
			}
			else if (!strcasecmp(arg3,"axe")||!strcasecmp(arg3,"knife"))
			{
				if (!(self.weapons_carried & #WEAP_AXE)) // STAL backport: as CuTF 09 keys
					hasweapon = #FALSE;
				else
				{
					self.current_weapon = #WEAP_AXE;
					success = #TRUE;
				}				
			}
			else if (!strcasecmp(arg3,"rifle"))
			{
				if (!(self.weapons_carried & #WEAP_SNIPER_RIFLE))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_SNIPER_RIFLE;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"autorifle"))
			{
				if (!(self.weapons_carried & #WEAP_AUTO_RIFLE)) // STAL backport: its own weapon here
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_AUTO_RIFLE;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"plasmagun"))
			{
				if (!(self.weapons_carried & #WEAP_PLASMAGUN))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_PLASMAGUN;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"shotgun"))
			{
				if (!(self.weapons_carried & #WEAP_SHOTGUN))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_SHOTGUN;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"supershotgun"))
			{
				if (!(self.weapons_carried & #WEAP_SUPER_SHOTGUN))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 2)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_SUPER_SHOTGUN;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"nailgun"))
			{
				if (!(self.weapons_carried & #WEAP_NAILGUN))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_nails < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_NAILGUN;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"lightassault"))
			{
				if (!(self.weapons_carried & #WEAP_LIGHT_ASSAULT))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_LIGHT_ASSAULT;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"grenades"))
			{
				if (!(self.weapons_carried & #WEAP_GRENADE_LAUNCHER))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_rockets < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_GRENADE_LAUNCHER;
						self.weaponmode = #GL_NORMAL;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"pipes"))
			{
				if (!(self.weapons_carried & #WEAP_GRENADE_LAUNCHER))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_rockets < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_GRENADE_LAUNCHER;
						self.weaponmode = #GL_PIPEBOMB;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"flamethrower"))
			{
				if (!(self.weapons_carried & #WEAP_FLAMETHROWER))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_FLAMETHROWER;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"rocketlauncher"))
			{
				if (!(self.weapons_carried & #WEAP_ROCKET_LAUNCHER))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_rockets < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_ROCKET_LAUNCHER;
						self.cluster_mode = #FALSE;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"cluster"))
			{
				if (!(self.weapons_carried & #WEAP_ROCKET_LAUNCHER)||!(self.tf_items & #NIT_CLUSTER_ROCKETS))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_rockets < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_ROCKET_LAUNCHER;
						self.cluster_mode = #TRUE;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"incendiary"))
			{
				if (!(self.weapons_carried & #WEAP_INCENDIARY))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_rockets < 3) // STAL backport: as our keys
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_INCENDIARY;
						self.cluster_mode = #FALSE;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"assault"))
			{
				if (!(self.weapons_carried & #WEAP_ASSAULT_CANNON))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_shells < 1 || self.ammo_cells < 4)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_ASSAULT_CANNON;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"lightning"))
			{
				if (!(self.weapons_carried & #WEAP_LIGHTNING))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_LIGHTNING;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"daedalus"))
			{
				if (!(self.weapons_carried & #WEAP_DAEDALUS))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < 5)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_DAEDALUS;
						self.cluster_mode = #FALSE;
						success = #TRUE;
					}
				}
			}
			#ifdef ZG_GUN
			else if (!strcasecmp(arg3,"zggun")) // STAL: laser cannon kept
			{
				if (!(self.cutf2_items & #CUTF2_ZG_GUN))
					hasweapon = #FALSE;
				else
				{
					self.current_weapon = #WEAP_ZG_GUN;
					success = #TRUE;
				}
			}
			#endif
			else if (!strcasecmp(arg3,"tranq"))
			{
				if (!(self.weapons_carried & #WEAP_TRANQ))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_nails < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_TRANQ;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"railgun"))
			{
				if (!(self.weapons_carried & #WEAP_RAILGUN))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_nails < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_RAILGUN;
						self.rail_mode = #RAIL_MODE_CUTF; // STAL: start at CuTF's railgun
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"mauser"))
			{
				if (!(self.weapons_carried & #WEAP_MAUSER))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_nails < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_MAUSER;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"airfist"))
			{
				if (!(self.weapons_carried & #WEAP_AIRF))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < #AIRFIST_CELLS_COST)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_AIRF;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"lasercannon"))
			{
				if (!(self.weapons_carried & #WEAP_LASERCANNON))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_cells < 1)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_LASERCANNON;
						success = #TRUE;
					}
				}
			}
			else if (!strcasecmp(arg3,"supernailgun"))
			{
				if (!(self.weapons_carried & #WEAP_SNG))
					hasweapon = #FALSE;
				else
				{
					if (self.ammo_nails < 2)
						enoughammo = #FALSE;
					else
					{
						self.current_weapon = #WEAP_SNG;
						success = #TRUE;
					}
				}
			}

			if (success && hasweapon && enoughammo)
			{
				W_SetCurrentAmmo();
				W_PrintWeaponMessage();
				self.StatusRefreshTime = time + 0.1;
				return #TRUE;
			}
			
			if (!hasweapon)
			{
				CmdMsg("You don't have that specific weapon at the moment!\n");
				return #TRUE;
			}

			if (!enoughammo)
			{
				CmdMsg("Not enough ammo for the weapon!\n");
				return #TRUE;
			}

			// Not a valid weapon to select
            CmdBadArg("◊Â·ÔÓ: Invalid item ¢",arg3,"¢ passed in!\nYou must specify a correct weapon name. Type ¢cmd help game weapon¢ to see available items.\n");
			return #TRUE;
		}

		// Not a recognized game command 
		CmdBadArg("«·ÌÂ: Unrecognized command ¢",arg2,"¢ passed in!\nUse ¢cmd help game¢ to see avaliable commands.\n");
		return #TRUE;
	}
	// STAL: `modify [classname]` -- build a custom class pre-seeded
	// with a stock class's loadout.
	//
	// With no arg: requires the player to currently be a stock class; uses
	// self.playerclass as the modify origin. This is the legacy bare-modify
	// behavior, formerly handled by the TF_MODIFY impulse + alias; moved
	// here so that `modify <classname>` (which couldn't work via impulse
	// alias, since aliases swallow the arg before it reaches the server)
	// shares the same code path.
	//
	// With an arg: resolves arg2 to a PC_* value and uses that as the modify
	// origin. Works regardless of current playerclass.
	else if (!strcasecmp(arg1, "modify"))
	{
		local float resolved_pc;

		if (num_args < 2)
		{
			// Bare `modify`: use current stock playerclass.
			if (self.playerclass < #PC_SCOUT)
			{
				sprint(self, #PRINT_HIGH, "Sorry, you must be a stock class to use this command.\n");
				return #TRUE;
			}
			if (self.playerclass > #PC_ENGINEER)
			{
				sprint(self, #PRINT_HIGH, "Sorry, you must be a stock class to use this command.\n");
				return #TRUE;
			}
			resolved_pc = self.playerclass;
		}
		else
		{
			// `modify <classname>`: resolve arg2 to a PC_* value.
			resolved_pc = 0;
			if (!strcasecmp(arg2, "scout"))
				resolved_pc = #PC_SCOUT;
			else if (!strcasecmp(arg2, "sniper"))
				resolved_pc = #PC_SNIPER;
			else if (!strcasecmp(arg2, "soldier"))
				resolved_pc = #PC_SOLDIER;
			else if (!strcasecmp(arg2, "demoman"))
				resolved_pc = #PC_DEMOMAN;
			else if (!strcasecmp(arg2, "medic"))
				resolved_pc = #PC_MEDIC;
			else if (!strcasecmp(arg2, "hwguy"))
				resolved_pc = #PC_HVYWEAP;
			else if (!strcasecmp(arg2, "pyro"))
				resolved_pc = #PC_PYRO;
			else if (!strcasecmp(arg2, "spy"))
				resolved_pc = #PC_SPY;
			else if (!strcasecmp(arg2, "engineer"))
				resolved_pc = #PC_ENGINEER;

			if (resolved_pc == 0)
			{
				sprint(self, #PRINT_HIGH, "Unknown class: ");
				sprint(self, #PRINT_HIGH, arg2);
				sprint(self, #PRINT_HIGH, "\nValid classes: scout sniper soldier demoman medic hwguy pyro spy engineer\n");
				return #TRUE;
			}
		}

		// Set up the respawn-to-modify-menu state.
		self.modify_origin_class = resolved_pc;
		self.nextpc = #PC_CUSTOM;
		self.done_custom = self.done_custom | #CUSTOM_ON_SPAWN;
		self.done_custom = self.done_custom | #CUSTOM_MODIFY;

		sprint(self, #PRINT_HIGH, "After dying, you will return as a Custom ");
		st = TeamFortress_GetClassName(resolved_pc);
		st = colstr(st, #COLSTR_RED);
		sprint(self, #PRINT_HIGH, st, "\n");

		return #TRUE;
	}
/*
	else if (!strcasecmp(arg1,"summon")) // SUMMON
	{
		if (num_args == 1) // We didnt specify something to summon
		{
			CmdHelp(#CMDHELP_SUMMON); //..so show help
			return #TRUE;
		}

		// What should we summon?
		if (!strcasecmp(arg2,"scrag"))
		{
			CmdMsg("You summon a scrag!\n");
			return #TRUE;
		} 
		else if (!strcasecmp(arg2,"piranha"))
		{
			CmdMsg("You summon a piranha!\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"fiend"))
		{
			CmdMsg("You summon a fiend!\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"shambler"))
		{
			CmdMsg("You summon a shambler!\n");
			return #TRUE;
		}
		else if (!strcasecmp(arg2,"soldier"))
		{
			CmdMsg("You teleport a soldier!\n");
			return #TRUE;
		}
		
		// Not a recognized parameter
		CmdBadArg("”ıÌÌÔÓ: Bad argument ¢",arg2,"¢ passed in!\nUse ¢cmd help summon¢ to see possible choices.\n");
		return #TRUE;
	}*/

	// STAL: Roll The Dice. Animated dice in centerprint,
	// then a random status effect on the roller. See rtd.qc.
	if (!strcasecmp(arg1,"rtd"))
	{
		RTD_Begin(self);
		return #TRUE;
	}

	// Not a command handled by us..
	return #FALSE;
};

//========================================================================
// Subroutine to check if a map exists on server

float(string mapstr) validatemap =
{
	mapstr = strcat("maps/",mapstr);
	mapstr = strcat(mapstr,".bsp");

	return validatefile(mapstr);
};

//========================================================================
// Functions to enable/disable specific items using "cmd" commands

float(float itemnum, float page, float permanent) DisableItem =
{
	local float fieldnum;
	local float curval;
	local float bit;

	fieldnum = floor((page - 1) /3)+1;
	curval = DisabledStuff(fieldnum);
	bit = (itemnum + ((page - 1)*7)) - ((fieldnum - 1)*3*7);
	bit = itob(bit);

	if (curval & bit)
		return #FALSE;
	else
	{
		SetDisabledStuff(fieldnum,curval | bit);

		if (permanent)
		{
			local string st;
			st = ftos(fieldnum);
			localcmd("localinfo dstuff");
			localcmd(st);
			st = ftos(curval | bit);
			localcmd(" ");
			localcmd(st);
			localcmd("\n");
		}

		return #TRUE;
	}
};

float(float itemnum, float page, float permanent) EnableItem =
{
	local float fieldnum;
	local float curval;
	local float bit;

	fieldnum = floor((page - 1)/3)+1;
	curval = DisabledStuff(fieldnum);
	bit = (itemnum + ((page - 1)*7)) - ((fieldnum - 1)*3*7);
	bit = itob(bit);

	if (curval & bit)
	{
		SetDisabledStuff(fieldnum,curval - bit);

		if (permanent)
		{
			local string st;
			st = ftos(fieldnum);
			localcmd("localinfo dstuff");
			localcmd(st);
			st = ftos(curval - bit);
			localcmd(" ");
			localcmd(st);
			localcmd("\n");
		}

		return #TRUE;
	}
	else
		return #FALSE;
};

float(float itemnum, float page, float permanent) MakeFree =
{
	local float fieldnum;
	local float curval;
	local float bit;

	fieldnum = floor((page - 1)/3)+1;
	curval = GivenStuff(fieldnum);
	bit = (itemnum + ((page - 1)*7)) - ((fieldnum - 1)*3*7);		
	bit = itob(bit);

	if (curval & bit)
		return #FALSE;
	else
	{
		SetGivenStuff(fieldnum,curval | bit);

		if (permanent)
		{
			local string st;
			st = ftos(fieldnum);
			localcmd("localinfo gstuff");
			localcmd(st);
			st = ftos(curval | bit);
			localcmd(" ");
			localcmd(st);
			localcmd("\n");
		}

		return #TRUE;
	}
};

float(float itemnum, float page, float permanent) DelFree =
{
	local float fieldnum;
	local float curval;
	local float bit;

	fieldnum = floor((page - 1)/3)+1;
	curval = GivenStuff(fieldnum);
	bit = (itemnum + ((page - 1)*7)) - ((fieldnum - 1)*3*7);
	bit = itob(bit);

	if (curval & bit)
	{
		SetGivenStuff(fieldnum,curval - bit);

		if (permanent)
		{
			local string st;
			st = ftos(fieldnum);
			localcmd("localinfo gstuff");
			localcmd(st);
			st = ftos(curval - bit);
			localcmd(" ");
			localcmd(st);
			localcmd("\n");
		}

		return #TRUE;
	}
	else
		return #FALSE;
};

//====================================================================================================
// Returns TRUE if self is in a normal state as a player, not in special states

float(float chk_af, float chk_det, float chk_job, float chk_cf, float chk_cam) SelfIsInValidState =
{
	if (self.playerclass == #PC_UNDEFINED)
		return #FALSE;
	if (self.done_custom & #CUSTOM_BUILDING)
		return #FALSE;
	if (self.deadflag > #DEAD_NO)
		return #FALSE;
	if (self.tfstate & #TFSTATE_RELOADING)
		return #FALSE;
	if (self.tfstate & #TFSTATE_AIMING)
		return #FALSE;
	if (chk_cam && self.tfstate & #TFSTATE_CANT_MOVE) // Added September 2020
		return #FALSE;
	if (self.tfstate & #TFSTATE_PSIONIZED) // Added September 2020
		return #FALSE;
	if (chk_cam && self.is_cameraviewing)
		return #FALSE;
	if (self.tfstate & (#TFSTATE_GRENPRIMED | #TFSTATE_GRENTHROWING))
		return #FALSE;

	if (chk_af) // Check for attack_finished
	if (self.attack_finished > time)
		return #FALSE;

	if (chk_det) // Check for det's arming states
	if (self.is_detpacking || self.is_toffingadet)
		return #FALSE;

	if (chk_job) // Check for job time availability
	if (self.job_finished > time || self.job_finished2 > time || self.job_finished3 > time)
		return #FALSE;

	if (chk_cf) // Check for ceasefire
	if (ceasefire)
		return #FALSE;

	// Passed all sanity checks
	return #TRUE;
};

//===============================================================================================================
// Map list entity related functions

void() MapList_think =
{
	if ((self.owner.classname != "player" && self.owner.classname != "spec") || self.owner.is_connected == #FALSE)
	{
		if (self.netname != "")
			delstr(self.netname);
		
		dremove(self);
		return;
	}

	local entity tempe;

	tempe = self;

	self = self.owner;
	if (getmaplist(tempe.has_holo, tempe.netname))
	{
		tempe.has_holo = tempe.has_holo + 50;
		tempe.nextthink = time + 0.2;
	}
	else
	{
		if (tempe.netname != "")
			delstr(tempe.netname);

		dremove(tempe);
	}

	self = tempe;
};

void(string subst) SpawnMapListEnt =
{
	local entity te;

	te = spawn();
	te.classname = "maplist_timer";
	te.has_holo = 50;
	te.owner = self;
	te.think = MapList_think;
	te.nextthink = time + 0.2;

	if (subst != "")
	{
		local string st;

		st = makestr(subst);
		te.netname = st;
	}
	else
		te.netname = "";
};
