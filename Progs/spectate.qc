// Spectator functions
// Added Aug11'97 by Zoid <zoid@idsoftware.com>
//
// These functions are called from the server if they exist.
// Note that Spectators only have one think since they movement code doesn't
// track them much.  Impulse commands work as usual, but don't call
// the regular ImpulseCommand handler in weapons.qc since Spectators don't
// have any weapons and things can explode.
//
//	 --- Zoid.

// OfteN -> I'm adding some stuff to spectator mode

#define CHARGE_SENSORS_TIME 				4

// MENU Id's
#define SPEC_MENU_NONE						0
#define SPEC_MENU_DEFAULT					1
#define SPEC_MENU_PUNISH					2
#define SPEC_MENU_VOTEMAP					3
#define SPEC_MENU_IDLE						4 // STAL: the join menu
#define SPEC_MENU_INSPECT					5 // STAL: 4 in modern Prozac
#define SPEC_MENU_PAGE2						6 // STAL: the default menu's second page

#define SPEC_ID_PLAYER_DELAY               0.5
#define SPEC_ID_OTHER_DELAY                0.5

// Bitflags on spec_options
#define SPEC_BITFLAG_OPTION_INIT           1
#define SPEC_BITFLAG_OPTION_MENU           2
#define SPEC_BITFLAG_OPTION_SCANNER        4
#define SPEC_BITFLAG_OPTION_CHASECAM       8

//-----------------------//
void() Spec_ID;
void() Player_Punish;
void() Player_VoteMap;
void(float inp) Menu_Inspect_Input;
void() Menu_Inspect;

void(entity ent, float() Subroutine) SetupInspect;
float() SID_Player; // Done
float() SID_Dispenser; // Done
float() SID_FieldGen; // Done
float() SID_SentryGun; //Done
float() SID_Tesla; // Done
float() SID_Camera; // Done
float() SID_Sensor; // Done
float() SID_Teleporter; // Done
float() SID_MiniTurret; // Done
float() SID_Fiend; // Done
float() SID_Army; // Done
float() SID_Shambler; // Done
float() SID_Scrag; // Done
float() SID_Fish; // Done
float() SID_Gremlin; // Done

// Resets to MENU_NONE
void() SpecResetMenu;
void() Idle_SpecConnect;
void() Idle_MenuShow;
void(float inp) Idle_MenuInput;
void() Idle_MenuPage2;
void(float inp) Idle_MenuPage2Input;

float(entity player) GetPersonalScore =
{
	#ifdef NEVER_DEFINED // Def'ed out in January 2024
	local float final_score;
	final_score = rint(player.real_frags - player.team_added_score);

	return final_score;
	#else
	
	return player.real_kills;
	#endif
};

// Local sounds function Extended
void(entity player, string thesound, float vol) PlayClientSoundEx =
{
	local string tstr;
	tstr = ftos(vol);
    stuffcmd(player, "playvol ");
    stuffcmd(player,thesound);
	stuffcmd(player, " ");
	stuffcmd(player, tstr);
    stuffcmd(player,"\n");
};

// used in client.qc
void(string thesound, float vol) BroadcastSoundEx =
{
    local entity te;

    te = find(world, classname, "player");
	while (te != world)
    {
        if (te.is_connected)
            PlayClientSoundEx(te,thesound,vol);
        
        te = find(te, classname, "player");
    }    

    te = find(world, classname, "spec");
	while (te != world)
    {
        if (te.is_connected)
            PlayClientSoundEx(te,thesound,vol);
        
        te = find(te, classname, "spec");
    }    
};

// Local sounds functions
void(entity player, string thesound) PlayClientSound =
{
	stuffcmd(player, "play ");
	stuffcmd(player,thesound);
	stuffcmd(player,"\n");
};

// used in vote.qc
void(string thesound) BroadcastSound =
{
	local entity te;

	te = find(world, classname, "player");
	while (te != world)
	{
		if (te.is_connected)
			PlayClientSound(te,thesound);
		
		te = find(te, classname, "player");
	}	 

	te = find(world, classname, "spec");
	while (te != world)
	{
		if (te.is_connected)
			PlayClientSound(te,thesound);
		
		te = find(te, classname, "spec");
	}	 
};

/*void () menu_sound =
{
		stuffcmd(self, "play misc/menu3\nbf\n");
};*/  

void () chargesound =
{
	stuffcmd(self, "play weapons/guerset\nbf\n");
};

void ()MachineryScan;
void ()HelpersScan;
void ()ClassScan;
void (float teamnum) GetTeamClassScan;

//


// Menu handlers

void(float inp) Menu_Default_Inp;
void() Menu_Default;	 
void() Menu_Charging;	  


/*
===========
SpectatorConnect

called when a spectator connects to a server
============
*/
void() SpectatorConnect =
{
	Neo_GlowViewer(self); // STAL: FTE gets Neo's glow as blue for now
	bprint (#PRINT_MEDIUM, "Spectator ");
	bprint (#PRINT_MEDIUM, self.netname);
	bprint (#PRINT_MEDIUM, " connected\n");

	stuffcmd(self, "bind 9 \"impulse 9\"\n");
	stuffcmd(self, "bind 0 \"impulse 10\"\n");

	TeamFortress_Alias("punish", #IMPULSE_PUNISH, 0);
	TeamFortress_Alias("votemap", #IMPULSE_VOTEMAP, 0);
	TeamFortress_Alias("voteyes", #IMPULSE_VOTEYES, 0);
	TeamFortress_Alias("voteno", #IMPULSE_VOTENO, 0);

	self.ex_skill_min = 0; // OfN - Used as password attempt count
	self.ex_skill_max = time; // OfN - Used on cmnd.qc
	self.option2 = time; // OfN - Used on cmnd.qc

	self.owned_by = 0; //#VOTED_JUSTJOINED;

	// STAL backport, settings carried by the spawn parms (cmd observe, map change)
	self.StatusBarRes = parm13;
	self.StatusBarSize = parm14;
	self.admin_flag = parm15;

	self.spec_options = parm24; // STAL backport: parm9 byte 3 in modern Prozac

	self.playertime = time;

	self.is_connected = #TRUE;

	self.spec_inspect = SUB_NullRet; // Start with null inspect think

	// Late June 2023 - Spec options that are persistent
	if (self.spec_options & #SPEC_BITFLAG_OPTION_INIT)
	{
		if (self.spec_options & #SPEC_BITFLAG_OPTION_MENU)
		{
			self.current_menu = #SPEC_MENU_DEFAULT;
			self.menu_count = #MENU_REFRESH_RATE;
		}
		else
		{
			self.current_menu = #SPEC_MENU_NONE;
		}

		if (self.spec_options & #SPEC_BITFLAG_OPTION_SCANNER)
		{
			self.tf_items = self.tf_items | #NIT_AUTOSCANNER;
		}
		else
		{
			self.tf_items = self.tf_items - (self.tf_items & #NIT_AUTOSCANNER);
		}

		if (!(self.spec_options & #SPEC_BITFLAG_OPTION_CHASECAM))
		{
			stuffcmd2(self, "cl_chasecam 1\n"); // see thru eyes (default state now)
			self.has_camera = 0;
		}
		else
		{
			stuffcmd2(self, "cl_chasecam 0\n"); // Chase camera (3rd person view)
			self.has_camera = 1;
		}
	}
	else if (spec_menu == 1) // Not having stored settings for spectator
	{
		stuffcmd2(self, "cl_chasecam 1\n"); // see thru eyes (default state now)
		self.has_camera = 0;

		self.current_menu = #SPEC_MENU_DEFAULT;
		self.menu_count = #MENU_REFRESH_RATE;

		self.has_sensor = time;

		self.tf_items = self.tf_items | #NIT_AUTOSCANNER;
	}

	self.spec_options = self.spec_options | #SPEC_BITFLAG_OPTION_INIT;

	self.classname = "spec"; // spectators classname is always "spec", for admin code handling by now
	
	self.admin_kick = world;

	num_specs = num_specs + 1;

	if (num_specs == 1 && num_players == 0)
		World_FadeMid(3,0,2);
	
	//self.goalentity = world; // used for impulse 1 below
	Idle_SpecConnect(); // STAL: the rejoin menu, after the default one is set

	// June 2023 - Check for vote cheat with multiple clients from same ip
	if (IsSuspicious(self))
		self.cutf2_flags = self.cutf2_flags | #CUTF2_SUSPICIOUS;
	else
		self.cutf2_flags = self.cutf2_flags - (self.cutf2_flags & #CUTF2_SUSPICIOUS);
};


void() GetSpecOptions =
{
	SetNewParms();

	parm13 = self.StatusBarRes;
	parm14 = self.StatusBarSize;
	parm15 = self.admin_flag;

	if (self.spec_options & #SPEC_BITFLAG_OPTION_INIT)
	{
		if (self.current_menu == #SPEC_MENU_DEFAULT)
			self.spec_options = self.spec_options | #SPEC_BITFLAG_OPTION_MENU;
		else if (self.current_menu != #SPEC_MENU_IDLE) // STAL: the rejoin menu keeps the old choice
			self.spec_options = self.spec_options - (self.spec_options & #SPEC_BITFLAG_OPTION_MENU);

		if (self.tf_items & #NIT_AUTOSCANNER)
			self.spec_options = self.spec_options | #SPEC_BITFLAG_OPTION_SCANNER;
		else
			self.spec_options = self.spec_options - (self.spec_options & #SPEC_BITFLAG_OPTION_SCANNER);

		if (self.has_camera)
			self.spec_options = self.spec_options | #SPEC_BITFLAG_OPTION_CHASECAM;
		else
			self.spec_options = self.spec_options - (self.spec_options & #SPEC_BITFLAG_OPTION_CHASECAM);

		parm24 = self.spec_options; // STAL backport: parm9 byte 3 in modern Prozac
	}
};

/*
===========
SpectatorDisconnect

called when a spectator disconnects from a server
============
*/
void() SpectatorDisconnect =
{
	local float tmpf; local string st;

	tmpf = floor((time - self.playertime)/60);
	st = ftos(tmpf);
	st = colstr(st, #COLSTR_NUMBERV);

	bprint (#PRINT_MEDIUM, "Spectator ");
	bprint (#PRINT_MEDIUM, self.netname);
	bprint (#PRINT_MEDIUM, " leaves the server");

	if (tmpf > 1)
		bprint(#PRINT_MEDIUM, " (", st, " idle íéîõôåó)\n");
	else
		bprint(#PRINT_MEDIUM,"\n");

	if (self.admin_flag)
	{
		self.admin_flag = #FALSE;
		AdminLoggedOut(self);
		self.admin_flag = #TRUE; // Persist in cmd join (STAL backport)
	}

	self.is_connected = #FALSE;
	self.classname = ""; // FIXED: if this isnt here, admin kick-cycle reports "phantom" spectators

	num_specs = num_specs - 1;

	if (num_specs < 0)
		num_specs = 0;

	if (num_specs == 0)
	{
		if (num_players == 0)
		{
			if (ceasefire)
			{
				ceasefire = #FALSE;
				bprint(#PRINT_HIGH,"No clients on server, ceasefire ends automatically..\n");
			}

			World_FadeOut(0,0,0);
		}
	}
	GetSpecOptions();
};

/*
================
SpectatorImpulseCommand

Called by SpectatorThink if the spectator entered an impulse
================
*/
void() SpectatorImpulseCommand =
{
	if (self.current_menu == #SPEC_MENU_IDLE) // STAL: works with spec_menu 0 too
	{
		Idle_MenuInput(self.impulse);
		self.impulse = 0;
		return;
	}

	/*if (self.impulse == 1) {
		// teleport the spectator to the next spawn point
		// note that if the spectator is tracking, this doesn't do
		// much
		self.goalentity = find(self.goalentity, classname, "info_player_deathmatch");
		if (self.goalentity == world)
			self.goalentity = find(self.goalentity, classname, "info_player_deathmatch");
		if (self.goalentity != world) {
			setorigin(self, self.goalentity.origin);
			self.angles = self.goalentity.angles;
			self.fixangle = #TRUE;			 // turn this way immediately
		}
	}*/
	
	if (self.impulse == #IMPULSE_PUNISH)
	{
		Player_Punish();
	}
	else if (self.impulse == #IMPULSE_VOTEMAP)
	{
		Player_VoteMap();
	}
	else if (self.impulse == #IMPULSE_VOTEYES)
	{
		Player_VoteYes();
	}
	else if (self.impulse == #IMPULSE_VOTENO)
	{
		Player_VoteNo();
	}	 
	else if (self.impulse == #TF_DISPLAYLOCATION)
	{
		display_location();
	}

	if (spec_menu == 0) // Return if spec menus are disabled..
	{
		self.impulse = 0;
		return;
	}

	// Are we inside a menu? then.. use a menu handler
	if (self.current_menu > #SPEC_MENU_NONE && self.impulse <= 10)
	{
		if (self.current_menu == #SPEC_MENU_DEFAULT && self.has_sensor <= time)
			Menu_Default_Inp(self.impulse);
		else if (self.current_menu == #SPEC_MENU_PUNISH)
			Menu_Punish_Input(self.impulse);
		else if (self.current_menu == #SPEC_MENU_VOTEMAP)
			Menu_VoteMap_Input(self.impulse);
		else if (self.current_menu == #SPEC_MENU_INSPECT)
			Menu_Inspect_Input(self.impulse);
		else if (self.current_menu == #SPEC_MENU_PAGE2)
			Idle_MenuPage2Input(self.impulse);
	}
	else if (self.current_menu == #SPEC_MENU_NONE)
	{
		if (self.impulse == 10)
		{
			self.current_menu = #SPEC_MENU_DEFAULT;
			self.menu_count = #MENU_REFRESH_RATE;
			CuTFMenuSound(#MENUSOUND_BROWSE);
		}
		else if (self.impulse == 1 && self.enemy != world)
		{
			self.current_menu = #SPEC_MENU_INSPECT;
			self.menu_count = #MENU_REFRESH_RATE;
			CuTFMenuSound(#MENUSOUND_BUY);
		}
	}

	self.impulse = 0;
};

/*
================
SpectatorThink

Called every frame after physics are run
================
*/
void() SpectatorThink =
{
	// self.origin, etc contains spectator position, so you could
	// do some neat stuff here

	if (self.impulse)
		SpectatorImpulseCommand();

	// TODO: motd

	if (self.current_menu == #SPEC_MENU_IDLE) // STAL: shown with spec_menu 0 too
	{
		Idle_MenuShow();
		return;
	}

	if (spec_menu == 0)
	{
		return;
	}

	// Time to show the menu? (refresh)
	if (self.current_menu > #SPEC_MENU_NONE)
	{
		// menu refresh loop function
		if (self.menu_count > #MENU_REFRESH_RATE)
		{
			self.menu_count = 0;
		}
		else
		{
			self.menu_count = self.menu_count + 1;
			return; // exits without centerprint the menu
		}
	}
	else
	{
		if (self.tf_items & #NIT_AUTOSCANNER) 
			Spec_ID();
	}


	// Menu Displayers
	if (self.current_menu == #SPEC_MENU_DEFAULT)
	{
		if (self.has_sensor <= time)
			Menu_Default();
		else
			Menu_Charging();
	}
	else if (self.current_menu == #SPEC_MENU_PUNISH)
	{
		Menu_Punish();
	}
	else if (self.current_menu == #SPEC_MENU_VOTEMAP)
	{
		Menu_VoteMap();
	}
	else if (self.current_menu == #SPEC_MENU_INSPECT)
	{
		Menu_Inspect();
	}
	else if (self.current_menu == #SPEC_MENU_PAGE2)
	{
		Idle_MenuPage2();
	}
};

//=============================================================
// Resets menu to default state

void() SpecResetMenu =
{
	self.menu_count = #MENU_REFRESH_RATE;
	self.current_menu = #SPEC_MENU_NONE;
	CenterPrint(self,"\n");
};

//=====================================================//
// MENUS - Display functions and menu impulse Handlers //
//-----------------------------------------------------//

void() Menu_Default =
{
	local string st2;

	if (self.has_camera != 1)
	{
		if (self.tf_items & #NIT_AUTOSCANNER)
			st2 = ".. Óãáîîåò state (ïî)           \n.. ÃèáóåÃáí state (ïî)          \n\n";
		else
			st2 = ".. Scanner state (off)          \n.. ÃèáóåÃáí state (ïî)          \n\n";
	}
	else
	{
		if (self.tf_items & #NIT_AUTOSCANNER)
			st2 = ".. Óãáîîåò state (ïî)           \n.. ChaseCam state (off)         \n\n";
		else
			st2 = ".. Scanner state (off)          \n.. ChaseCam state (off)         \n\n";
	}		 

	centerprint(self,"€‚ Óðåãôáôïò Íåîõ: €‚Ÿ\n\n.. Machinery Battlefield Scan   \n.. Helpers Battlefield Scan     \n.. Player Classes Scan          \n.. Overall Balance (N/A)        \n.. SentryGun detail report (N/A)\n.. Tesla detail report (N/A)    \n..                              \n",st2,"®® Next Page                    \n\n€‚žžžžžžžžžžžžžžžžž€‚Ÿ");
};					  

void(float inp) Menu_Default_Inp =
{
	if (inp == 10 && self.current_menu == #SPEC_MENU_DEFAULT) // STAL: 0 is Next Page
	{
		CuTFMenuSound(#MENUSOUND_BROWSE);
		self.current_menu = #SPEC_MENU_PAGE2;
		Idle_MenuPage2();
	}
	else if (inp == 10) // STAL: page 2's Hide Menu
	{
		CuTFMenuSound(#MENUSOUND_BROWSE);
		SpecResetMenu();
		centerprint(self,"Ôõòîéîç ïææ óåîóïòó...\n\nPress ¢¢ to ôïççìå status");
	}
	else if (inp == 9)
	{
		if (self.has_camera == 1)
		{
			stuffcmd(self, "cl_chasecam 1\n");
		}
		else
		{
			stuffcmd(self, "cl_chasecam 0\n");
		}		 
		
		self.has_camera = !self.has_camera;
		CuTFMenuSound(#MENUSOUND_BROWSE);
		Menu_Default();
	}
	else if (inp == 8)
	{
		if (self.tf_items & #NIT_AUTOSCANNER)
			self.tf_items = self.tf_items - (self.tf_items & #NIT_AUTOSCANNER);
		else
			self.tf_items = self.tf_items | #NIT_AUTOSCANNER;

		CuTFMenuSound(#MENUSOUND_BROWSE);
		Menu_Default();
	}
	else if (inp == 1)
	{
		chargesound();
		MachineryScan();
		self.has_sensor = time + #CHARGE_SENSORS_TIME;
		Menu_Charging();
	}
	else if (inp == 2)
	{
		chargesound();
		HelpersScan();
		self.has_sensor = time + #CHARGE_SENSORS_TIME;
		Menu_Charging();
	}
	else if (inp == 3)
	{
		chargesound();
		ClassScan();
		self.has_sensor = time + #CHARGE_SENSORS_TIME;
		Menu_Charging();
	}
	/*else if (inp == 5)
	{
		chargesound();
		ClassScan();
		self.has_sensor = time + #CHARGE_SENSORS_TIME;
		Menu_Charging();
	}*/
};


//=========================================================================
// ID's the player in your sights, and if you're a medic or engineer,
// reports their health and armor.

void() Spec_ID =
{
	// OfN Returns if any menu is being displayed
    if (self.current_menu != 0) 
        return;

    //WK All the inAuto and spacer stuff I added
	local vector src;
	local string st, cls, insp, st2;
	local string spacer;
	//src = self.origin + v_forward*15; // was 10
	//src_z = self.absmin_z + self.size_z * 0.7;
	src = self.origin;
	//src_z = src_z + 80;

    makevectors(self.v_angle); // June 2023 i think so - Added - NEEDED?

	src = src +v_up*20;

	if (self.goalentity)
	    traceline (src, src + v_forward*2048, #TL_ANY_SOLID, self.goalentity);
	else
		traceline (src, src + v_forward*2048, #TL_ANY_SOLID, self);
	

	insp = "\n\npress  to inspect element‘";
	

    // Skip player beeing tracked by ourselves
    //if ((trace_ent == self.goalentity && !(self.tf_items & #NIT_AUTOSCANNER)) || trace_ent == world)
    if (trace_ent == world)
    {
        //src = self.goalentity.origin + v_forward*15; // was 10
	    //src_z = self.absmin_z + self.size_z * 0.7;

        //traceline (src, src + v_forward*2048, #TL_ANY_SOLID, self.goalentity);
        //sprint(self,#PRINT_HIGH,self.goalentity.classname);
        return;     
    }
        
	spacer = "\n\n\n\n\n\n\n\n";
	
	//if (trace_ent != world && trace_ent.origin != world.origin )
	if (trace_ent.origin != world.origin)
	{		
		if (self.StatusRefreshTime > time)
		{
			if (trace_ent == self.enemy)
				return;

			if (trace_ent.classname == "building_sentrygun_base")
			if (trace_ent.oldenemy.classname ==	"building_sentrygun")
			if (self.enemy == trace_ent.oldenemy)
				return;
		}		
		
		//self.enemy = trace_ent;

		self.#cprint_fx = self.#cprint_fx + 1;

		if (self.#cprint_fx & 1)
			insp = colstr(insp, #COLSTR_RED);
		
		if (trace_ent.classname == "player" && trace_ent.health > 0 && !trace_ent.is_cameraviewing)
		{
			self.StatusRefreshTime = time + #SPEC_ID_PLAYER_DELAY;

            if (trace_ent.playerclass == #PC_CUSTOM)
				cls = TeamFortress_GetJobNames(trace_ent); // STAL backport: all professions
			else
				cls = TeamFortress_GetClassName(trace_ent.playerclass);

            st = ftos(trace_ent.health);
			st2 = " health";
			insp = strcat(st2, insp);

            centerprint(self, spacer, trace_ent.netname, "\n\n", cls, "\n\n", st, insp);
			SetupInspect(trace_ent, SID_Player);
		}
		else if (trace_ent.classname == "building_dispenser")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			centerprint(self, spacer,"Dispenser made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_Dispenser);
		}
   		else if (trace_ent.classname == "building_fieldgen")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			centerprint(self, spacer,"Field Generator made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_FieldGen);
		}
		else if (trace_ent.classname == "building_sentrygun" || trace_ent.classname == "building_sentrygun_base")
		{
			if (trace_ent.classname == "building_sentrygun_base" && trace_ent.oldenemy.classname == "building_sentrygun")
				trace_ent = trace_ent.oldenemy; // TOCHECK

			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Sentrygun made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_SentryGun);
		}	
		else if (trace_ent.classname == "building_tesla")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Tesla Sentry made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_Tesla);
		}
		else if (trace_ent.classname == "building_camera")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Security Camera made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_Camera);
		}
		else if (trace_ent.classname == "building_sensor")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Motion Sensor made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_Sensor);
		}
		else if (trace_ent.classname == "building_teleporter")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Teleporter Pad made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_Teleporter);
		}
		else if (trace_ent.classname == "building_miniturret") // April 2021
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
            centerprint(self, spacer,"Mini-Turret made by\n\n", trace_ent.real_owner.netname, insp);
			SetupInspect(trace_ent, SID_MiniTurret);
		}
		else if (trace_ent.classname == "monster_demon1")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Demon summoned by\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Fiend);
		}
		else if (trace_ent.classname == "monster_army")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Army soldier in the pay of\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Army);
		}
		else if (trace_ent.classname == "monster_shambler")
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Shambler under control of\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Shambler);
		}
        else if (trace_ent.classname == "monster_wizard") //- OfN
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Scrag under control of\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Scrag);
		}
        else if (trace_ent.classname == "monster_fish") //- OfN
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Piranha under control of\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Fish);
		}
        else if (trace_ent.classname == "monster_gremlin") //- OfN
		{
			self.StatusRefreshTime = time + #SPEC_ID_OTHER_DELAY;
			st = ftos(trace_ent.health);
            centerprint(self, spacer,"Gremlin under control of\n\n", trace_ent.real_owner.netname,"\n\n", st, " health", insp);
			SetupInspect(trace_ent, SID_Gremlin);
		}
		else // Not supported.. we should reset pointers
		{
			self.enemy = world;
			self.spec_inspect = SUB_NullRet;
		}
	}
};

#define DISPENSER_DEF_POWER 	1
#define CAMERA_DEF_POWER		0.25
#define SENSOR_DEF_POWER		0.5 // spy 1.25 thief 1.60
	#define SENSOR_DEF_PW2		  0.75
	#define SENSOR_DEF_PW3		  0.35
#define SENTRY_DEF_POWER		2.5 // base 3, 3.5 4
//#define TESLA_DEF_POWER		  3 // base 3, 4, 5
#define FIELDGEN_DEF_POWER		2 // 2=1 field
#define TELEPORTER_DEF_POWER	1.75 // 2=1 Route


//TODO: x Teleporter routes
//TODO: x Working force fields
//TODO: tesla upgrade ++ power, circuits ++ power
//TODO: sentry upgrade ++ power, circuits ++ power

#define SCRAG_POWER 			1
#define FIEND_POWER 			3
#define SHAMBLER_POWER			6
#define ARMY_POWER				4

#define ARMY_POWER_INC			10

void() Menu_Charging =
{
	local string st2;

	if (self.has_camera == 1)
	{
		if (self.tf_items & #NIT_AUTOSCANNER)
			st2 = "    Óãáîîåò state (ïî)           \n    ÃèáóåÃáí state (ïî)          \n\n";
		else
			st2 = "    Scanner state (off)          \n    ÃèáóåÃáí state (ïî)          \n\n";
	}
	else
	{
		if (self.tf_items & #NIT_AUTOSCANNER)
			st2 = "    Óãáîîåò state (ïî)           \n    ChaseCam state (off)         \n\n";
		else
			st2 = "    Scanner state (off)          \n    ChaseCam state (off)         \n\n";
	}		 
	
	centerprint(self,"€‚ Óðåãôáôïò Íåîõ: €‚Ÿ\n\n    Machinery Battlefield Scan   \n    Helpers Battlefield Scan     \n    Player Classes Scan          \n    Overall Balance              \n    Sentry gun detail report     \n    Tesla detail report          \n                                 \n",st2,"    Hide Menu                    \n\n€‚žžžžžžžžžžžžžžžžž€‚Ÿ\n\nCharging sensors...");
	stuffcmd(self,"bf\n");
//	centerprint(self,"Charging sensors...\n");
};

void (float team_num)GetTeamMachineryScan;

/*void ()sprintline =
{
	sprint(self, #PRINT_HIGH, "\nžžžžžžžžžžžžžžžžžžžžžžžžžžžžžžžžžžŸ\n\n");
};*/
void ()sprintlineb =
{
	sprint(self, #PRINT_HIGH, "\n€‚\n\n");
};
void (float num)sprintlineteam =
{
	if (num == 1)
		sprint(self, #PRINT_HIGH, "\nžžžžžžžžžžŸ Blue Team žžžžžžžžžžžŸ\n\n");
	else if (num == 2)
		sprint(self, #PRINT_HIGH, "\nžžžžžžžžžžžŸ Red Team žžžžžžžžžžžŸ\n\n");
	else if (num == 3)
		sprint(self, #PRINT_HIGH, "\nžžžžžžžžžŸ Yellow Team žžžžžžžžžžŸ\n\n");	
	else if (num == 4)
		sprint(self, #PRINT_HIGH, "\nžžžžžžžžžžŸ Green Team žžžžžžžžžžŸ\n\n");
};

void ()MachineryScan =
{
	sprint(self, #PRINT_HIGH, "\n€‚ Machinery Scan €‚\n");

	sprintlineteam(1);
	GetTeamMachineryScan(1);	
	
	sprintlineteam(2);
	GetTeamMachineryScan(2);

	//TODO: TEam 3 and 4?
	if (number_of_teams > 2)
	{
		sprintlineteam(3);		  
		GetTeamMachineryScan(3);
		
		if (number_of_teams > 3)
		{
			sprintlineteam(4);
			GetTeamMachineryScan(4);
		}
	}
	
	sprintlineb();
};

void (float team_num)GetTeamMachineryScan =
{
	local entity te;
	local float num, defpw;
	local string str;

	defpw = 0;
   

	// Dispensers
	te = find(world,classname,"building_dispenser");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #DISPENSER_DEF_POWER;
		}

		te = find (te,classname,"building_dispenser");
	}

	if (num > 0 )
	{
		sprint(self,#PRINT_HIGH,"Dispensers: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Cameras
	te = find(world,classname,"building_camera");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #CAMERA_DEF_POWER;
		}

		te = find (te,classname,"building_camera");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Cameras: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Motion Sensors
	te = find(world,classname,"building_sensor");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #SENSOR_DEF_POWER;

			if (te.all_active & #IMPROVED_FOUR) // Spy detector
			{
				defpw = defpw + #SENSOR_DEF_PW2;
				if (te.all_active & #IMPROVED_SEVEN) // + thief detector
				{
					defpw = defpw + #SENSOR_DEF_PW3;
				}
			}
		}

		te = find (te,classname,"building_sensor");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"M.Sensors: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Teleporter routes
	te = find(world,classname,"player");

	num = 0;

	while (te)
	{
		if (te.team_no == team_num) // Matches Team number
		{
			if (te.has_teleporter == 2)
			{
				num = num + 1;	
				defpw = defpw + #TELEPORTER_DEF_POWER;
			}
		}

		te = find (te,classname,"player");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Teleporter routes: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Working force fields
	te = find(world,classname,"player");

	num = 0;

	while (te)
	{
		if (te.team_no == team_num) // Matches Team number
		{
			if (te.has_fieldgen == 2)
			{
				num = num + 1;	
				defpw = defpw + #FIELDGEN_DEF_POWER;
			}
		}

		te = find (te,classname,"player");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Working force fields: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Sentry guns
	te = find(world,classname,"building_sentrygun");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #SENTRY_DEF_POWER;

			if (te.weapon == 2) // level 2 sentry gun
				defpw = defpw + 0.5;

			if (te.weapon > 2) // level 3 sentry gun
				defpw = defpw + 1;

			if (te.all_active & #IMPROVED_FOUR) //enhanced circuits
				defpw = defpw + 0.5;
		}

		te = find (te,classname,"building_sentrygun");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Sentry Guns: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Tesla
	te = find(world,classname,"building_tesla");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #SENTRY_DEF_POWER;

			if (te.real_owner.tf_items & #NIT_TESLA_UPGRADE)
				defpw = defpw + 1;
			
			if (te.all_active & #IMPROVED_FOUR) //enhanced circuits
				defpw = defpw + 0.5;
		}

		te = find (te,classname,"building_tesla");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Teslas: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}
	
	// Number of engineers 
	te = find(world,classname,"player");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num && te.playerclass == #PC_ENGINEER) // Matches Team number
		{
			num = num + 1;				
		}

		te = find (te,classname,"player");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Reg.Engineers: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	//Defensive power sprint
	sprint(self,#PRINT_HIGH,"\nÄåæåîóéöå Ðï÷åò: ");
	str=ftos(defpw);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"\n");

};

void (float team_num)GetTeamHelpersScan;

void ()HelpersScan =
{
	sprint(self, #PRINT_HIGH, "\n€‚ Helpers Scan €‚\n");

	sprintlineteam(1);
	GetTeamHelpersScan(1);	  
	
	sprintlineteam(2);
	GetTeamHelpersScan(2);

	//TODO: TEam 3 and 4?
	if (number_of_teams > 2)
	{
		sprintlineteam(3);		  
		GetTeamHelpersScan(3);
		
		if (number_of_teams > 3)
		{
			sprintlineteam(4);
			GetTeamHelpersScan(4);
		}
	}
	
	sprintlineb();
	
};

void (float team_num)GetTeamHelpersScan =
{
	local entity te;
	local float num, defpw;
	local string str;

	defpw = 0;
   

	// Scrags
	te = find(world,classname,"monster_wizard");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #SCRAG_POWER;
		}

		te = find (te,classname,"monster_wizard");
	}

	if (num > 0 )
	{
		sprint(self,#PRINT_HIGH,"Scrags: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Fiends
	te = find(world,classname,"monster_demon1");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #FIEND_POWER;
		}

		te = find (te,classname,"monster_demon1");
	}

	if (num > 0 )
	{
		sprint(self,#PRINT_HIGH,"Fiends: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Shamblers
	te = find(world,classname,"monster_shambler");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #SHAMBLER_POWER;
		}

		te = find (te,classname,"monster_shambler");
	}

	if (num > 0 )
	{
		sprint(self,#PRINT_HIGH,"Shamblers: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Soldiers
	te = find(world,classname,"monster_army");

	num = 0;

	while (te)
	{
		if (te.real_owner.team_no == team_num) // Matches Team number
		{
			num = num + 1;	
			defpw = defpw + #ARMY_POWER;

			defpw = defpw + ((te.has_sensor/17)* #ARMY_POWER_INC);
		}

		te = find (te,classname,"monster_army");
	}

	if (num > 0 )
	{
		sprint(self,#PRINT_HIGH,"Soldiers: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Warlocks 
	te = find(world,classname,"player");

	num = 0;

	while (te)
	{
		if (HasJob(te, #JOB_WARLOCK)) // Matches Team number
		{
			num = num + 1;				
		}

		te = find (te,classname,"player");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Warlocks: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}

	// Army members 
	te = find(world,classname,"player");

	num = 0;

	while (te)
	{
		if (HasJob(te, #JOB_ARMY)) // Matches job
		{
			num = num + 1;				
		}

		te = find (te,classname,"player");
	}

	if (num >0)
	{
		sprint(self,#PRINT_HIGH,"Army Officers: ");
		str=ftos(num);
		sprint(self,#PRINT_HIGH,str);
		sprint(self,#PRINT_HIGH,"\n");
	}	 
	
	//Defensive power sprint
	sprint(self,#PRINT_HIGH,"\nÈåìðåòó Ðï÷åò: ");
	str=ftos(defpw);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"\n");

};

void () ClassScan =
{
	sprint(self, #PRINT_HIGH, "\n€‚ Classes Scan €‚\n");

	sprintlineteam(1);
	GetTeamClassScan(1);	
	
	sprintlineteam(2);
	GetTeamClassScan(2);

	//TODO: TEam 3 and 4?
	if (number_of_teams > 2)
	{
		sprintlineteam(3);		  
		GetTeamClassScan(3);
		
		if (number_of_teams > 3)
		{
			sprintlineteam(4);
			GetTeamClassScan(4);
		}
	}
	
	sprintlineb();
	
};

//====================================================================================
// same as in TeamFortress_TeamShowMemberClasses on TFortTM.qc, slightly modified

void (float teamnum) GetTeamClassScan =
{
	/*local string st;
	st = infokey(world, "no_showmembers");	*/
	
	local entity e;
	local float found;

	found = #FALSE;

	e = find(world, classname, "player");
	while (e)
	{
		if (e.team_no == teamnum)
		{
			if (e.model != string_null) // check if valid player
			{
				if (!found)
				{
					found = #TRUE;
					//sprint (self, #PRINT_HIGH, "The other members of your team are:\n");
				}

				sprint (self, #PRINT_HIGH, e.netname);
				sprint (self, #PRINT_HIGH, " : ");
				if (e.playerclass != #PC_CUSTOM) // was "==", which swapped class and job names
					TeamFortress_PrintClassName(self,e.playerclass, (e.tfstate & #TFSTATE_RANDOMPC));
				else
					TeamFortress_PrintJobNames(self,e);
					
			}
		}
		e = find(e, classname, "player");
	}

	if (!found)
	{
		//sprint (Player, #PRINT_HIGH, "There are no other players on your team.\n");
		sprint(self,#PRINT_HIGH,"No players on this team.\n");
	}
};

//========================================================================================================
// INSPECTION FEATURE - Prints element related stats and so for a specific entity

void() Menu_Inspect =
{
	local float res;

	res = self.spec_inspect(); // STAL backport: th_die in modern Prozac

	if (!res)
	{
		self.spec_inspect = SUB_NullRet;
		self.enemy = world;
		self.current_menu = #SPEC_MENU_NONE;
	}
};

void(float inp) Menu_Inspect_Input =
{
	if (inp == 1)
	{
		self.current_menu = #SPEC_MENU_NONE;
		CuTFMenuSound(#MENUSOUND_BUY);
		centerprint(self,"\n");
		self.enemy = world;
		self.spec_inspect = SUB_NullRet;
	}
};

void(entity ent, float() Subroutine) SetupInspect =
{
	self.enemy = ent;
	self.spec_inspect = Subroutine;
};

#define JOBS_PADDING 22

string(entity player, float jobk) GetJobSingleDesc =
{
	local string result, tstr;
	local float jobslot;
	local float tmpf;

	jobslot = GetJobSlot(player, jobk);

	if (jobk & #JOB_THIEF)
		result = "Thief";
	else if (jobk & #JOB_RUNNER)
		result = "Runner";
	else if (jobk & #JOB_WARLOCK)
	{
		result = "Warlock (";
		tmpf = GetHearts(player);
		tstr = ftos(tmpf);
		tstr = colstr(tstr, #COLSTR_NUMBERV);
		result = strcat(result, tstr);
		result = strcat(result, " èåáòôó)");
	}
	else if (jobk & #JOB_CHAPLAN)
		result = "Chaplan";//""Combat Chaplan";
	else if (jobk & #JOB_BERSERKER)
		result = "Berserker";//"Nordish Berserker";
	else if (jobk & #JOB_GUERILLA)
	{
		result = "Guerilla (";//"Communist Rebel";
		tmpf = GetMinePoints(player);
		tmpf = tmpf + GetMineSpentPoints(player);
		tstr = ftos(tmpf);
		tstr = colstr(tstr, #COLSTR_NUMBERV);
		result = strcat(result, tstr);
		result = strcat(result, " ðïéîôó)");
	}
	else if (jobk & #JOB_JUDOKA)
		result = "Judoka";//"Judo Black Belt";
	else if (jobk & #JOB_ARMY)
	{
		result = "Army (";//"Army Officer";
		tmpf = GetJobLevel(player, #JOB_ARMY);
		tstr = ftos(tmpf);
		tstr = colstr(tstr, #COLSTR_NUMBERV);
		result = strcat(result, tstr);
		result = strcat(result, " òåóåòöå)");
	}
	else if (jobk & #JOB_HACKER)
		result = "Hacker";
	else if (jobk & #JOB_MARTYR)
		result = "Martyr";
  	else if (jobk & #JOB_CRUSADER)
		result = "Crusader";
	else if (jobk & #JOB_TKD)
		result = "Taekwondo";//"Taekwondo Black Belt";	
	else if (jobk & #JOB_CANNIBAL)
	{
		result = "Cannibal (ìåöåì ";//"Nasty Cannibal";
		tmpf = player.cannibal_level; // STAL backport: Gorge keeps its level here
		tmpf = tmpf + 1;
		tstr = ftos(tmpf);
		tstr = colstr(tstr, #COLSTR_NUMBERV);
		result = strcat(result, tstr);
		result = strcat(result, ")");
	}
	else if (jobk & #JOB_PSION) // STAL: neo professions, no Pilot
		result = "Psion";
	else if (jobk & #JOB_DIVEBOMBER)
		result = "Divebomber";
	else if (jobk & #JOB_DEFLECTOR)
		result = "Deflector";
	else
		result = "ERROR!";

	result = padstr(result, #JOBS_PADDING);

	return result;
};

string(entity player) GetJobsDescription =
{
	local string result, st;

	local float numjobs;

	numjobs = GetNoJobs(player);

	if (!numjobs)
		return "";

	if (numjobs == 1)
	{
		result = "Êïâ: ";
		st = GetJobSingleDesc(player, player.job & #JOB_ALL); // done? *FIXME: Would the bugs on this be fixed by adding a & #JOB_ALL ?
		result = strcat(result, st);
	}
	else if (numjobs == 2)
	{
		result = "Êïâ±: ";
		st = GetJobSingleDesc(player, player.job & #JOB_ALL);
		result = strcat(result, st);

		result = strcat(result, "\nÊïâ²: ");
		st = GetJobSingleDesc(player, player.job2 & #JOB_ALL);
		result = strcat(result, st);
	}	
	else
	{
		result = "Êïâ±: ";
		st = GetJobSingleDesc(player, player.job & #JOB_ALL);
		result = strcat(result, st);

		result = strcat(result, "\nÊïâ²: ");
		st = GetJobSingleDesc(player, player.job2 & #JOB_ALL);
		result = strcat(result, st);

		result = strcat(result, "\nÊïâ³: ");
		st = GetJobSingleDesc(player, player.job3 & #JOB_ALL);
		result = strcat(result, st);
	}

	result = strcat(result, "\n\n");

	return result;
};

float() SID_Player =
{
	local entity player;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	player = self.enemy;

	if (player.classname != "player")
		return #FALSE;
	if (player.playerclass == #PC_UNDEFINED)
		return #FALSE;
	if (player.done_custom & #CUSTOM_BUILDING)
	{
		sprint(self, #PRINT_HIGH, "Player ", player.netname, " has entered the customize menu!\n");
		return #FALSE;
	}

	local string suffix;
	suffix = "\n\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\nîáíå: ";
	st = strcat(st, player.netname);

	st2 = "\nPlayer ãìáóó: ";

	if (player.playerclass == #PC_CUSTOM)
		tstr = TeamFortress_GetJobName(player.job);
	else
		tstr = TeamFortress_GetClassName(player.playerclass);

	st2 = strcat(st2, tstr);

	if (neo) // STAL: the Neo is shown as such
	if (player == neoLives)
	{
		tstr = colstr("Neo", #COLSTR_RED);
		st2 = strcat(st2, " - ");
		st2 = strcat(st2, tstr);
	}

	st2 = strcat(st2, "\n");

	st3 = "\nÓôáôõó: ";
	if (player.health > 0)
	{
		tstr = "Alive";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else if (player.health < #PLAYER_GIB_BELOWTHIS)
	{
		tstr = "Gibbed";
		tstr = colstr(tstr, #COLSTR_RED);
	}
	else
	{
		tstr = "Dead";
		tstr = colstr(tstr, #COLSTR_RED);
	}

	st3 = strcat(st3, tstr);

	st3 = strcat(st3, " - Äéóôáîãå: ");
	tmpf = DistanceBetween(self, player);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);

	st3 = strcat(st3, tstr);

	st4 = "\n\nHP: ";
	tstr = FormatSliderBar(17, player.health/player.max_health);
	st4 = strcat(st4, tstr);

	tmpf = floor((player.health/player.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n\n");
	st4 = strcat(st4, tstr);

	st5 = GetJobsDescription(player);

	st6 = "Íáø óðòåå: "; 
	tstr = ftos(player.pmax_spree);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st6 = strcat(st6, tstr);

	st6 = strcat(st6, " - Îõí Ãáðó: ");
	tstr = ftos(player.num_caps);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st6 = strcat(st6, tstr);

	centerprint(self, st, st2, st3, st4, st5, st6, suffix);

	return #TRUE;
};

string(entity disp) GetDispenserCaps =
{
	local string tstr, result;
	local float tmpf, iI;

	if (disp.all_active & #IMPROVED_ONE)
		iI = 2;
	else
		iI = 1;

	result = "Shellsº ";
	tmpf = floor(disp.ammo_shells);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_SHELLS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, " Nailsº ");
	tmpf = floor(disp.ammo_nails);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_NAILS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, "\nRocketsº ");
	tmpf = floor(disp.ammo_rockets);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_ROCKETS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, " Cellsº ");
	tmpf = floor(disp.ammo_cells);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_CELLS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, "\nArmorº ");
	tmpf = floor(disp.armorvalue);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_ARMOR * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, "\n");

	return result;
};

string(entity disp) GetUPDispenserCaps =
{
	local string tstr, result;
	local float tmpf, iI;

	if (disp.all_active & #IMPROVED_ONE)
		iI = 2;
	else
		iI = 1;

	result = "Detsº ";
	tmpf = floor(disp.ammo_detpack);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_DETS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, " C4'sº ");
	tmpf = floor(disp.ammo_c4det);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_DETS * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, " MKitº ");
	tmpf = floor(disp.ammo_medikit);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	result = strcat(result, tstr);

	result = strcat(result, "¯");

	tmpf = #BUILD_DISPENSER_MAX_MEDIKIT * iI;
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	result = strcat(result, tstr);

	result = strcat(result, "\n");

	return result;
};

float() SID_Dispenser =
{
	local entity disp;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	disp = self.enemy;

	if (disp.classname != "building_dispenser")
		return #FALSE;
	if (disp.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(disp.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Dispenser\nÏ÷îåò: ");
	st = strcat(st, disp.real_owner.netname);

	st = strcat(st, "\n\nÃïîôåîôó/ãáðáãéôéåó:\n\n");

	st2 = GetDispenserCaps(disp);

	if (disp.all_active & #IMPROVED_FOUR)
		st3 = GetUPDispenserCaps(disp);
	else
		st3 = "";

	// Bar
	st4 = "\nHP: ";
	tstr = FormatSliderBar(17, disp.health/disp.max_health);
	st4 = strcat(st4, tstr);

	tmpf = floor((disp.health/disp.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st4 = strcat(st4, tstr);

	// Distance
	st4 = strcat(st4, "\nÄéóôáîãå from äåöéãå: ");
	tmpf = DistanceBetween(self, disp);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st4 = strcat(st4, tstr);
	st4 = strcat(st4, "\n");

	if (disp.all_active)
	{
		st5 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (disp.all_active & #IMPROVED_ONE)
			st5 = strcat(st5, "Capacity increased\n");
		
		if (disp.all_active & #IMPROVED_TWO)
		{
			if (disp.all_active & #IMPROVED_FIVE)
			{
				if (disp.all_active & #IMPROVED_SIX)
					st5 = strcat(st5, "Level 3 ICE       \n");
				else
					st5 = strcat(st5, "Level 2 ICE       \n");
			}
			else
				st5 = strcat(st5, "Level 1 ICE       \n");
		}

		if (disp.all_active & #IMPROVED_THREE)
			st5 = strcat(st5, "Armor improved    \n");
		if (disp.all_active & #IMPROVED_FOUR)
			st5 = strcat(st5, "Upgraded type     \n");		
	}
	else
		st5 = "";

	if (disp.is_malfunctioning)
		st6 = "\nThis dispenser is hacked/malfunctioning!\n"; 
	else
		st6 = "";

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_FieldGen =
{
	local entity fgen;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	local entity othergen;

	fgen = self.enemy;

	if (fgen.classname != "building_fieldgen")
		return #FALSE;
	if (fgen.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(fgen.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Field Generator\nÏ÷îåò: ");
	st = strcat(st, fgen.real_owner.netname);

	// Report status
	tmpf = -1;
	st2 = "\n\nLink statusº ";
	if (fgen.has_holo == #FIELDGEN_ISENABLED)
	{
		tstr = "Enabled";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
		st2 = strcat(st2, tstr);

		othergen = Find_OtherGen(fgen);
		tmpf = DistanceBetween(fgen, othergen);
	}
	else if (fgen.has_holo == #FIELDGEN_ISDISABLED)
	{
		tstr = "Disabled";
		tstr = colstr(tstr, #COLSTR_RED);
		st2 = strcat(st2, tstr);
	}
	else if (fgen.has_holo == #FIELDGEN_ISIDLE)
	{
		st2 = strcat(st2, "Searching");
	}
	else if (fgen.has_holo == #FIELDGEN_ISOFF)
	{
		tstr = "Not working";
		tstr = colstr(tstr, #COLSTR_RED);
		st2 = strcat(st2, tstr);
	}
	else if (fgen.has_holo == #FIELDGEN_ISWORKING)
	{
		tstr = "Discharge";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
		st2 = strcat(st2, tstr);

		othergen = Find_OtherGen(fgen);
		tmpf = DistanceBetween(fgen, othergen);
	}

	// Show size of field
	if (tmpf != -1)
	{
		st3 = "\n\nÓéúå of the æïòãå æéåìä: ";
		tmpf = floor(tmpf);
		tstr = ftos(tmpf);
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_NUMBERV);
		else
			tstr = colstr(tstr, #COLSTR_NUMBER);
		st3 = strcat(st3, tstr);
	}	

	st4 = "\n\nCellsº ";
	tstr = ftos(fgen.ammo_cells);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st4 = strcat(st4, tstr);

	st4 = strcat(st4, " Distanceº ");
	tmpf = DistanceBetween(self, fgen);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st4 = strcat(st4, tstr);

	// HP bar
	st5 = "\n\nHP: ";
	tstr = FormatSliderBar(17, fgen.health/fgen.max_health);
	st5 = strcat(st5, tstr);

	tmpf = floor((fgen.health/fgen.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st5 = strcat(st5, tstr);

	// Hack improvements
	if (fgen.all_active)
	{
		st6 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (fgen.all_active & #IMPROVED_ONE)
			st6 = strcat(st6, "Capacity increased\n");
		
		if (fgen.all_active & #IMPROVED_TWO)
		{
			if (fgen.all_active & #IMPROVED_FIVE)
			{
				if (fgen.all_active & #IMPROVED_SIX)
					st6 = strcat(st6, "Level 3 ICE       \n");
				else
					st6 = strcat(st6, "Level 2 ICE       \n");
			}
			else
				st6 = strcat(st6, "Level 1 ICE       \n");
		}

		if (fgen.all_active & #IMPROVED_THREE)
			st6 = strcat(st6, "Armor improved    \n");
		if (fgen.all_active & #IMPROVED_FOUR)
			st6 = strcat(st6, "Extended range    \n");		
	}
	else
		st6 = "";

	if (fgen.is_malfunctioning)
		st6 = strcat(st6, "\nThis Field Gen is hacked/malfunctioning!\n");

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_SentryGun =
{
	local entity sentry;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	sentry = self.enemy;

	if (sentry.classname != "building_sentrygun")
		return #FALSE;
	if (sentry.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";

	tstr = GetTrueTeamName(sentry.real_owner.team_no);
	st = strcat(st, tstr);
	
	if (sentry.weapon == 1)
		st = strcat(st, " team Level 1 Sentry-Gun\nÏ÷îåò: ");
	else if (sentry.weapon == 2)
		st = strcat(st, " team Level 2 Sentry-Gun\nÏ÷îåò: ");
	else
		st = strcat(st, " team Level 3 Sentry-Gun\nÏ÷îåò: ");
	
	st = strcat(st, sentry.real_owner.netname);

	st2 = "\n\nFragsº ";
	tstr = ftos(sentry.frags);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st2 = strcat(st2, tstr);

	st2 = strcat(st2, " - Distanceº ");
	tmpf = DistanceBetween(self, sentry);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st2 = strcat(st2, tstr);

	st3 = "\n\nSentry statusº ";
	if (sentry.enemy)
	{
		tstr = "Attacking";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
		tstr = "Idling   ";
	
	if (sentry.ammo_shells <= 0 && sentry.ammo_rockets <= 0)
	{
		tstr = "No ammo  ";
		tstr = colstr(tstr, #COLSTR_RED);
	}
	else if (!sentry.enemy && sentry.ammo_shells <= 0)
	{
		tstr = "No shells";
		tstr = colstr(tstr, #COLSTR_RED);
	}

	st3 = strcat(st3, tstr);

	// HP bar
	st4 = "\n\nHP: ";
	tstr = FormatSliderBar(17, sentry.health/sentry.max_health);
	st4 = strcat(st4, tstr);

	tmpf = floor((sentry.health/sentry.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st4 = strcat(st4, tstr);

	// Hack improvements
	if (sentry.all_active)
	{
		st5 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (sentry.all_active & #IMPROVED_ONE)
			st5 = strcat(st5, "Capacity increased\n");
		
		if (sentry.all_active & #IMPROVED_TWO)
		{
			if (sentry.all_active & #IMPROVED_FIVE)
			{
				if (sentry.all_active & #IMPROVED_SIX)
					st5 = strcat(st5, "Level 3 ICE       \n");
				else
					st5 = strcat(st5, "Level 2 ICE       \n");
			}
			else
				st5 = strcat(st5, "Level 1 ICE       \n");
		}

		if (sentry.all_active & #IMPROVED_THREE)
			st5 = strcat(st5, "Armor improved    \n");
		if (sentry.all_active & #IMPROVED_FOUR)
			st5 = strcat(st5, "Enhanced circuits \n");		
	}
	else
		st5 = "";

	if (sentry.is_malfunctioning)
		st6 = "\nThis Sentry is hacked/malfunctioning!\n";
	else
		st6 = "";

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_Tesla =
{
	local entity tesla;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	tesla = self.enemy;

	if (tesla.classname != "building_tesla")
		return #FALSE;
	if (tesla.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(tesla.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Tesla Coil\nÏ÷îåò: ");
	st = strcat(st, tesla.real_owner.netname);

	st2 = "\n\nTesla statsº (";
	tstr = ftos(tesla.ammo_shells);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);
	st2 = strcat(st2, "¯");
	tstr = ftos(tesla.ammo_nails);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);
	st2 = strcat(st2, "¯");
	tstr = ftos(tesla.ammo_rockets);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);
	
	tmpf = CountBits(tesla.tf_items, 24) - 1; // TOCHECK: why -1? what bit is there from the start?
	st2 = strcat(st2, ") Miscº ");
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);

	st3 = "\n\nKillsº ";
	tstr = ftos(tesla.frags);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);
	st3 = strcat(st3, " - Distanceº ");
	tmpf = DistanceBetween(self, tesla);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);

	st3 = strcat(st3, "\n\nTesla statusº ");
	if (tesla.waitmax)
	{
		tstr = "Attacking";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
		tstr = "Idling   ";
	
	if (tesla.ammo_cells <= 0)
	{
		tstr = "No cells ";
		tstr = colstr(tstr, #COLSTR_RED);
	}
	
	st3 = strcat(st3, tstr);

	// HP bar
	st4 = "\n\nHP: ";
	tstr = FormatSliderBar(17, tesla.health/tesla.max_health);
	st4 = strcat(st4, tstr);

	tmpf = floor((tesla.health/tesla.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st4 = strcat(st4, tstr);

	// Hack improvements
	if (tesla.all_active)
	{
		st5 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (tesla.all_active & #IMPROVED_ONE)
			st5 = strcat(st5, "Capacity increased\n");
		
		if (tesla.all_active & #IMPROVED_TWO)
		{
			if (tesla.all_active & #IMPROVED_FIVE)
			{
				if (tesla.all_active & #IMPROVED_SIX)
					st5 = strcat(st5, "Level 3 ICE       \n");
				else
					st5 = strcat(st5, "Level 2 ICE       \n");
			}
			else
				st5 = strcat(st5, "Level 1 ICE       \n");
		}

		if (tesla.all_active & #IMPROVED_THREE)
			st5 = strcat(st5, "Armor improved    \n");
		if (tesla.all_active & #IMPROVED_FOUR)
			st5 = strcat(st5, "Enhanced circuits \n");		
	}
	else
		st5 = "";

	if (tesla.is_malfunctioning)
		st6 = "\nThis Tesla is hacked/malfunctioning!\n";
	else
		st6 = "";

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_Camera =
{
	local entity camera;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	camera = self.enemy;

	if (camera.classname != "building_camera")
		return #FALSE;
	if (camera.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(camera.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Security-Camera\nÏ÷îåò: ");
	st = strcat(st, camera.real_owner.netname);

	st3 = ""; st4 = "";

	st2 = "\n\nDistance from viewº ";
	tmpf = DistanceBetween(self, camera);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st2 = strcat(st2, tstr);

	// HP bar
	st5 = "\n\nHP: ";
	tstr = FormatSliderBar(17, camera.health/camera.max_health);
	st5 = strcat(st5, tstr);

	tmpf = floor((camera.health/camera.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st5 = strcat(st5, tstr);

	// Hack-improvements
	if (camera.all_active)
	{
		st6 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (camera.all_active & #IMPROVED_ONE)
			st6 = strcat(st6, "Extended range    \n");
		
		if (camera.all_active & #IMPROVED_TWO)
		{
			if (camera.all_active & #IMPROVED_FIVE)
			{
				if (camera.all_active & #IMPROVED_SIX)
					st6 = strcat(st6, "Level 3 ICE       \n");
				else
					st6 = strcat(st6, "Level 2 ICE       \n");
			}
			else
				st6 = strcat(st6, "Level 1 ICE       \n");
		}

		if (camera.all_active & #IMPROVED_THREE)
			st6 = strcat(st6, "Armor improved    \n");
	}
	else
		st6 = "";


	if (camera.is_malfunctioning)
		st6 = strcat(st6, "\nThis Camera is hacked/malfunctioning!\n");

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_Sensor =
{
	local entity sensor;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	sensor = self.enemy;

	if (sensor.classname != "building_sensor")
		return #FALSE;
	if (sensor.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(sensor.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Motion-Sensor\nÏ÷îåò: ");
	st = strcat(st, sensor.real_owner.netname);

	st2 = "\n\nStatusº ";
	if (sensor.skin == 0)
	{
		tstr = "Alarm!";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
		tstr = "Idling";
	
	st2 = strcat(st2, tstr);
	st2 = strcat(st2, " - Distanceº ");
	tmpf = DistanceBetween(self, sensor);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st2 = strcat(st2, tstr);

	st3 = ""; st4 = "";

	// HP bar
	st5 = "\n\nHP: ";
	tstr = FormatSliderBar(17, sensor.health/sensor.max_health);
	st5 = strcat(st5, tstr);

	tmpf = floor((sensor.health/sensor.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st5 = strcat(st5, tstr);

	// Hack-improvements
	if (sensor.all_active)
	{
		st6 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (sensor.all_active & #IMPROVED_ONE)
			st6 = strcat(st6, "Extended range    \n");
		
		if (sensor.all_active & #IMPROVED_TWO)
		{
			if (sensor.all_active & #IMPROVED_FIVE)
			{
				if (sensor.all_active & #IMPROVED_SIX)
					st6 = strcat(st6, "Level 3 ICE       \n");
				else
					st6 = strcat(st6, "Level 2 ICE       \n");
			}
			else
				st6 = strcat(st6, "Level 1 ICE       \n");
		}

		if (sensor.all_active & #IMPROVED_THREE)
			st6 = strcat(st6, "Armor improved    \n");
		if (sensor.all_active & #IMPROVED_FOUR)
			st6 = strcat(st6, "Spy detector      \n");		
		if (sensor.all_active & #IMPROVED_SEVEN)
			st6 = strcat(st6, "Thief revealer    \n");				
	}
	else
		st6 = "";


	if (sensor.is_malfunctioning)
		st6 = strcat(st6, "\nThis Sensor is hacked/malfunctioning!\n");

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

entity(entity tele1) GetMyOtherTele =
{
	local entity te;

	te = world;

	te = find(world, classname, "building_teleporter");

	while (te)
	{
		if (te != tele1)
		if (te.real_owner == tele1.real_owner)
			return te;

		te = find(te, classname, "building_teleporter");
	}

	return world;
};

float() SID_Teleporter =
{
	local entity tele, othertele;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf, boolt;
	tele = self.enemy;

	if (tele.classname != "building_teleporter")
		return #FALSE;
	if (tele.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(tele.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Teleporter\nÏ÷îåò: ");
	st = strcat(st, tele.real_owner.netname);

	othertele = GetMyOtherTele(tele);

	st2 = "\n\nÔåìåðïòôåò statusº\n\n";

	boolt = #FALSE;

	if (othertele)
	{
		if (DistanceBetween(tele, othertele) > #TELEPORTER_RANGE &&
			!(tele.all_active & #IMPROVED_FOUR || othertele.all_active & #IMPROVED_FOUR))
		{
			tstr = "Out of range";
			tstr = colstr(tstr, #COLSTR_RED);
		}
		else if (tele.ammo_cells < #TELEPORTER_CELLS)
		{
			tstr = "Out of power";
			tstr = colstr(tstr, #COLSTR_RED);
		}
		else if (othertele.ammo_cells < #TELEPORTER_CELLS)
		{
			tstr = "Not enough cells on link";
			tstr = colstr(tstr, #COLSTR_RED);
		}
		else
		{
			tstr = "Enabled and working";
			if (self.#cprint_fx & 1)
				tstr = colstr(tstr, #COLSTR_RED);

			boolt = #TRUE;
		}
	}
	else
		tstr = "No other teleporter";

	st2 = strcat(st2, tstr);
	
	st3 = "\n\nCellsº ";
	tstr = ftos(tele.ammo_cells);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st3 = strcat(st3, tstr);
	st3 = strcat(st3, "¯");
	tstr = ftos(tele.maxammo_cells);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);
	st3 = strcat(st3, " - Distanceº ");
	tmpf = DistanceBetween(self, tele);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);
	
	if (boolt)
	{
		st4 = "\n\nWorking òïõôå distanceº ";
		tmpf = DistanceBetween(tele, othertele);
		tmpf = floor(tmpf);
		tstr = ftos(tmpf);
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_NUMBERV);
		else
			tstr = colstr(tstr, #COLSTR_NUMBER);
		st4 = strcat(st4, tstr);
	}
	else
		st4 = "";

	// HP bar
	st5 = "\n\nHP: ";
	tstr = FormatSliderBar(17, tele.health/tele.max_health);
	st5 = strcat(st5, tstr);

	tmpf = floor((tele.health/tele.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st5 = strcat(st5, tstr);

	// Hack-improvements
	if (tele.all_active)
	{
		st6 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (tele.all_active & #IMPROVED_ONE)
			st6 = strcat(st6, "Capacity increased\n");
		
		if (tele.all_active & #IMPROVED_TWO)
		{
			if (tele.all_active & #IMPROVED_FIVE)
			{
				if (tele.all_active & #IMPROVED_SIX)
					st6 = strcat(st6, "Level 3 ICE       \n");
				else
					st6 = strcat(st6, "Level 2 ICE       \n");
			}
			else
				st6 = strcat(st6, "Level 1 ICE       \n");
		}

		if (tele.all_active & #IMPROVED_THREE)
			st6 = strcat(st6, "Armor improved    \n");
		if (tele.all_active & #IMPROVED_FOUR)
			st6 = strcat(st6, "Extended range    \n");		
	}
	else
		st6 = "";


	if (tele.is_malfunctioning)
		st6 = strcat(st6, "\nThis teleporter is hacked/malfunctioning!\n");
	
	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_MiniTurret =
{
	local entity mini;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	mini = self.enemy;

	if (mini.classname != "building_miniturret")
		return #FALSE;
	if (mini.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(mini.real_owner.team_no);
	st = strcat(st, tstr);
	
	st = strcat(st, " team Mini-Turret\nÏ÷îåò: ");
	st = strcat(st, mini.real_owner.netname);

	st2 = "";

	st3 = "\n\nKillsº ";
	tstr = ftos(mini.frags);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);
	st3 = strcat(st3, " - Distanceº ");
	tmpf = DistanceBetween(self, mini);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);

	st3 = strcat(st3, "\n\nMini-Turret statusº ");
	if (mini.enemy)
	{
		tstr = "Attacking";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
		tstr = "Idling   ";
	
	if (mini.ammo_shells <= 0)
	{
		tstr = "No shells";
		tstr = colstr(tstr, #COLSTR_RED);
	}
	
	st3 = strcat(st3, tstr);

	// HP bar
	st4 = "\n\nHP: ";
	tstr = FormatSliderBar(17, mini.health/mini.max_health);
	st4 = strcat(st4, tstr);

	tmpf = floor((mini.health/mini.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st4 = strcat(st4, tstr);

	// Hack improvements
	if (mini.all_active)
	{
		st5 = "\nÈáãë-éíðòïöåíåîôó:\n\n";

		if (mini.all_active & #IMPROVED_ONE)
			st5 = strcat(st5, "Capacity increased\n");
		
		if (mini.all_active & #IMPROVED_TWO)
		{
			if (mini.all_active & #IMPROVED_FIVE)
			{
				if (mini.all_active & #IMPROVED_SIX)
					st5 = strcat(st5, "Level 3 ICE       \n");
				else
					st5 = strcat(st5, "Level 2 ICE       \n");
			}
			else
				st5 = strcat(st5, "Level 1 ICE       \n");
		}

		if (mini.all_active & #IMPROVED_THREE)
			st5 = strcat(st5, "Armor improved    \n");
		if (mini.all_active & #IMPROVED_FOUR)
			st5 = strcat(st5, "Enhanced circuits \n");		
	}
	else
		st5 = "";

	if (mini.is_malfunctioning)
		st6 = "\nThis Turret is hacked/malfunctioning!\n";
	else
		st6 = "";

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

void(entity monst) SID_GENERIC_Monster =
{
	local string tstr, st, st2, st3, st4, st5, st6;
	local string suffix;
	local float tmpf;

	suffix = "\n\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(monst.real_owner.team_no);
	st = strcat(st, tstr);	
	st = strcat(st, " team ");
	tstr = GetMonsterNameByType(monst.#monster_type);
	st = strcat(st, tstr);
	st = strcat(st, "\nÏ÷îåò: ");
	st = strcat(st, monst.real_owner.netname);

	st = strcat(st, "\n\nÎáíå: ");
	st = strcat(st, monst.netname);

	st2 = "\n\nMonster levelº ";
	tmpf = rint(monst.#monster_level * 100);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);
	st2 = strcat(st2, "¥ Staminaº ");
	tmpf = rint(monst.#stamina_lvl * 100);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st2 = strcat(st2, tstr);
	st2 = strcat(st2, "¥\n\nKillsº ");

	tstr = ftos(monst.frags);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st2 = strcat(st2, tstr);

	st2 = strcat(st2, " Statusº ");
	if (monst.enemy)
	{
		if (monst.#monster_type == #MONSTER_GREMLIN)
		{
			if (monst.last_push)
				tstr = "Gorging  ";
			else
				tstr = "Attacking";
		}
		else
			tstr = "Attacking";
		
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
	{
		if (monst.penance_time == 0)
			tstr = "Idling   ";
		else if (monst.penance_time == 1)
			tstr = "Following";
		else if (monst.penance_time == 2)
			tstr = "On Patrol";
	}

	st2 = strcat(st2, tstr);

	// HP bar
	st3 = "\n\nHP: ";
	tstr = FormatSliderBar(17, monst.health/monst.max_health);
	st3 = strcat(st3, tstr);

	tmpf = floor((monst.health/monst.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st3 = strcat(st3, tstr);
	
	// Distance
	st4 = "\nDistanceº ";
	tmpf = DistanceBetween(self, monst);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st4 = strcat(st4, tstr);
	st4 = strcat(st4, " Max HPº ");
	tmpf = floor(monst.max_health);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st4 = strcat(st4, tstr);

	st5 = ""; st6 = "";

	if (monst.#monster_type == #MONSTER_GREMLIN)
	{
		st5 = "\n\nGremlin has ";
		tmpf = CountBits(monst.weapons_carried, 24);
		tstr = ftos(tmpf);
		tstr = colstr(tstr, #COLSTR_NUMBER);
		st5 = strcat(st5, tstr);
		if (tmpf == 1)
			st5 = strcat(st5, " weapon");
		else
			st5 = strcat(st5, " weapons");
	}

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
};

float() SID_Fiend =
{
	local entity fiend;
	
	fiend = self.enemy;

	if (fiend.classname != "monster_demon1")
		return #FALSE;
	if (fiend.health <= 0)
		return #FALSE;

	SID_GENERIC_Monster(fiend);

	return #TRUE;
};

float() SID_Army =
{
	local entity armyb;
	local string tstr, st, st2, st3, st4, st5, st6;
	local float tmpf;
	armyb = self.enemy;

	if (armyb.classname != "monster_army")
		return #FALSE;
	if (armyb.health <= 0)
		return #FALSE;

	local string suffix;
	suffix = "\npress  to exit inspection‘";
	
	self.#cprint_fx = self.#cprint_fx + 1;
	
	if (self.#cprint_fx & 1)
		suffix = colstr(suffix, #COLSTR_RED);

	st = "\n\n\n\n\n\n";
	tstr = GetTrueTeamName(armyb.real_owner.team_no);
	st = strcat(st, tstr);	
	st = strcat(st, " team Army Soldier\nÏ÷îåò: ");
	st = strcat(st, armyb.real_owner.netname);

	st2 = "\n\nNameº ";
	st2 = strcat(st2, armyb.netname);
	st2 = strcat(st2, "\nRankº ");
	st2 = strcat(st2, armyb.undercover_name);

	st3 = "\n\nKillsº ";
	tstr = ftos(armyb.frags);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st3 = strcat(st3, tstr);
	st3 = strcat(st3, " Distanceº ");
	tmpf = DistanceBetween(self, armyb);
	tmpf = floor(tmpf);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBERV);
	st3 = strcat(st3, tstr);

	// Soldier status
	st4 = "\n\nÓïìäéåò statusº ";
	if (armyb.enemy)
	{
		tstr = "Attacking";
		if (self.#cprint_fx & 1)
			tstr = colstr(tstr, #COLSTR_RED);
	}
	else
	{
		if (armyb.goalentity == armyb.real_owner)
			tstr = "Following";
		else if (armyb.goalentity != world)
			tstr = "On Patrol";
		else
			tstr = "Standing ";
	}
	st4 = strcat(st4, tstr);

	// HP bar
	st5 = "\n\nHP: ";
	tstr = FormatSliderBar(17, armyb.health/armyb.max_health);
	st5 = strcat(st5, tstr);

	tmpf = floor((armyb.health/armyb.max_health)*100);
	tmpf = bound(0, tmpf, 1000);

	tstr = ftos(tmpf);
	if (tmpf < 10)
		tstr = strcat("   ", tstr);
	else if (tmpf < 100)
		tstr = strcat("  ", tstr);
	else
		tstr = strcat(" ", tstr);

	tstr = colstr(tstr, #COLSTR_NUMBER);

	tstr = strcat(tstr, "¥\n");
	st5 = strcat(st5, tstr);

	// Weapons
	tmpf = CountBits(armyb.weapons_carried, 24);
	tstr = ftos(tmpf);
	tstr = colstr(tstr, #COLSTR_NUMBER);
	st6 = "\nThis soldier has ";
	st6 = strcat(st6, tstr);
	st6 = strcat(st6, " weapons\n");

	centerprint(self,st,st2,st3,st4,st5,st6,suffix);
	
	return #TRUE;
};

float() SID_Shambler =
{
	local entity shambler;
	
	shambler = self.enemy;

	if (shambler.classname != "monster_shambler")
		return #FALSE;
	if (shambler.health <= 0)
		return #FALSE;

	SID_GENERIC_Monster(shambler);

	return #TRUE;
};

float() SID_Scrag =
{
	local entity scrag;
	
	scrag = self.enemy;

	if (scrag.classname != "monster_wizard")
		return #FALSE;
	if (scrag.health <= 0)
		return #FALSE;

	SID_GENERIC_Monster(scrag);

	return #TRUE;
};

float() SID_Fish =
{
	local entity fish;
	
	fish = self.enemy;

	if (fish.classname != "monster_fish")
		return #FALSE;
	if (fish.health <= 0)
		return #FALSE;

	SID_GENERIC_Monster(fish);

	return #TRUE;
};

float() SID_Gremlin =
{
	local entity gremlin;
	
	gremlin = self.enemy;

	if (gremlin.classname != "monster_gremlin")
		return #FALSE;
	if (gremlin.health <= 0)
		return #FALSE;

	SID_GENERIC_Monster(gremlin);

	return #TRUE;
};
