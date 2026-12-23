/*=======================================================//
// ccenter.QC - CustomTF 3.2.OfN          - 30/03/2022 - //
// by Sergio FumaÒa Grunwaldt - OfteN [cp]               //
=========================================================//
 Contains what belongs to the command center from cameras
---------------------------------------------------------//
 I finally got crazy and added this file containing all
 the code related to the "Command Center" which is 
 accessible through security cameras. Menus and various
 functions and statistics, related to gameplay.
=========================================================*/

#ifdef COMMAND_CENTER // Only compile CC code if enabled

// Menus for command center
#define CCMENU_NONE     0
#define CCMENU_DEFAULT  1

// Status flags/bit on has_camera for player ent to keep our last modes
#define CCMODE_DEVSTATUS 2 // We don't use 1 as that indicates camera is up for us
#define CCMODE_DEVHACKED 4
#define CCMODE_MONSTERS  8
#define CCMODE_HOSTILE  16
#define CCMODE_SCANOFF  32

// Scanning/Processing states
#define CCSCAN_SENTRIES    1
#define CCSCAN_TESLAS      2
#define CCSCAN_MINITURRETS 3
#define CCSCAN_MAPTURRETS  4
#define CCSCAN_TELES       5
#define CCSCAN_FGENS       6
#define CCSCAN_CAMERAS     7
#define CCSCAN_SENSORS     8
#define CCSCAN_DISPENSERS  9
#define CCSCAN_AI_MONSTERS 10
#define CCSCAN_NUM_SCANS   10 // Must be the same as last scan

// Rates for the CC
#define CCSCAN_RATE_SCAN    0.1
#define CCSCAN_RATE_START   ((#CCSCAN_NUM_SCANS * #CCSCAN_RATE_SCAN) + 0.2)
#define CC_TIME_OFFSET      0.5 // time added for margin on loading software screen
#define CC_DELAY_AFTER      1 // Seconds of time for being able to scan again manually

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For the player entity:
----------------------

.ccenter       - (dedicated field) Points to the command center entity
.has_camera    - Currently has_camera, 0 if no camera, otherwise we store CC cam states in here

For the Command Center entity:
------------------------------

.building      - Points to the security camera
.real_owner    - Points to us (the player)
on has_x       - Where x is sentry, tesla etc
	(1st byte) - Number of that entity kind for the teammates
	(2nd byte) - Number of visible
	(3rd byte) - Number of owned
on defined has_e_x - Where x is sentry, tesla etc
	(1st byte) - Number of that entity kind for the hostile teams
	(2nd byte) - Number of visible
	(3rd byte) - Number of owned
has_f_monsters - same as above but for friendly monsters
has_e_monsters - same as above but for hostile monsters
..and more, listed below this...

================================================================================================*/

// Preprocessor handled fields
#define cc_scan             tfstate // On CC Ent
#define cc_isInitialized    airstrike_time
// ------------------ Stats fields ------------------------//
#define has_f_monsters      airstrike_ready
#define has_mapturret       inf_displayed
// Enemy stuff fields
#define has_e_sentry        dstuff1
#define has_e_tesla         dstuff2
#define has_e_mini          dstuff3
#define has_e_mapturret     dstuff4
#define has_e_teleporter    dstuff5
#define has_e_fieldgen      gstuff1
#define has_e_camera        gstuff2
#define has_e_sensor        gstuff3
#define has_e_dispenser     gstuff4
#define has_e_monsters      gstuff5
// Hack fields - friendly
#define f_hack_sentry       inflicted_dmg
#define f_hack_tesla        plasmacount
#define f_hack_mini         plasmatime
#define f_hack_mapturret    current_weapon
#define f_hack_teleporter   weapons_carried
#define f_hack_fieldgen     suicide_time
#define f_hack_camera       respawn_time
#define f_hack_sensor       real_frags
#define f_hack_dispenser    building_wait
// Hack fields - hostile ents
#define e_hack_sentry       infection_team_no
#define e_hack_tesla        lives
#define e_hack_mini         old_team_no
#define e_hack_mapturret    menu_displaytime
#define e_hack_teleporter   menu_count
#define e_hack_fieldgen     current_menu
#define e_hack_camera       motd
#define e_hack_sensor       weaponmode
#define e_hack_dispenser    maxarmor
// Monsters friendly
#define f_monst_scrag       armor_allowed
#define f_monst_piranha     items_allowed
#define f_monst_fiend       maxammo_rockets
#define f_monst_gremlin     maxammo_cells
#define f_monst_shambler    maxammo_shells
#define f_monst_army        maxammo_nails
#define f_monst_dog         option // January 2023
// Monsters hostile ents holder field
#define e_monst_scrag       playertime
#define e_monst_piranha     volume // January 2024 changed from -> due to removal of this field -> //team_added_score
#define e_monst_fiend       reload_laser_cannon
#define e_monst_gremlin     aura_time
#define e_monst_shambler    aura
#define e_monst_army        AIRG_FireCount
#define e_monst_dog         admin_flag // January 2023
// Monsters hostile hp average fields
#define e_hp_scrag          duration
#define e_hp_piranha        rotate_type
#define e_hp_fiend          endtime
#define e_hp_gremlin        has_holo
#define e_hp_shambler       cluster_mode
#define e_hp_army           stored_deathmsg
#define e_hp_dog            is_connected // January 2023
/* POSSIBLE CANDIDATES FOR MORE:
admin_flag
is_connected
option
option2
is_killed
is_cameraviewing*/
// ---------------- End Stats fields ----------------------//

// Forward declarations
void() CCM_Default;
void() CC_think;
float(string namestr, .string strfield, float teammate) CC_ScanFieldname;
void(float typescan) CC_ScanFor;
string(float tfield, string namestr) CC_FormatScan;
float(entity tbuild) IsUpgradedBuilding;
void(entity cc, float kbuild, float newval) PutFriendlyHackFloat;
void(entity cc, float kbuild, float newval) PutEnemyHackFloat;
float(entity cc, float kbuild) GetEnemyHackFloat;
float(entity cc, float kbuild) GetFriendlyHackFloat;
float(entity cc, float kmonst) GetEnemyMonsterFloat;
void(entity cc, float kmonst, float newval) PutEnemyMonsterFloat;
float(entity cc, float kmonst) GetEnemyMonsterHPFloat;
void(entity cc, float kmonst, float newval) PutEnemyMonsterHPFloat;
void() CC_FireFaceRecognition;
void() CC_IdentifyDamaged;
void() CC_IdentifyHacked;

//=============================================================================================
// Initialize the Command Center stuff, self is the player, camera ent passed in

void(entity cam) CC_Init =
{
	self.current_menu = #CCMENU_DEFAULT;
	self.menu_count = #MENU_REFRESH_RATE + 1; // Force first draw of menu

	if (!self.ccenter)
		self.ccenter = spawn();
	else
		sprint(self,#PRINT_HIGH,"BUG: Error in command center spawn(), tell OfteN\n");

	BackFlash(self, 4);

	CuTFMenuSound(#MENUSOUND_BROWSE);

	if (self.has_camera & #CCMODE_SCANOFF)
		self.current_menu = #CCMENU_NONE;
	
	// Assign entity pointers
	self.ccenter.building = cam;
	self.ccenter.real_owner = self;
	self.ccenter.nextthink = time + #CCSCAN_RATE_SCAN;
	self.ccenter.think = CC_think;

	self.ccenter.#cc_scan = 0;

	self.ccenter.#cc_isInitialized = time + #CCSCAN_RATE_START;

	if (!(self.has_camera & (#CCMODE_DEVSTATUS | #CCMODE_DEVHACKED | #CCMODE_MONSTERS))) // No mode set on player yet?
		self.has_camera = self.has_camera | #CCMODE_DEVSTATUS; // Defaultize
};

//============================================================================================
// Cleans up everything on switch from camera for the player (which is self)

void() CC_Quit =
{
	CenterPrint(self,"");

	if (self.ccenter)
		dremove(self.ccenter);
	else
		sprint(self,#PRINT_HIGH,"BUG: Error in command center removal! tell OfteN\n");

	CuTFMenuSound(#MENUSOUND_SELL);
	BackFlash(self, 2);

	self.ccenter = world;
};

//===========================================================================================
// Displays menus (subset using the same field as normal TF menus)

void() CC_Display =
{
	if (self.menu_count > #MENU_REFRESH_RATE) // Did we hit update threshold?
	{
		self.menu_count = 0; // Ok, reset counter and go ahead
	}
	else
	{
		self.menu_count = self.menu_count + 1; // We should wait for update screen still
		return;
	}

	if (self.current_menu == #CCMENU_NONE) // Menu disabled
		return;

	// Walk through all possible choices
	if (self.current_menu == #CCMENU_DEFAULT)
		CCM_Default();
};

//================================================================================================
// Handles input while command center is enabled

void(float inp) CC_Input =
{
	if (inp == 9)
	{
		if (self.current_menu == #CCMENU_NONE)
		{
			self.current_menu = #CCMENU_DEFAULT;
			self.menu_count = #MENU_REFRESH_RATE + 1; // Force first draw of menu
			self.has_camera = self.has_camera - (self.has_camera & #CCMODE_SCANOFF);
		}
		else
		{
			self.current_menu = #CCMENU_NONE;
			self.menu_count = #MENU_REFRESH_RATE + 1; // Force first draw of menu
			CenterPrint(self,"Toggling scanners and sensors...\n\nPress ¢õ¢ to log in back into the system");
			self.StatusRefreshTime = time + 1.5; // STAL backport: CuTF 09's status delay
			self.has_camera = self.has_camera | #CCMODE_SCANOFF;
		}

		BackFlash(self, 4);
		CuTFMenuSound(#MENUSOUND_BROWSE);
		self.impulse = 0;
	}
	else if (inp == 10)
	{
		SwitchFromCamera(#TRUE);
		self.impulse = 0;
	}
	else if (self.ccenter.#cc_isInitialized + #CC_TIME_OFFSET > time)
	{
		self.impulse = 0;
	}
	else if (inp == 7)
	{
		if (self.has_camera & #CCMODE_HOSTILE)
		{
			self.has_camera = self.has_camera - (self.has_camera & #CCMODE_HOSTILE);
			CuTFMenuSound(#MENUSOUND_BROWSE);
			NoCprintFX();
			self.menu_count = 0;
			CCM_Default();
		}
		self.impulse = 0;
	}
	else if (inp == 8)
	{
		if (!(self.has_camera & #CCMODE_HOSTILE))
		{
			self.has_camera = self.has_camera | #CCMODE_HOSTILE;
			CuTFMenuSound(#MENUSOUND_BROWSE);
			NoCprintFX();
			self.menu_count = 0;
			CCM_Default();
		}
		self.impulse = 0;
	}
	else if (inp >= 1 && inp <= 3)
	{
		if (self.ccenter.attack_finished > time)
		{
			self.impulse = 0;
			return;
		}
		else if (inp == 1) // Face recognition
		{
			CC_FireFaceRecognition();
		}
		else if (inp == 2) // Damaged devices
		{
			CC_IdentifyDamaged();
		}
		else // Hacked devices
		{
			CC_IdentifyHacked();
		}

		CuTFMenuSound(#MENUSOUND_BUY);
		NoCprintFX();
		self.menu_count = 0;
		self.ccenter.attack_finished = time + #CC_DELAY_AFTER;
		CCM_Default();
		self.impulse = 0;
	}
	else if (inp > 3 && inp < 7)
	{		
		local float tf;
		tf = self.has_camera & (#CCMODE_DEVSTATUS | #CCMODE_DEVHACKED | #CCMODE_MONSTERS);

		self.has_camera = self.has_camera - (self.has_camera & (#CCMODE_DEVSTATUS | #CCMODE_DEVHACKED | #CCMODE_MONSTERS));

		if (inp == 4)
			self.has_camera = self.has_camera | #CCMODE_DEVSTATUS;
		else if (inp == 5)
			self.has_camera = self.has_camera | #CCMODE_DEVHACKED;
		else
			self.has_camera = self.has_camera | #CCMODE_MONSTERS;

		if ((self.has_camera & tf) != tf) // Changed anything on mode?
		{
			CuTFMenuSound(#MENUSOUND_BROWSE);
			NoCprintFX();
			self.menu_count = 0;
			CCM_Default();
		}
		self.impulse = 0;
	}
};

//==========================================================================================
// Default menu for command center

void() CCM_Default =
{
	local string st, st2, st3, st4, st5, st6;

	st = "";
	st2 = "";
	st3 = "";

	self.#cprint_fx = self.#cprint_fx + 1;

	if (self.ccenter.#cc_isInitialized + #CC_TIME_OFFSET > time)
	{
		st = FormatSliderBar(17, 1 - ((self.ccenter.#cc_isInitialized - time)/#CCSCAN_RATE_START));
		st2 = "Loading software...\n\n";
		if (self.#cprint_fx & 1)
			st2 = colstr(st2,#COLSTR_MIX1);
		else
			st2 = colstr(st2,#COLSTR_MIX2);
		CenterPrint2(self, st2,st);
		return;
	}

	if (self.has_camera & #CCMODE_DEVSTATUS) // Enumeration
	{
		if (self.has_camera & #CCMODE_HOSTILE) // Hostile enum
		{			
			if (self.ccenter.#has_e_sentry)
				st = CC_FormatScan(self.ccenter.#has_e_sentry, "\n”ÂÓÙÚ˘ ÁıÓÛ: ");
			
			if (self.ccenter.#has_e_tesla)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_tesla, "\n‘ÂÛÏ· „ÔÈÏÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_mini)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_mini, "\nÕÈÓÈ-ÙıÚÚÂÙÛ:");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_mapturret)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_mapturret, "\nÕ· ÙıÚÚÂÙÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_teleporter)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_teleporter, "\n‘ÂÏÂÔÚÙÂÚÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_fieldgen)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_fieldgen, "\n∆ÈÂÏ‰ ÁÂÓÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_camera)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_camera, "\n√·ÌÂÚ·Û:     ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_sensor)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_sensor, "\nÕÔÙÈÔÓ ÛÂÓÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_dispenser)
			{
				st2 = CC_FormatScan(self.ccenter.#has_e_dispenser, "\nƒÈÛÂÓÛÂÚÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_sentry | self.ccenter.#has_e_tesla | self.ccenter.#has_e_mini | self.ccenter.#has_e_mapturret | self.ccenter.#has_e_teleporter | self.ccenter.#has_e_fieldgen | self.ccenter.#has_e_camera | self.ccenter.#has_e_sensor | self.ccenter.#has_e_dispenser)
				st3 = " Devices enum …„Â/÷ÈÛ/»–% \n";
			else
				st3 = "No machines have been found!";
		}
		else // Friendly status enum
		{				
			if (self.ccenter.has_sentry)
				st = CC_FormatScan(self.ccenter.has_sentry, "\n”ÂÓÙÚ˘ ÁıÓÛ: ");
			
			if (self.ccenter.has_tesla)
			{
				st2 = CC_FormatScan(self.ccenter.has_tesla, "\n‘ÂÛÏ· „ÔÈÏÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_mini)
			{
				st2 = CC_FormatScan(self.ccenter.has_mini, "\nÕÈÓÈ-ÙıÚÚÂÙÛ:");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_mapturret)
			{
				st2 = CC_FormatScan(self.ccenter.#has_mapturret, "\nÕ· ÙıÚÚÂÙÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_teleporter)
			{
				st2 = CC_FormatScan(self.ccenter.has_teleporter, "\n‘ÂÏÂÔÚÙÂÚÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_fieldgen)
			{
				st2 = CC_FormatScan(self.ccenter.has_fieldgen, "\n∆ÈÂÏ‰ ÁÂÓÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_camera)
			{
				st2 = CC_FormatScan(self.ccenter.has_camera, "\n√·ÌÂÚ·Û:     ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_sensor)
			{
				st2 = CC_FormatScan(self.ccenter.has_sensor, "\nÕÔÙÈÔÓ ÛÂÓÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_dispenser)
			{
				st2 = CC_FormatScan(self.ccenter.has_dispenser, "\nƒÈÛÂÓÛÂÚÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_sentry | self.ccenter.has_tesla | self.ccenter.has_mini | self.ccenter.#has_mapturret | self.ccenter.has_teleporter | self.ccenter.has_fieldgen | self.ccenter.has_camera | self.ccenter.has_sensor | self.ccenter.has_dispenser)
				st3 = " Devices enum œ˜Ó/÷ÈÛ/‘Â·Ì\n";
			else
				st3 = "No machines have been found!";
		}
	}
	else if (self.has_camera & #CCMODE_DEVHACKED) // Hacked info
	{
		if (self.has_camera & #CCMODE_HOSTILE) // Hostile hacked
		{
			if (self.ccenter.#has_e_sentry)
				st = CC_FormatScan(self.ccenter.#e_hack_sentry, "\n”ÂÓÙÚ˘ ÁıÓÛ: ");
			
			if (self.ccenter.#has_e_tesla)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_tesla, "\n‘ÂÛÏ· „ÔÈÏÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_mini)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_mini, "\nÕÈÓÈ-ÙıÚÚÂÙÛ:");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_mapturret)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_mapturret, "\nÕ· ÙıÚÚÂÙÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_teleporter)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_teleporter, "\n‘ÂÏÂÔÚÙÂÚÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_fieldgen)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_fieldgen, "\n∆ÈÂÏ‰ ÁÂÓÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_camera)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_camera, "\n√·ÌÂÚ·Û:     ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_sensor)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_sensor, "\nÕÔÙÈÔÓ ÛÂÓÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_dispenser)
			{
				st2 = CC_FormatScan(self.ccenter.#e_hack_dispenser, "\nƒÈÛÂÓÛÂÚÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_e_sentry | self.ccenter.#has_e_tesla | self.ccenter.#has_e_mini | self.ccenter.#has_e_mapturret | self.ccenter.#has_e_teleporter | self.ccenter.#has_e_fieldgen | self.ccenter.#has_e_camera | self.ccenter.#has_e_sensor | self.ccenter.#has_e_dispenser)
				st3 = "Enemy hacked  ¡ÚÌ/’‰/…„Â \n";
			else
				st3 = "No machines have been found!";
		}
		else // Friendly hacked
		{				
			if (self.ccenter.has_sentry)
				st = CC_FormatScan(self.ccenter.#f_hack_sentry, "\n”ÂÓÙÚ˘ ÁıÓÛ: ");
			
			if (self.ccenter.has_tesla)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_tesla, "\n‘ÂÛÏ· „ÔÈÏÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_mini)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_mini, "\nÕÈÓÈ-ÙıÚÚÂÙÛ:");
				st = strcat(st, st2);
			}

			if (self.ccenter.#has_mapturret)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_mapturret, "\nÕ· ÙıÚÚÂÙÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_teleporter)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_teleporter, "\n‘ÂÏÂÔÚÙÂÚÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_fieldgen)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_fieldgen, "\n∆ÈÂÏ‰ ÁÂÓÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_camera)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_camera, "\n√·ÌÂÚ·Û:     ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_sensor)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_sensor, "\nÕÔÙÈÔÓ ÛÂÓÛ: ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_dispenser)
			{
				st2 = CC_FormatScan(self.ccenter.#f_hack_dispenser, "\nƒÈÛÂÓÛÂÚÛ:  ");
				st = strcat(st, st2);
			}

			if (self.ccenter.has_sentry | self.ccenter.has_tesla | self.ccenter.has_mini | self.ccenter.#has_mapturret | self.ccenter.has_teleporter | self.ccenter.has_fieldgen | self.ccenter.has_camera | self.ccenter.has_sensor | self.ccenter.has_dispenser)
				st3 = "Friendly hack ¡ÚÌ/’‰/…„Â \n";
			else
				st3 = "No machines have been found!";
		}
	}
	else // Monsters info
	{
		if (self.has_camera & #CCMODE_HOSTILE) // Hostile monsters mode
		{
			if (self.ccenter.#e_monst_army)
				st = CC_FormatScan(self.ccenter.#e_monst_army, "\n¡ÚÌ˘ ÛÔÏ‰ÛÆ: ");
			
			if (self.ccenter.#e_monst_scrag)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_scrag, "\n”„Ú·ÁÛ:      ");
				st = strcat(st, st2);
			}
			
			if (self.ccenter.#e_monst_piranha)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_piranha, "\n–ÈÚ·ÓË·Û:    ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#e_monst_fiend)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_fiend, "\n∆ÈÂÓ‰Û:      ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#e_monst_gremlin)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_gremlin, "\n«ÚÂÌÏÈÓÛ:    ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#e_monst_shambler)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_shambler, "\n”Ë·Ì‚ÏÂÚÛ:   ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#e_monst_dog)
			{
				st2 = CC_FormatScan(self.ccenter.#e_monst_dog, "\n»ÔıÓ‰Û:      ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#e_monst_scrag | self.ccenter.#e_monst_piranha | self.ccenter.#e_monst_fiend | self.ccenter.#e_monst_gremlin | self.ccenter.#e_monst_shambler | self.ccenter.#e_monst_army | self.ccenter.#e_monst_dog)
				st3 = "Monsters scan ŒıÌ/÷ÈÛ/»–% \n";
			else
				st3 = "No monsters have been found!";
		}
		else // Friendly monsters
		{
			if (self.ccenter.#f_monst_army)
				st = CC_FormatScan(self.ccenter.#f_monst_army, "\n¡ÚÌ˘ ÛÔÏ‰ÛÆ: ");
			
			if (self.ccenter.#f_monst_scrag)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_scrag, "\n”„Ú·ÁÛ:      ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#f_monst_piranha)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_piranha, "\n–ÈÚ·ÓË·Û:    ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#f_monst_fiend)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_fiend, "\n∆ÈÂÓ‰Û:      ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#f_monst_gremlin)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_gremlin, "\n«ÚÂÌÏÈÓÛ:    ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#f_monst_shambler)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_shambler, "\n”Ë·Ì‚ÏÂÚÛ:   ");
				st = strcat(st, st2);                               
			}

			if (self.ccenter.#f_monst_dog)
			{
				st2 = CC_FormatScan(self.ccenter.#f_monst_dog, "\n»ÔıÓ‰Û:      ");
				st = strcat(st, st2);
			}

			if (self.ccenter.#f_monst_scrag | self.ccenter.#f_monst_piranha | self.ccenter.#f_monst_fiend | self.ccenter.#f_monst_gremlin | self.ccenter.#f_monst_shambler | self.ccenter.#f_monst_army | self.ccenter.#f_monst_dog)
				st3 = "Monsters scan œ˜Ó/÷ÈÛ/‘Â·Ì\n";
			else
				st3 = "No monsters have been found!";
		}
	}
	
	if (self.has_camera & #CCMODE_DEVSTATUS)
	{
		if (self.#cprint_fx & 1)
			st4 = "ç ñ..êEnumeration of devicesë    \n  ó.. Scan for hacked devices    \n  ò.. Scan for monstersØarmy     \n\n";
		else
			st4 = "ç ñ..ê≈ÓıÌÂÚ·ÙÈÔÓ ÔÊ ‰ÂˆÈ„ÂÛë    \n  ó.. Scan for hacked devices    \n  ò.. Scan for monstersØarmy     \n\n";
	}
	else if (self.has_camera & #CCMODE_DEVHACKED)
	{
		if (self.#cprint_fx & 1)
			st4 = "  ñ.. Enumeration of devices     \nç ó..êScan for hacked devicesë   \n  ò.. Scan for monstersØarmy     \n\n";
		else
			st4 = "  ñ.. Enumeration of devices     \nç ó..ê”„·Ó ÊÔÚ Ë·„ÎÂ‰ ‰ÂˆÈ„ÂÛë   \n  ò.. Scan for monstersØarmy     \n\n";
	}
	else
	{
		if (self.#cprint_fx & 1)
			st4 = "  ñ.. Enumeration of devices     \n  ó.. Scan for hacked devices    \nç ò..êScan for monstersØarmyë    \n\n";
		else
			st4 = "  ñ.. Enumeration of devices     \n  ó.. Scan for hacked devices    \nç ò..ê”„·Ó ÊÔÚ ÌÔÓÛÙÂÚÛ/·ÚÌ˘ë    \n\n";
	}	

	if (self.has_camera & #CCMODE_HOSTILE)
	{
		if (self.#cprint_fx & 1)
			st5 = "  ô.. Friendly   ç ö..€Hostile›  \n\n";
		else
			st5 = "  ô.. Friendly   ç ö..[»ÔÛÙÈÏÂ]  \n\n";
	}
	else
	{
		if (self.#cprint_fx & 1)
			st5 = "ç ô..€Friendly›    ö.. Hostile   \n\n";
		else
			st5 = "ç ô..[∆ÚÈÂÓ‰Ï˘]    ö.. Hostile   \n\n";
	}

	st6 = "\n\nùûûûûü √ÔÌÌ·Ó‰ √ÂÓÙÂÚ ùûûûûü\n\nì.. Fire face recognition    \nî.. Identify damaged devices \nï.. Identify hacked devices  \n\n";

	if (self.ccenter.attack_finished > time)
		st6 = colstr(st6,#COLSTR_RED);

	CenterPrint6(self,st6,st4,st5,st3,st,"\n\nõ.. Toggle scannersØsensors  \n\ní.. Leave „·ÌÂÚ· view°       ");
};

//==========================================================================================
// Function to format strings for the given stuff

string(float tfield, string namestr) CC_FormatScan =
{
	local string st, st2;
	local float f1;

	st = namestr;

	f1 = GetByte3(tfield);
	if (f1 < 10)
		st = strcat(st, "  ");
	else if (f1 < 100)
		st = strcat(st, " ");
	st2 = ftos(f1);
	st = strcat(st, st2);

	f1 = GetByte2(tfield);
	if (f1 < 10)
		st = strcat(st, "Ø  ");
	else if (f1 < 100)
		st = strcat(st, "Ø ");
	else
		st = strcat(st, "Ø");
	st2 = ftos(f1);
	st = strcat(st, st2);

	f1 = GetByte1(tfield);
	if (f1 < 10)
		st = strcat(st, "Ø  ");
	else if (f1 < 100)
		st = strcat(st, "Ø ");
	else
		st = strcat(st, "Ø");
	st2 = ftos(f1);
	st = strcat(st, st2);

	st = colstr(st,#COLSTR_NUMBER);

	return st;
};

//==========================================================================================
// Main think for the CC entity

void() CC_think =
{
	CC_ScanFor(self.#cc_scan);

	self.#cc_scan = self.#cc_scan + 1;

	if (self.#cc_scan >= #CCSCAN_NUM_SCANS + 1)
		self.#cc_scan = 0;
	
	self.nextthink = time + #CCSCAN_RATE_SCAN;
};

//==========================================================================================
// Scans for a specific classname and adds info to the CC entity

void(float typescan) CC_ScanFor =
{
	local string clsname;

	if (typescan == 0)
		return;
	
	if (typescan == #CCSCAN_SENTRIES)
		clsname = "building_sentrygun";
	else if (typescan == #CCSCAN_TESLAS)
		clsname = "building_tesla";
	else if (typescan == #CCSCAN_MINITURRETS)
		clsname = "building_miniturret";
	else if (typescan == #CCSCAN_MAPTURRETS)
		clsname = "monster_turret";
	else if (typescan == #CCSCAN_TELES)
		clsname = "building_teleporter";
	else if (typescan == #CCSCAN_FGENS)
		clsname = "building_fieldgen";
	else if (typescan == #CCSCAN_CAMERAS)
		clsname = "building_camera";
	else if (typescan == #CCSCAN_SENSORS)
		clsname = "building_sensor";
	else if (typescan == #CCSCAN_DISPENSERS)
		clsname = "building_dispenser";
	else if (typescan == #CCSCAN_AI_MONSTERS)
		clsname = #STRFLAG_MONSTER;

	if (typescan == #CCSCAN_AI_MONSTERS)
	{
		self.#e_hp_scrag = 0;
		self.#e_hp_piranha = 0;
		self.#e_hp_fiend = 0;
		self.#e_hp_gremlin = 0;
		self.#e_hp_shambler = 0;
		self.#e_hp_army = 0;
		self.#e_hp_dog = 0; // January 2023

		self.#f_monst_scrag = 0;
		self.#f_monst_piranha = 0;
		self.#f_monst_fiend = 0;
		self.#f_monst_gremlin = 0;
		self.#f_monst_shambler = 0;
		self.#f_monst_army = 0;
		self.#f_monst_dog = 0; // January 2023

		self.#e_monst_scrag = 0;
		self.#e_monst_piranha = 0;
		self.#e_monst_fiend = 0;
		self.#e_monst_gremlin = 0;
		self.#e_monst_shambler = 0;
		self.#e_monst_army = 0;
		self.#e_monst_dog = 0; // January 2023

		self.#has_f_monsters = CC_ScanFieldname(clsname, #monsterflag, #TRUE);
		self.#has_e_monsters = CC_ScanFieldname(clsname, #monsterflag, #FALSE);
	}
	else
	{
		if (typescan == #CCSCAN_SENTRIES)
		{
			PutFriendlyHackFloat(self,#BUILDING_SENTRY,0);
			PutEnemyHackFloat(self,#BUILDING_SENTRY,0);
			self.has_sentry = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_sentry = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_TESLAS)
		{
			PutFriendlyHackFloat(self,#BUILDING_TESLA,0);
			PutEnemyHackFloat(self,#BUILDING_TESLA,0);
			self.has_tesla = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_tesla = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_MINITURRETS)
		{
			PutFriendlyHackFloat(self,#BUILDING_MINI,0);
			PutEnemyHackFloat(self,#BUILDING_MINI,0);
			self.has_mini = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_mini = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_MAPTURRETS)
		{
			PutFriendlyHackFloat(self,#BUILDING_MAPT,0);
			PutEnemyHackFloat(self,#BUILDING_MAPT,0);
			self.#has_mapturret = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_mapturret = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_TELES)
		{
			PutFriendlyHackFloat(self,#BUILDING_TELEPORTER,0);
			PutEnemyHackFloat(self,#BUILDING_TELEPORTER,0);
			self.has_teleporter = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_teleporter = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_FGENS)
		{
			PutFriendlyHackFloat(self,#BUILDING_FIELDGEN,0);
			PutEnemyHackFloat(self,#BUILDING_FIELDGEN,0);
			self.has_fieldgen = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_fieldgen = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_CAMERAS)
		{
			PutFriendlyHackFloat(self,#BUILDING_CAMERA,0);
			PutEnemyHackFloat(self,#BUILDING_CAMERA,0);
			self.has_camera = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_camera = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_SENSORS)
		{
			PutFriendlyHackFloat(self,#BUILDING_SENSOR,0);
			PutEnemyHackFloat(self,#BUILDING_SENSOR,0);
			self.has_sensor = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_sensor = CC_ScanFieldname(clsname, classname, #FALSE);
		}
		else if (typescan == #CCSCAN_DISPENSERS)
		{
			PutFriendlyHackFloat(self,#BUILDING_DISPENSER,0);
			PutEnemyHackFloat(self,#BUILDING_DISPENSER,0);
			self.has_dispenser = CC_ScanFieldname(clsname, classname, #TRUE);
			self.#has_e_dispenser = CC_ScanFieldname(clsname, classname, #FALSE);
		}
	}	
};

//=====================================================================================
// Returns a float with the specified classname scan results

float(string namestr, .string strfield, float teammate) CC_ScanFieldname =
{
	local entity te;
	local float storefield, tf, kbuild, hack, num, percentf;

	local float temp;

	storefield = 0;
	num = 0;
	percentf = 1;

	te = find(world, strfield, namestr);

	while (te)
	{		
		if (Teammate(te, self.real_owner) && teammate)
		{
			if (te.health > 0)
			{				
				temp = GetByte1(storefield);
				storefield = AssignByte1(storefield, temp + 1);

				if (vis2orig(te.origin, self.building.origin) && te != self.building)
				{
					temp = GetByte2(storefield);
					storefield = AssignByte2(storefield, temp + 1);
				}

				if (te.real_owner == self.real_owner)
				{
					temp = GetByte3(storefield);
					storefield = AssignByte3(storefield, temp + 1);
				}

				kbuild = IsBuildingEx(te);

				if (kbuild != #BUILDING_NO) // Buildings
				{
					hack = GetFriendlyHackFloat(self, kbuild);

					// Ice on friendly hack
					temp = GetByte1(hack);
					tf = GetICELevel(te);
					hack = AssignByte1(hack, temp + tf);

					// Upgraded (circuits on sentries, teslas etc..) other in others
					temp = GetByte2(hack);
					tf = IsUpgradedBuilding(te);
					hack = AssignByte2(hack, temp + tf);

					// Enhanced armor hacks
					temp = GetByte3(hack);
					tf = 0;
					if (te.all_active & #IMPROVED_THREE)
						tf = 1;
					hack = AssignByte3(hack, temp + tf);

					PutFriendlyHackFloat(self, kbuild, hack);
				}
				else // friendly Monsters
				{
					if (te.#monster_type == #MONSTER_SCRAG)
						self.#f_monst_scrag = storefield;
					else if (te.#monster_type == #MONSTER_FISH)
						self.#f_monst_piranha = storefield;
					else if (te.#monster_type == #MONSTER_DEMON)
						self.#f_monst_fiend = storefield;
					else if (te.#monster_type == #MONSTER_GREMLIN)
						self.#f_monst_gremlin = storefield;
					else if (te.#monster_type == #MONSTER_SHAMBLER)
						self.#f_monst_shambler = storefield;
					else if (te.#monster_type == #MONSTER_ARMY)
						self.#f_monst_army = storefield;
					else if (te.#monster_type == #MONSTER_DOG) // January 2023
						self.#f_monst_dog = storefield;
				}
			}
		}
		else if (!Teammate(te, self.real_owner) && !teammate)
		{
			if (te.health > 0)
			{
				if (vis2orig(te.origin, self.building.origin))
				{
					temp = GetByte2(storefield);
					storefield = AssignByte2(storefield, temp + 1);
				}
				
				kbuild = IsBuildingEx(te);

				if (kbuild != #BUILDING_NO) // Buildings
				{
					hack = GetEnemyHackFloat(self, kbuild);

					// Ice on enum scan
					temp = GetByte3(hack);
					tf = GetICELevel(te);
					storefield = AssignByte3(storefield, temp + tf);

					// Ice on hack scan
					temp = GetByte1(hack);
					tf = GetICELevel(te);
					hack = AssignByte1(hack, temp + tf);

					// Upgraded (circuits on sentries, teslas etc.. other in others)
					temp = GetByte2(hack);
					tf = IsUpgradedBuilding(te);
					hack = AssignByte2(hack, temp + tf);

					// Percent HP calculation on enemy enum
					num = num + 1;
					percentf = (percentf/num)*(num - 1) + ((te.health/te.max_health)/num);
					storefield = AssignByte1(storefield,percentf*100);

					// Armor hack enemy
					temp = GetByte3(hack);
					tf = 0;
					if (te.all_active & #IMPROVED_THREE)
						tf = 1;
					hack = AssignByte3(hack, temp + tf);
					
					PutEnemyHackFloat(self, kbuild, hack);
				}
				else // enemy Monsters
				{
					hack = GetEnemyMonsterFloat(self, te.#monster_type);

					percentf = GetEnemyMonsterHPFloat(self, te.#monster_type);

					// Percent HP calculation on enemy monsters
					num = GetByte3(hack);
					num = num + 1;
					percentf = (percentf/num)*(num - 1) + ((te.health/te.max_health)/num);
					storefield = AssignByte1(storefield,percentf*100);

					// Num of enemy monsters
					num = GetByte3(hack);
					num = num + 1;
					storefield = AssignByte3(storefield, num);

					PutEnemyMonsterHPFloat(self, te.#monster_type, percentf);

					PutEnemyMonsterFloat(self, te.#monster_type, storefield);
				}
			}
		}
		
		te = find(te, strfield, namestr);
	}

	return storefield;
};

//============================================================================================
// Returns TRUE if determined that the building is "Upgraded"

float(entity tbuild) IsUpgradedBuilding = 
{
	if (tbuild.classname == "building_dispenser")
		return (tbuild.all_active & #IMPROVED_ONE) == #IMPROVED_ONE;
	if (tbuild.classname == "building_sensor")
		return (tbuild.all_active & #IMPROVED_ONE) == #IMPROVED_ONE;
	if (tbuild.classname == "building_camera")
		return (tbuild.all_active & #IMPROVED_ONE) == #IMPROVED_ONE;
	if (tbuild.classname == "building_fieldgen")
		return (tbuild.all_active & #IMPROVED_ONE) == #IMPROVED_ONE;
	if (tbuild.classname == "building_dispenser")
		return (tbuild.all_active & #IMPROVED_ONE) == #IMPROVED_ONE;
	// should be a sentry, tesla, mini or map turret then
	return (tbuild.all_active & #IMPROVED_FOUR) == #IMPROVED_FOUR;
};

//===============================================================================================
// The following functions are for comodity and convenience

float(entity cc, float kbuild) GetFriendlyHackFloat =
{
	if (kbuild == #BUILDING_SENTRY)
		return cc.#f_hack_sentry;
	if (kbuild == #BUILDING_TESLA)
		return cc.#f_hack_tesla;
	if (kbuild == #BUILDING_MINI)
		return cc.#f_hack_mini;
	if (kbuild == #BUILDING_MAPT)
		return cc.#f_hack_mapturret;
	if (kbuild == #BUILDING_TELEPORTER)
		return cc.#f_hack_teleporter;
	if (kbuild == #BUILDING_SENSOR)
		return cc.#f_hack_sensor;
	if (kbuild == #BUILDING_CAMERA)
		return cc.#f_hack_camera;
	if (kbuild == #BUILDING_DISPENSER)
		return cc.#f_hack_dispenser;
	if (kbuild == #BUILDING_FIELDGEN)
		return cc.#f_hack_fieldgen;

	return 0;
};

void(entity cc, float kbuild, float newval) PutFriendlyHackFloat =
{
	if (kbuild == #BUILDING_SENTRY)
		cc.#f_hack_sentry = newval;
	else if (kbuild == #BUILDING_TESLA)
		cc.#f_hack_tesla = newval;
	else if (kbuild == #BUILDING_MINI)
		cc.#f_hack_mini = newval;
	else if (kbuild == #BUILDING_MAPT)
		cc.#f_hack_mapturret = newval;
	else if (kbuild == #BUILDING_TELEPORTER)
		cc.#f_hack_teleporter = newval;
	else if (kbuild == #BUILDING_SENSOR)
		cc.#f_hack_sensor = newval;
	else if (kbuild == #BUILDING_CAMERA)
		cc.#f_hack_camera = newval;
	else if (kbuild == #BUILDING_DISPENSER)
		cc.#f_hack_dispenser = newval;
	else if (kbuild == #BUILDING_FIELDGEN)
		cc.#f_hack_fieldgen = newval;
};

float(entity cc, float kbuild) GetEnemyHackFloat =
{
	if (kbuild == #BUILDING_SENTRY)
		return cc.#e_hack_sentry;
	if (kbuild == #BUILDING_TESLA)
		return cc.#e_hack_tesla;
	if (kbuild == #BUILDING_MINI)
		return cc.#e_hack_mini;
	if (kbuild == #BUILDING_MAPT)
		return cc.#e_hack_mapturret;
	if (kbuild == #BUILDING_TELEPORTER)
		return cc.#e_hack_teleporter;
	if (kbuild == #BUILDING_SENSOR)
		return cc.#e_hack_sensor;
	if (kbuild == #BUILDING_CAMERA)
		return cc.#e_hack_camera;
	if (kbuild == #BUILDING_DISPENSER)
		return cc.#e_hack_dispenser;
	if (kbuild == #BUILDING_FIELDGEN)
		return cc.#e_hack_fieldgen;

	return 0;
};

void(entity cc, float kbuild, float newval) PutEnemyHackFloat =
{
	if (kbuild == #BUILDING_SENTRY)
		cc.#e_hack_sentry = newval;
	else if (kbuild == #BUILDING_TESLA)
		cc.#e_hack_tesla = newval;
	else if (kbuild == #BUILDING_MINI)
		cc.#e_hack_mini = newval;
	else if (kbuild == #BUILDING_MAPT)
		cc.#e_hack_mapturret = newval;
	else if (kbuild == #BUILDING_TELEPORTER)
		cc.#e_hack_teleporter = newval;
	else if (kbuild == #BUILDING_SENSOR)
		cc.#e_hack_sensor = newval;
	else if (kbuild == #BUILDING_CAMERA)
		cc.#e_hack_camera = newval;
	else if (kbuild == #BUILDING_DISPENSER)
		cc.#e_hack_dispenser = newval;
	else if (kbuild == #BUILDING_FIELDGEN)
		cc.#e_hack_fieldgen = newval;
};

float(entity cc, float kmonst) GetEnemyMonsterFloat =
{
	if (kmonst == #MONSTER_SCRAG)
		return cc.#e_monst_scrag;
	if (kmonst == #MONSTER_FISH)
		return cc.#e_monst_piranha;
	if (kmonst == #MONSTER_DEMON)
		return cc.#e_monst_fiend;
	if (kmonst == #MONSTER_GREMLIN)
		return cc.#e_monst_gremlin;
	if (kmonst == #MONSTER_SHAMBLER)
		return cc.#e_monst_shambler;
	if (kmonst == #MONSTER_ARMY)
		return cc.#e_monst_army;
	if (kmonst == #MONSTER_DOG) // January 2023
		return cc.#e_monst_dog;

	return 0;
};

void(entity cc, float kmonst, float newval) PutEnemyMonsterFloat =
{
	if (kmonst == #MONSTER_SCRAG)
		cc.#e_monst_scrag = newval;
	else if (kmonst == #MONSTER_FISH)
		cc.#e_monst_piranha = newval;
	else if (kmonst == #MONSTER_DEMON)
		cc.#e_monst_fiend = newval;
	else if (kmonst == #MONSTER_GREMLIN)
		cc.#e_monst_gremlin = newval;
	else if (kmonst == #MONSTER_SHAMBLER)
		cc.#e_monst_shambler = newval;
	else if (kmonst == #MONSTER_ARMY)
		cc.#e_monst_army = newval;
	else if (kmonst == #MONSTER_DOG) // January 2023
		cc.#e_monst_dog = newval;
};

float(entity cc, float kmonst) GetEnemyMonsterHPFloat =
{
	if (kmonst == #MONSTER_SCRAG)
		return cc.#e_hp_scrag;
	if (kmonst == #MONSTER_FISH)
		return cc.#e_hp_piranha;
	if (kmonst == #MONSTER_DEMON)
		return cc.#e_hp_fiend;
	if (kmonst == #MONSTER_GREMLIN)
		return cc.#e_hp_gremlin;
	if (kmonst == #MONSTER_SHAMBLER)
		return cc.#e_hp_shambler;
	if (kmonst == #MONSTER_ARMY)
		return cc.#e_hp_army;
	if (kmonst == #MONSTER_DOG) // January 2023
		return cc.#e_hp_dog;

	return 0;
};

void(entity cc, float kmonst, float newval) PutEnemyMonsterHPFloat =
{
	if (kmonst == #MONSTER_SCRAG)
		cc.#e_hp_scrag = newval;
	else if (kmonst == #MONSTER_FISH)
		cc.#e_hp_piranha = newval;
	else if (kmonst == #MONSTER_DEMON)
		cc.#e_hp_fiend = newval;
	else if (kmonst == #MONSTER_GREMLIN)
		cc.#e_hp_gremlin = newval;
	else if (kmonst == #MONSTER_SHAMBLER)
		cc.#e_hp_shambler = newval;
	else if (kmonst == #MONSTER_ARMY)
		cc.#e_hp_army = newval;
	else if (kmonst == #MONSTER_DOG) // January 2023
		cc.#e_hp_dog = newval;
};

//===================================================================================
// This function scans for enemy spies (face recognition!) ^_^

void() CC_FireFaceRecognition =
{
	local entity te;
	local float soundplayed, spiesdetected;
	local string st;

	soundplayed = #FALSE;
	spiesdetected = 0;

	te = find(world, classname, "player");

	while (te)
	{
		if (!(te.done_custom & #CUSTOM_BUILDING))
		if (!Teammate(te, self))
		if (te.cutf_items & #CUTF_SPY_KIT)
		if (visible(te))
		{
			if (!soundplayed)
				BroadcastSoundTeam("misc/enemy.wav", 1, self.team_no, #FALSE);

			soundplayed = #TRUE;

			spiesdetected = spiesdetected + 1;

			ClientEntLightning(self, self.origin, te.origin, 1);
		}

		te = find(te, classname, "player");
	}

	if (spiesdetected)
	{
		teamprefixsprint(self.team_no, self);
		teamsprint6(self, self.netname,"'s Command Center reports enemy spy presence!\n","","","","");

		if (spiesdetected == 1)
			sprint(self, #PRINT_HIGH, "The security camera can discern a spy!\n");
		else
		{
			st = ftos(spiesdetected);
			sprint(self,#PRINT_HIGH, "The security camera reports ", st, " enemy spies!\n");
		}
	}
	else
		sprint(self, #PRINT_HIGH, "There are no enemy spies in the sights.\n");
};

//=========================================================================================
// Reports friendly damaged buildings (excluding map turrets)

void() CC_IdentifyDamaged =
{
	local entity te, mostdamaged;
	local float something_damaged, critical, medium, slight;
	local float damagefrac, leasthealth;
	local string st, st2;

	something_damaged = #FALSE;

	leasthealth = 1; // means full 100% HP

	critical = medium = slight = 0;

	te = find(world, #machineflag, #STRFLAG_MACHINE);

	while (te)
	{
		if (Teammate(te, self))
		if (te.health < te.max_health)
		if (te.classname != "monster_turret") // don't report map turrets
		if (visible(te))
		{
			something_damaged = #TRUE;

			damagefrac = 1 - (te.max_health - te.health)/te.max_health;

			if (damagefrac < 0.25)
				critical = critical + 1;
			else if (damagefrac < 0.5)
				medium = medium + 1;
			else
				slight = slight + 1;
			
			if (damagefrac < leasthealth)
			{
				mostdamaged = te;
				leasthealth = damagefrac;
			}
		}

		te = find(te, #machineflag, #STRFLAG_MACHINE);
	}

	if (!something_damaged)
		sprint(self, #PRINT_HIGH, "There are no damaged friendly machines in sight.\n");
	else
	{
		st = GetBuildingName(mostdamaged);
		if (mostdamaged.real_owner == self)
		{
			st2 = "Your ";
			st2 = strcat(st2, st);
		}
		else
		{
			st2 = mostdamaged.real_owner.netname;
			st2 = strcat(st2, "'s ");
			st2 = strcat(st2, st);
		}

		if (critical + medium + slight == 1)
		{
			if (critical)
				sprint(self, #PRINT_HIGH, st2, " is in critical state!\n");
			else if (medium)
				sprint(self, #PRINT_HIGH, st2, " holds considerable damage\n");
			else
				sprint(self, #PRINT_HIGH, st2, " needs repairs\n");
		}
		else
		{
			st = ftos(critical + medium + slight);
			sprint(self, #PRINT_HIGH, "There are ", st, " machines here that require repairs!\n");
			sprint(self, #PRINT_HIGH, st2, " being the most critical.\n");
		}

		ClientEntLightning(self, self.origin, mostdamaged.origin, 2);
	}
};

//=========================================================================================
// Scans the visible area for any possible enemy hacks

void() CC_IdentifyHacked =
{
	local entity te, last;
	local float numhacked;
	local string st;

	numhacked = 0;

	te = find(world, #machineflag, #STRFLAG_MACHINE);

	while (te)
	{
		if (Teammate(te, self))
		if (te.is_malfunctioning)
		if (visible(te))
		{
			numhacked = numhacked + 1;
			ClientEntLightning(self, self.origin, te.origin, 2);
			last = te;
		}

		te = find(te, #machineflag, #STRFLAG_MACHINE);
	}

	if (!numhacked)
		sprint(self, #PRINT_HIGH, "There are no visible enemy hacks.\n");
	else
	{
		if (numhacked == 1)
		{
			st = GetBuildingName(last);
			if (last.real_owner == self)
				sprint(self, #PRINT_HIGH, "Your ", st, " has been hacked by the enemy!\n");
			else if (last.real_owner == last) // MegaTF Map turrets, have real_owner set to themselves
				sprint(self, #PRINT_HIGH, "There is a base turret hacked by the enemy!\n");
			else
				sprint(self, #PRINT_HIGH, last.real_owner, "'s ", st, " was hacked by enemies!\n");
		}
		else
		{
			st = ftos(numhacked);
			sprint(self, #PRINT_HIGH, "There are ", st, " devices visibly hacked by the enemy!\n");
		}
	}
};

//==========================================================================================
//==========================================================================================
//==========================================================================================

#else // else - ifdef COMMAND_CENTER (following code if not defined)

void(entity cam) CC_Init = {};
void() CC_Quit = {};

#endif // COMMAND_CENTER (not defined stubs above)