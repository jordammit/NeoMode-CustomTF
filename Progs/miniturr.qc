/*=======================================================//
// miniturr.QC - CustomTF 3.2.OfN         - 17/04/2021 - //
// by Sergio FumaÒa Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains the megatf-style mini-turret code
---------------------------------------------------------//
 I've tried to mimetize how the mini-turret works in 
 mega-tf, if there are differences it's either that I 
 prefer it this way or simply wrong imitation.
=========================================================*/

// STAL: ported from modern Prozac 2026-12-11 - changes marked STAL backport

//#define BUILD_COST_MINITURRET          80   DEFINED in DEFS.QC
#define BUILD_TIME_MINITURRET           5
#define MINITURRET_LOCKTIME             1
#define MINITURRET_LOCKTIME_CIRCUITS  0.6
#define MINITURRET_UNLOCK_TIME        1.5
#define MINITURRET_MAXRANGE           768
#define MINITURRET_MAXRANGE_CIRCUITS  768+512
#define MINITURRET_MAX_HP             120
#define MINITURRET_MAX_SHELLS         240
#define MINITURRET_WARN_THRESHOLD      60
#define MINITURRET_MAX_DMG             16
#define MINITURRET_MIN_DMG              8
#define MINITURRET_DMGFACTOR_CIRCUITS   2
#define MINITURRET_MINDIST            128
#define MINITURRET_INFRONT            0.4 // Higher means harder to be considered "in front", standard AI value is 0.3
#define METALCOST_MTURRET             50//Cost for the turret'izing (metal/cells)
#define MINITURRET_LAUNCHSPEED        100//Speed to go up to the ceiling when launched

// New coloured models, thanks Abe for your help, this wouldn't have been possible without your copy of Paint Shop Pro
#define MINITURRET_BASE_MDL "progs/cutfmtbs.mdl"
#define MINITURRET_TURR_MDL "progs/cutfmttr.mdl"

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For the mini-turret entity:
---------------------------

.demon_one     - Points to the corresponding mini-turret base entity for this
.has_sentry    - Bit flag for this mini-turret to apply into the .has_mini 
.has_holo      - If TRUE, the miniturret has just unlocked a valid target
.job           - Set to TRUE during process of launch/turretize to the ceiling
.has_tesla     - TRUE for flipped upside down mini's
.pausetime     - Time at which the turret will get locked after spotting target

================================================================================================*/

$cd /quake/fortress/progs/miniturr
$origin 0 0 23
$base base		
$skin skin0
$skin skin1
$skin skin2
$skin skin3

$frame mini1 mini2 mini3

// Function declarations
float(entity player) GetPlayerNoMiniTurrets;
void() MiniTurretRotate;
float() MiniTurretLookAround;
void() MiniTurretFire;
void() MiniTurret_giveglow;
void() MiniTurret_loseglow;
void() ai_faceX_minit;
void() MiniTurretSetAngles;
void() MiniTurretGoIdle;
float(entity targ) MiniTurret_infront;
float() GetMiniTurretDamageForDistance;
float(entity targ) MiniTurretEnemyInRange;
void(entity targ) MiniTurretEngageEnemy;

//=========================================================================================
// Precaches related to the mini-turrets

void() PrecacheMiniTurret =
{
	// Original MegaTF models
	//precache_model("progs/miniturr.mdl");
	//precache_model("progs/minibase.mdl");

	// Team-coloured models
	precache_model(#MINITURRET_BASE_MDL);
	precache_model(#MINITURRET_TURR_MDL);

// UNUSED
//    precache_sound("weapons/minifire.wav");
//    precache_sound("weapons/mini_set.wav");
//    precache_sound("weapons/minitrak.wav");
};

//==========================================================================================
// Player has used the build miniturret ("buildmini") impulse or the cmd command

void() BuildMiniImpulse =
{
	//if (!(self.cutf_items & #CUTF_SENTRYGUN))
	if (!(self.cutf2_items & #CUTF2_MINI_SENTRY)) // STAL backport: Mini Sentry is its own item now
	{	
		sprint(self, #PRINT_HIGH,"You can't build any mini-turret!\n");
		return;
	}

	if ((self.has_mini & 3) == 3) // Both mini turrets up
	{
		sprint(self,#PRINT_HIGH,"You can't build more mini-turrets!\n");
		return;
	}

	if (GetPlayerNoMiniTurrets(self) > 0 && !(self.cutf_items & #CUTF_DOUBLESENTRY)) // one or more turrets up and not having double sentry item
	{
		sprint(self,#PRINT_HIGH,"You can't build more mini-turrets!\n");
		return;
	}

	if (!ceasefire && !intermission_running) // not allowed during ceasefire or intermission
    if (prematch < time) // Only if not in prematch
    if (self.classname == "player")
    if (self.is_connected)
    if (self.health > 0) // alive?
    if (!(self.done_custom & #CUSTOM_BUILDING)) // skip ppl customizing
    if (self.playerclass != #PC_UNDEFINED) // skip observers
    if (self.penance_time < time) // Don't let lame teamkillers build
	{
		if (self.tfstate & #TFSTATE_PSIONIZED)
		{
			sprint(self,#PRINT_HIGH,"You can't build while psionized!\n");
			return;
		}

		if (self.is_building)
		{
			sprint(self,#PRINT_HIGH,"One thing at a time!\n");
			return;
		}
		
		if (self.tfstate & #TFSTATE_CANT_MOVE || self.is_feigning || self.is_haxxxoring || self.is_detpacking || self.is_toffingadet)
		{
			sprint(self,#PRINT_HIGH,"You can't build a mini-turret right now!\n");
			return;
		}		

		if (self.ammo_cells < #BUILD_COST_MINITURRET)
		{
			sprint(self,#PRINT_HIGH,"Not enough metal to build a mini-turret!\n");
			return;
		}

		newmis = spawn();

		newmis.has_sentry = GetFreeMiniTurretField(self);

		makevectors(self.v_angle);
		v_forward_z = 0;
		v_forward = normalize(v_forward) * 64;

		newmis.origin = self.origin + v_forward;

		newmis.mdl = #MINITURRET_BASE_MDL; //"progs/minibase.mdl";
		
		// before we start building it, check it out
    // check for validity of point
		if (CheckArea(newmis, self) == #FALSE)
		{
			sprint(self, #PRINT_HIGH, "Not enough room to build here\n");
			dremove(newmis);
			return;
		}

		self.is_building = 1;
		makeImmune(self,time + 2);
		//self.immune_to_check = time + 2;
		self.tfstate = self.tfstate | #TFSTATE_CANT_MOVE;

		// Save the current weapon and remove it
		self.weapon = self.current_weapon;
		self.current_weapon = 0;
		self.weaponmodel = "";
		self.weaponframe = 0;
		TeamFortress_SetSpeed(self);

		newmis.owner = self;
		newmis.classname = "timer";
		newmis.netname = "build_timer";
		newmis.ltime = time + #BUILD_TIME_MINITURRET;//btime; // April 2021
		if (skillset_neo) newmis.ltime = time + #BUILD_TIME_MINITURRET * 0.5; // STAL: neo mode quickbuild
		newmis.nextthink = time + 0.1; // April 2021
		//newmis.nextthink = btime; // Commented out in April 2021
		//newmis.think = TeamFortress_FinishedBuilding; // Commented out in April 2021
		newmis.think = BuildingMeanwhile; // April 2021
		//newmis.colormap = self.colormap;
		newmis.weapon = #BUILD_MINITURRET;
		newmis.angles_y = anglemod(self.angles_y);

		newmis.velocity = '0 0 8';
		newmis.movetype = #MOVETYPE_TOSS;    

		newmis.solid = #SOLID_BBOX;
		setmodel (newmis, newmis.mdl);
		setsize (newmis, '-16 -16 0', '16 16 4');
		setorigin (newmis, newmis.origin);

		newmis.flags = newmis.flags - (newmis.flags & #FL_ONGROUND);

		newmis.flags = newmis.flags | #FL_MACHINE;
		newmis.team_no = self.team_no;
		newmis.real_owner = self;

		//newmis.colormap = self.colormap;
		//newmis.skin = self.skin;
		newmis.skin = self.team_no - 1;
	}
};

//==================================================================================================================
// Called on engineer.qc when miniturret has finished building, oldself is the turret base model/ent

void(entity player, entity oldself) MiniTurretFinishedBuild =
{
	player.has_mini = player.has_mini | oldself.has_sentry;

	sprint(player, #PRINT_HIGH, "You finish building the mini-turret.\n");

	teamprefixsprint(player.team_no,player); //- OfN

	teamsprint(player.team_no, player, player.netname);
	teamsprint(player.team_no, player, " has built a mini-turret.\n");
		
	oldself.classname = "miniturret_base";
	oldself.netname = "mini-turret base";
	oldself.takedamage = 0;

	player.ammo_cells = player.ammo_cells - #BUILD_COST_MINITURRET;

	setsize(oldself, '-16 -16 0', '16 16 4'); // '-16 -16 0' '16 16 4'
	newmis = spawn();

	newmis.has_sentry = oldself.has_sentry;

	newmis.classname = "building_miniturret";
	newmis.netname = "mini-turret";

	oldself.oldenemy = newmis; // Pointer to turret, from base
	
	newmis.demon_one = oldself; // Base model entity pointer

	newmis.health = #MINITURRET_MAX_HP;
	newmis.max_health = newmis.health;

	newmis.tf_items = #NIT_KEVLAR; //Start with kevlar armor
	newmis.armorclass = #AT_SAVESHOT; //kevlar armor
	//newmis.weapon = 1;					// Level 1 Turret
	newmis.th_die = MiniTurret_die;			// Death function
	newmis.th_pain = MiniTurret_pain;
	newmis.mdl = #MINITURRET_TURR_MDL;//"progs/miniturr.mdl";
	newmis.skin = player.team_no - 1;
	sound(oldself, #CHAN_ITEM, "weapons/turrset.wav", 1, #ATTN_NORM);
	newmis.solid = #SOLID_BBOX;
	setmodel(newmis, newmis.mdl);
	setsize(newmis, '-16 -16 0', '16 16 16');//setsize (newmis, '-16 -16 0', '16 16 48'); 
	setorigin(newmis, oldself.origin);//setorigin(newmis, oldself.origin + '0 0 8'); 
	newmis.real_owner = oldself.real_owner;	// The Engineer owns this item
	newmis.trigger_field = oldself;
	//oldself.oldenemy = newmis;
	newmis.movetype = #MOVETYPE_STEP;
	
	newmis.takedamage = #DAMAGE_AIM;
	newmis.velocity = '0 0 -8';
	newmis.flags = newmis.flags - (newmis.flags & #FL_ONGROUND);
	oldself.flags = oldself.flags - (oldself.flags & #FL_ONGROUND);

	newmis.frags = 0; //CH how many people has your sent killed?

	newmis.team_no = player.team_no;
	newmis.think = MiniTurret_idle;////lvl1_sentry_stand;
	newmis.nextthink = time + 2;//0.5;
	newmis.touch = MiniTurret_touch;//Sentry_Touch;
	// Rotate Details
	//newmis.yaw_speed = 10;  //Turn rate
	newmis.heat = 0;	// Turn Right
	newmis.angles_x = 0;
	newmis.angles_y = ceil(oldself.angles_y); //CH remove decimal
	newmis.angles_z = 0;

	newmis.has_tesla = #FALSE;

	newmis.waitmin = newmis.angles_y - #SENTRY_ROTATIONWIDTH; // removed anglemod
	newmis.waitmax = newmis.angles_y + #SENTRY_ROTATIONWIDTH;

	// Give the Gun some ammo
	newmis.maxammo_shells = #MINITURRET_MAX_SHELLS;
	newmis.ammo_shells = newmis.maxammo_shells / 2; //WK
	
	newmis.all_active = 0; // OfN - reset HACKER improvements
	newmis.is_malfunctioning = 0;
	
	newmis.material = 0; // September 2020

	newmis.enemy = world;

	newmis.flags = newmis.flags | #FL_MACHINE; // TOCHECK:
};

//====================================================================================
// Gets the number of miniturrets this player currently has

float(entity player) GetPlayerNoMiniTurrets =
{
	local float noturrets;
	noturrets = 0;

	if (player.has_mini & 1)
		noturrets = 1;
	
	if (player.has_mini & 2)
		noturrets = noturrets +1;

	return noturrets;
};

//====================================================================================
// Used to simplify, gets the first mini-turret flag available on the player

float(entity player) GetFreeMiniTurretField =
{
	if (player.has_mini == 0 || player.has_mini == 2) // No mini's or second one up
		return 1;

	if (player.has_mini == 1) // First one up
		return 2;

	return 0; // Both used/up
};

//==========================================================================================================================================================
// Touch function, basically zapping everyone non-teammate getting on it (December 2024 - check if the thing flying touched BSP, and flag it if so...)

void() MiniTurret_touch =
{	
	if (self.job && other == world)
	{
		if (pointcontents(self.origin + '0 0 32') == #CONTENT_SKY)
		{
			sprint(self.real_owner,#PRINT_HIGH,"Your mini-turret fleed away!\n");
			self.real_owner.has_mini = self.real_owner.has_mini - (self.real_owner.has_mini & self.has_sentry);
			self.health = 0; // Abort hacks
			RemoveMyTimers(self); // EMP timer clean-up
			dremove(self);
			return;
		}

		sprint(self.real_owner, #PRINT_HIGH, "You successfully launch your mini-turret...\n");
		setorigin(self, self.origin + '0 0 32');
		self.job = #FALSE;
		return;
	}
	
	if (other.takedamage)
	{
		if (IsMonster(other))
		{
			if (!Teammate(self.real_owner,other.real_owner)) // Teammate takes entities
			{
				deathmsg = #DMSG_BUG_ZAPPER;
				TF_T_Damage (other, self, self, 400, #TF_TD_DIRECT, #TF_TD_ELECTRICITY);
			}
		}
		else if (other.classname == "player")
		{
			if (!ceasefire && !intermission_running) // not allowed during ceasefire or intermission
			if (prematch < time) // Only if not in prematch
			if (other.is_connected)
			if (other.health > 0) // alive?
			if (!(other.done_custom & #CUSTOM_BUILDING)) // skip ppl customizing
			if (other.playerclass != #PC_UNDEFINED) // skip observers
			if (other.penance_time < time) // Don't let lame teamkillers
			if (!Teammate(self.real_owner,other)) // Teammate takes entities
			{
				deathmsg = #DMSG_BUG_ZAPPER;
				TF_T_Damage (other, self, self, 400, #TF_TD_DIRECT, #TF_TD_ELECTRICITY);
			}
		}
	}
};

//==========================================================================================================
// Restores speed for launch to the ceiling, must be called on every think

void() MiniTurret_FlyCheck =
{
	if (self.job)
		self.velocity_z = #MINITURRET_LAUNCHSPEED;
};

//=======================================================================================================
// Main idle mini-turret loop subroutine

void() MiniTurret_idle =
{	
	// December 2024 Continue flying after starting launch
	MiniTurret_FlyCheck();
	
	if (MiniTurretLookAround()) // Enemy in reach?
	{
		MiniTurretEngageEnemy(self.enemy); // ENGAGE!
	}
	else // No reachable enemy...
	{
		if (self.attack_finished < time) // Already unlocked?
		{
			if (self.has_holo) // Should we reset and play unlock sound?
			{
				sound(self, #CHAN_ITEM, "weapons/trr2lost.wav", 0.25, #ATTN_NORM);    
				self.has_holo = #FALSE;
				ResetX(); // Reset pitch angle too
			}

			MiniTurretRotate(); // Perform normal rotation of the mini-turret model entity
		}

		self.nextthink = time + 0.1; // Always set nextthink if not engaging anything
	}
};

//========================================================================================================
// Checks for enemies in range

float() MiniTurretLookAround =
{
	if (ceasefire)
		return #FALSE;
	
	#ifdef MAD_MINITURRET
	if (visible4(self.real_owner,self) && self.real_owner.health > 0 && MiniTurret_infront(self.real_owner))
	{
		self.enemy = self.real_owner;
		return #TRUE;
	}
	else
		return #FALSE;

	#else // Normal code follows

	local entity te;
	local float maxrange;

	maxrange = #MINITURRET_MAXRANGE;

	if (self.all_active & #IMPROVED_FOUR)
		maxrange = #MINITURRET_MAXRANGE_CIRCUITS;

	te = findradius(self.origin, maxrange);

	while (te)
	{
		if (te != self)
		if (MiniTurret_infront(te))
		if (te.flags & #FL_CLIENT)
		{
			if (visible4(te,self))
			if (Pharse_Client(te, self, 0, 0, 0, 0))
			{
				self.enemy = te;
				return #TRUE;
			}
		}
		
		// Hacked with improved circuits targets monsters
		if (self.all_active & #IMPROVED_FOUR)
		if (te.#monsterflag == #STRFLAG_MONSTER)
		{
			if (te.health > 0)
			if (visible4(te,self))
			if (MiniTurret_infront(te))
			if (!Teammate(te.real_owner,self.real_owner)) // Teammate takes entities
			{
				self.enemy = te;
				return #TRUE;
			}
		}

		// Added cam-dummies
		#ifndef CAMLOOK_DISABLED
		if (IsEnemyDummie(te,self))
		if (MiniTurret_infront(te))
		if (visible4(te,self))
		{
			self.enemy = te;
			return #TRUE;
		}
		#endif

		te = te.chain;
	}

	return #FALSE;
	#endif
};

//===========================================================================================
// Fires the miniturret to its enemy

void() MiniTurretFire =
{
	// December 2024 - Resume flying if needed
	MiniTurret_FlyCheck();
	
	if (!StillValidEnemy(self.enemy) || !visible4(self.enemy,self) || self.is_malfunctioning & #SCREWUP_ONE || ceasefire)
	{
		MiniTurretGoIdle();
	}
	else if (self.ammo_shells <= 0 || self.tfstate & #TFSTATE_PSIONIZED) // PSIONIZED state = affected by an EMP gren/mine
	{		
		MiniTurretSetAngles();
		MiniTurretGoIdle();
	}
	else
	{
		self.ammo_shells = self.ammo_shells - 1;

		if (floor(self.ammo_shells) == #MINITURRET_WARN_THRESHOLD)
			sprint(self.real_owner,#PRINT_HIGH,"Your mini-turret is low on shells!\n");
		else if (self.ammo_shells <= 0)
			sprint(self.real_owner,#PRINT_HIGH,"Your mini-turret has run out of shells!\n");
		
		MiniTurret_giveglow();
		
		MiniTurretSetAngles();

		if (self.frame == 2)
			self.frame = $mini2;
		else
			self.frame = $mini3;

		sound(self, #CHAN_WEAPON, "weapons/sntr666.wav", 1, #ATTN_NORM);

		PopShell(self, #SHELLKIND_MINITURRET);

		if (self.is_malfunctioning & #SCREWUP_THREE)
		{
			self.nextthink = time + 0.1;
			TF_T_Damage(self, self, self, 80, #TF_TD_DIRECT, #TF_TD_SHOT);
			return;
		}

		local vector enemyorg;
		enemyorg = self.enemy.origin + self.enemy.view_ofs;
		
		if (self.is_malfunctioning & #SCREWUP_TWO)
		{
			enemyorg_x = enemyorg_x + crandom()*80;
			enemyorg_y = enemyorg_y + crandom()*80;
			enemyorg_z = enemyorg_z + crandom()*80;
		}

		traceline (self.origin + '0 0 10', enemyorg, #TL_ANY_SOLID, self);

		if (trace_ent == self.demon_one && !self.has_tesla) // If hit base model then do a trace more forward
		{
			makevectors(self.angles);
			traceline (self.origin + '0 0 10' - v_forward * 24, enemyorg, #TL_ANY_SOLID, self);
		}
		
		if (trace_fraction != 1.0 && trace_ent.takedamage)
		{
			//SpawnBlood (trace_endpos, 50);

			local float bloodam;
			bloodam = RandomRange(1, 11);
			SpawnBloodEx(trace_endpos, 0.5, bloodam);

			#ifndef MINITURRET_NO_DMG
			local float dmgtodo;
			dmgtodo = GetMiniTurretDamageForDistance();
			
			if (self.all_active & #IMPROVED_FOUR)
				dmgtodo = dmgtodo * #MINITURRET_DMGFACTOR_CIRCUITS;

			if (self.is_malfunctioning & #SCREWUP_TWO)
				dmgtodo = 1;

			deathmsg = #DMSG_MINITURRET_SHELL;
			TF_T_Damage (trace_ent, self, self, dmgtodo, #TF_TD_DIRECT, #TF_TD_SHOT);
			#endif				
		}
		else if (trace_ent.classname == "force_field")
		{
			FieldEvent(trace_ent,trace_endpos,trace_ent);
		}
	}

	self.nextthink = time + 0.1;
};

//========================================================================================
// Returns the appropriate damage based on enemy distance from mini-turret

float() GetMiniTurretDamageForDistance =
{
	local float result, distenemy, distmax;

	distenemy = vlen(self.enemy.origin - self.origin);

	distmax = #MINITURRET_MAXRANGE;
	
	if (self.all_active & #IMPROVED_FOUR)
		distmax = #MINITURRET_MAXRANGE_CIRCUITS;

	result = TranslateRange(#MINITURRET_MIN_DMG,#MINITURRET_MAX_DMG,#MINITURRET_MINDIST,distmax,distenemy,#TR_MODE_BOUNDVAL|#TR_MODE_REVERSED);

	return result;
};

//==========================================================================================
// Sets yaw and pitch towards the enemy

void() MiniTurretSetAngles =
{
	if (!self.enemy) return;
	
	self.ideal_yaw = vectoyaw(self.origin - self.enemy.origin);
	self.ideal_yaw = anglemod(self.ideal_yaw);

    self.angles_y = self.ideal_yaw;

	ai_faceX_minit();
};

//====================================================================================
// Goes from firing state to idle

void() MiniTurretGoIdle =
{
	self.think = MiniTurret_idle;
	self.enemy = world;
	MiniTurret_loseglow();
	self.attack_finished = time + #MINITURRET_UNLOCK_TIME;
	self.has_holo = #TRUE; // For returning to idle sound...
	self.frame = $mini1;
};

//=========================================================================================
// Add glowing effect when the mini-turret is firing

void() MiniTurret_giveglow =
{
	#ifdef COLOURED_SENTRYFIRE
	if (self.real_owner.team_no == 1)
		self.effects = self.effects | #EF_DIMLIGHT | #EF_BLUE;
	else if (self.real_owner.team_no == 2)
		self.effects = self.effects | #EF_DIMLIGHT | #EF_RED;
	else if (self.real_owner.team_no == 3)
		self.effects = self.effects | #EF_DIMLIGHT | #EF_YELLOW;
	else if (self.real_owner.team_no == 4)
		self.effects = self.effects | #EF_DIMLIGHT | #EF_GREEN;
	else
		self.effects = self.effects | #EF_DIMLIGHT;

	#else
	self.effects = self.effects | #EF_DIMLIGHT;
	#endif
};

//===================================================================
// Remove glow when in idle state

void() MiniTurret_loseglow =
{
	#ifdef COLOURED_SENTRYFIRE
	self.effects = self.effects - (self.effects & (#EF_DIMLIGHT | #EF_RED | #EF_BLUE | #EF_YELLOW | #EF_GREEN));
	#else
	self.effects = self.effects - (self.effects & #EF_DIMLIGHT);
	#endif
};

//================================================================
// Sets the pitch angle towards the target position

void() ai_faceX_minit =
{
	#ifdef SENTRY_ANGLEX_AIM
	
	if (self.enemy == world)
		return;
	
	local vector angle_enemy;

	angle_enemy = vectoangles(self.origin - self.enemy.origin);
	
	if (!self.has_tesla) // Regular
	{
		// Cap angles
		if (angle_enemy_x > 3.2 && !(angle_enemy_x > 180))
			angle_enemy_x = 3.2;

		// added
		if (angle_enemy_x < 340 && angle_enemy_x > 180)
			angle_enemy_x = 340;
		// added
	}
	else // Turretized
	{
		if (angle_enemy_x > 12 && !(angle_enemy_x > 180))
			angle_enemy_x = 12;

		if (angle_enemy_x < 340 && angle_enemy_x > 180)
			angle_enemy_x = 340;
	}

	#ifdef VERBOSE_MINI_ANGLEX
	local string st;
	st = ftos(angle_enemy_x);
	sprint(self.real_owner,#PRINT_HIGH,"Current angle is = ",st,"\n");
	#endif

	self.angles_x = angle_enemy_x;
	
	#endif
};

//==========================================================================================
// Rotates the miniturret

void() MiniTurretRotate =
{
	if (self.heat > #SENTRY_ROTATIONSTEPS - 1)
        self.heat = 0;

    local float f3;

    // Standard sine
    f3 = getwave(self.heat/#SENTRY_ROTATIONSTEPS,#GWAVE_USEMINMAX,self.waitmin,self.waitmax,0,0,0);
    
    self.angles_y = anglemod(f3);

    self.heat = self.heat + 1;
};

//==========================================================================================
// Returns TRUE if we are facing targ entity

float(entity targ) MiniTurret_infront =
{
	local vector	vec;
	local float		dot;
	
	makevectors (self.angles);
	vec = normalize (self.origin - targ.origin);
	dot = vec * v_forward;
	
	if (dot > #MINITURRET_INFRONT)
	{
		return #TRUE;
	}

	return #FALSE;
};

//==========================================================================================
// Checks if the "targ" entity is currently within our active range

float(entity targ) MiniTurretEnemyInRange =
{
	local float distenemy, distcheck;
	
	distenemy = vlen(self.origin - targ.origin);
				
	distcheck = #MINITURRET_MAXRANGE;

	if (self.all_active & #IMPROVED_FOUR)
		distcheck = #MINITURRET_MAXRANGE_CIRCUITS;

	if (distenemy < distcheck)
		return #TRUE;

	return #FALSE;	
};

//=========================================================================================
// Handles flying resuming if launched, until handled by the fire think itself

void() MiniTurret_FlyLocktime =
{
	MiniTurret_FlyCheck();

	if (self.pausetime <= time)
	{
		self.nextthink = time + 0.1;

		if (!(self.is_malfunctioning & #SCREWUP_ONE))
			self.think = MiniTurretFire;
		else //
			self.think = MiniTurret_idle;
	}
	else
		self.nextthink = time + 0.1;
};

//=======================================================================================
// Locks MiniTurret on some entity, called with 'targ' already checked as valid enemy

void(entity targ) MiniTurretEngageEnemy =
{
	local float locktime;

	self.enemy = targ;
	
	if (!(self.is_malfunctioning & #SCREWUP_ONE))
		//self.think = MiniTurretFire;
		self.think = MiniTurret_FlyLocktime;

	locktime = #MINITURRET_LOCKTIME;
	
	if (self.all_active & #IMPROVED_FOUR)
		locktime = #MINITURRET_LOCKTIME_CIRCUITS;
	
	//self.nextthink = time + locktime;	
	self.nextthink = time + 0.1;

	// December 2024
	if (self.is_malfunctioning & #SCREWUP_ONE)
		self.nextthink = time + locktime;
	// End December 2024

	self.pausetime = time + locktime;
	
	sound(self, #CHAN_VOICE, "weapons/turrspot.wav", 1, #ATTN_NORM);
};

//===========================================================================================
// The device takes incoming damage from something or someone

void(entity attacker, float damage) MiniTurret_pain =
{
	if (self.health <= 0)
		return;
		
	if (!ceasefire && !intermission_running) // not allowed during ceasefire or intermission
	if (prematch < time) // Only if not in prematch
	if (self.enemy == world && attacker != world) // Not currently engaging anyone...
	{
		if (attacker.classname == "player")
		{
			#ifndef MAD_MINITURRET
			if (!Teammate(self.real_owner, attacker)) // Teammate takes entities
			#endif
			if (attacker.flags & #FL_CLIENT)			
			if (attacker.is_connected)
			if (attacker.health > 0) // alive?
			if (!(attacker.done_custom & #CUSTOM_BUILDING)) // skip ppl customizing
			if (attacker.playerclass != #PC_UNDEFINED) // skip observers
			if (attacker.penance_time < time) // Don't let lame teamkillers
			if (visible4(attacker,self))
			{				
				if (MiniTurretEnemyInRange(attacker))
				{
					MiniTurretEngageEnemy(attacker);
				}
			}
		}
		else if (IsMonster(attacker) && self.all_active & #IMPROVED_FOUR)
		{
			#ifndef MAD_MINITURRET
			if (!Teammate(self.real_owner, attacker.real_owner)) // Teammate takes entities
			#endif
			if (attacker.health > 0) // alive?
			if (visible4(attacker,self))
			{
				if (MiniTurretEnemyInRange(attacker))
				{
					MiniTurretEngageEnemy(attacker);
				}
			}
		}
	}
};

//===============================================================================================
// Oh noes! the miniturret is destroyed...

void() MiniTurret_die = // STAL backport: th_die is void here
{
	RemoveMyTimers(self); // EMP timer clean-up

	sprint(self.real_owner,#PRINT_HIGH,"Your mini-turret was destroyed.\n");

	self.real_owner.has_mini = self.real_owner.has_mini - (self.real_owner.has_mini & self.has_sentry);

	StdExplosion(self.origin);

	// November 2024
	local entity sprite;

	if (self.has_tesla) // Upside down?
	{
		local vector dirt; // Yeah so explosion flame will go downwards

		dirt_x = crandom() * 25;
		dirt_y = crandom() * 25;
		dirt_z = (random()* -60) - 20;

		sprite = SpawnSprite(1, #SPRITE_AIRBURST, self.origin, dirt, #SPRITEMOVE_USEDEF, 0.1); // STAL backport: SpawnSprite has no callback arg
	}
	else
		sprite = SpawnSprite(1,#SPRITE_AIRBURST,self.origin,'0 0 0',#SPRITEMOVE_UPSLOW,0.1); // STAL backport: SpawnSprite has no callback arg

    if (sprite)
    {
        sprite.effects = #EF_DIMLIGHT;

        if (self.real_owner.team_no == 1)
            sprite.effects = #EF_DIMLIGHT | #EF_BLUE;
        else if (self.real_owner.team_no == 2)
            sprite.effects = #EF_DIMLIGHT | #EF_RED;
		else if (self.real_owner.team_no == 3)
            sprite.effects = #EF_DIMLIGHT | #EF_YELLOW;
		else if (self.real_owner.team_no == 4)
            sprite.effects = #EF_DIMLIGHT | #EF_GREEN;
    }
	// End November 2024

	if (!self.has_tesla)
		dremove(self.demon_one);
	
	dremove(self);

	//return #THDIE_NON_ORGANIC;
};

//=========================================================================
// Engineer has used a Spanner on the mini-turret

void(entity device) Engineer_UseMiniTurret =
{
	self.building = device;

    local entity dist_checker;
	local string st;

	sprint(self, #PRINT_HIGH, "Mini-turret has ");
	st = ftos(device.health);
	sprint(self, #PRINT_HIGH, st);
    sprint(self, #PRINT_HIGH, "Ø");
	st = ftos(device.max_health);
    sprint(self, #PRINT_HIGH, st);
	sprint(self, #PRINT_HIGH, " ËÂ·ÏÙË, ");
	st = ftos(device.ammo_shells);
	sprint(self, #PRINT_HIGH, st);
	sprint(self, #PRINT_HIGH, "Ø");
	st = ftos(device.maxammo_shells);
    sprint(self, #PRINT_HIGH, st);
	sprint(self, #PRINT_HIGH, " ÛËÂÏÏÛ\n");

    // Pop up the menu
	self.current_menu = #MENU_ENGINEER_FIX_MINITURRET;
	self.menu_count = #MENU_REFRESH_RATE;

	//dodgy
	if (teamplay != 0 && !Teammate(self.building.real_owner,self)) { // Teammate takes entities
		Menu_EngineerFix_MiniTurret_Input(4);
		return;
	}

	// Start a Distance checker, which removes the menu if the player
	// gets too far away from the mini-turret.
	dist_checker = spawn();
	dist_checker.classname = "timer";
	dist_checker.owner = self;
	dist_checker.enemy = device;
	dist_checker.think = CheckDistance;
	dist_checker.nextthink = time + 0.3;
};

//================================================================================
// Menu displayed when a spanner is used on a friendly mini-turret

void() Menu_EngineerFix_MiniTurret =
{
	if (!self.building) return;

	local string st1, st2, st3, tempstr;

	st1 = GetDeviceHealthBar(self.building);

	st2 = "Kills∫ ";
	tempstr = ftos(self.building.frags);
	tempstr = colstr(tempstr,#COLSTR_NUMBERV);
	st2 = strcat(st2,tempstr);

	st2 = strcat(st2," ç Status∫ ");
	
	if (self.building.enemy)
		tempstr = "Attacking\n\n";
	else
		tempstr = "Idling   \n\n";

	if (self.building.ammo_shells <= 0)
		tempstr = "No shells\n\n";

	if (self.#cprint_fx & 1)
		tempstr = colstr(tempstr,#COLSTR_RED);

	st2 = strcat(st2, tempstr);

	st3 = "…ÓÛÙ·ÏÏÂ‰ ≈¯ÙÂÓÛÈÔÓÛ:   \n\n";

	if (self.building.all_active == 0)
		st3 = strcat(st3,"No enhancements yet   ");
	else
	{
		if (self.building.all_active & #IMPROVED_ONE)
			st3 = strcat(st3, "Increased ammo capacity \n");
							   
		if (self.building.all_active & #IMPROVED_TWO)
		{
			if (self.building.all_active & #IMPROVED_FIVE)
			{
				if (self.building.all_active & #IMPROVED_SIX)
					st3 = strcat(st3, "ÏÂˆÂÏ  ICE protection  \n");
				else
					st3 = strcat(st3, "ÏÂˆÂÏ  ICE protection  \n");
			}
			else
				st3 = strcat(st3, "ÏÂˆÂÏ  ICE protection  \n");
		}

		if (self.building.all_active & #IMPROVED_THREE)
			st3 = strcat(st3, "Enhanced armor structure\n");
		
		if (self.building.all_active & #IMPROVED_FOUR)
			st3 = strcat(st3, "Enhanced device circuits\n");
	}

	if (self.tf_items & #NIT_TURRET && !(self.building.tf_items & #NIT_TURRET))
	{
		st1 = strcat("\n\n.. Launch Turret           ",st1);
	}

	self.#cprint_fx = self.#cprint_fx + 1;

	CenterPrint4(self, "\n\n¡„ÙÈÔÓ:                \n\n.. Repair Mini-Turret      \n.. Recharge Mini-Turret    \n\n.. ŒÔÙËÈÓÁ                 \n\n.. Dismantle               \n\n.. Rotate Clockwise        \n.. Rotate Counter-Clockwise",st1,st2,st3);
};

//=====================================================================================
// Menu input handler for the teammate engineers tampering with this mini-turret

void(float inp) Menu_EngineerFix_MiniTurret_Input =
{
	local float metalcost; //am,
	//local string st;

	if (self.classname != "player" || self.building == world)
		return;

	if (inp == 1)
	{
		metalcost = (self.building.max_health - self.building.health) / 5;

		if (metalcost > self.ammo_cells)
			metalcost = ceil(self.ammo_cells);

		self.ammo_cells = self.ammo_cells - metalcost;
		self.building.health = self.building.health + (metalcost * 5);
	}
	else if (inp == 2)
	{
		metalcost = (self.building.maxammo_shells - self.building.ammo_shells);

		if (metalcost > self.ammo_shells)
			metalcost = ceil(self.ammo_shells);

		if (metalcost > 0)
			sound(self.building, #CHAN_ITEM, "weapons/lock4.wav", 1, #ATTN_NORM);

		self.ammo_shells = self.ammo_shells - metalcost;
		self.building.ammo_shells = self.building.ammo_shells + metalcost;
		if (self.building.ammo_shells > self.building.maxammo_shells)
			self.building.ammo_shells = self.building.maxammo_shells;
	}
	else if (inp == 4)
	{
        if (CheckEnemyDismantle() == #FALSE) return; //- OfN - ICE avoids enemy dismantle (see cpstuff.qc)

		RemoveMyTimers(self.building); // EMP clean-up

        sprint(self, #PRINT_HIGH, "You dismantle the mini-turret.\n");
//CH will give you half of cost + max of 20
		self.ammo_cells = self.ammo_cells + (#BUILD_COST_MINITURRET * 0.5) + floor(self.building.health / 15); // November 2024 - was BUILD_COST_FIELDGEN
		self.building.real_owner.has_mini = self.building.real_owner.has_mini - (self.building.real_owner.has_mini & self.building.has_sentry);//(self.building.real_owner.has_fieldgen - 1);

#ifdef QUAKE_WORLD
		if (Teammate(self.building.real_owner,self) && teamplay != 0 && self.building.real_owner != self) { //Boot em if they dismantle too many
			Add_Building_Teamkill (self, "mini-turret");
		}
#endif

        self.building.health=0; // - OfN aborts hacks on it
		
		if (!self.building.has_tesla)
			dremove(self.building.demon_one);

        dremove(self.building);
	}
	else if (inp == 6) //WK
	{
		sprint(self, #PRINT_HIGH, "You rotate it clockwise 45 degrees\n");
		
        self.building.angles_y = anglemod(self.building.angles_y - 45);
        
		self.building.angles_y = ((ceil(self.building.angles_y / 10)) * 10); //CH set last int to 0
		
        self.building.waitmin = self.building.angles_y - #SENTRY_ROTATIONWIDTH;
		self.building.waitmax = self.building.angles_y + #SENTRY_ROTATIONWIDTH;
        self.building.heat = rint(#SENTRY_ROTATIONSTEPS/2);

		ResetMenu();		
		self.impulse = 0;
		return;        
	}
	else if (inp == 7) //WK
	{
		sprint(self, #PRINT_HIGH, "You rotate it counter-clockwise 45 degrees\n");
		
        self.building.angles_y = anglemod((self.building.waitmin + #SENTRY_ROTATIONWIDTH) + 45);
        
        self.building.angles_y = ((ceil(self.building.angles_y / 10)) * 10); //CH set last int to 0
		
        self.building.waitmin = self.building.angles_y - #SENTRY_ROTATIONWIDTH;
		self.building.waitmax = self.building.angles_y + #SENTRY_ROTATIONWIDTH;
        self.building.heat = 0;		

		ResetMenu();		
		self.impulse = 0;
		return;
	}
	// December 2024
	else if (inp == 8)
	{
		if (!(self.tf_items & #NIT_TURRET) || self.building.tf_items & #NIT_TURRET)
		{
			//sprint(self,#PRINT_HIGH,"You do not have the Turret upgrade!\n");
			//CuTFMenuSound(#MENUSOUND_WRONG);
			//self.impulse = 0;
			return;
		}
		else
		{
			if (self.ammo_cells < #METALCOST_MTURRET)
			{
				sprint(self,#PRINT_HIGH,"You need more metal (#METALCOST_MTURRET) to perform this action!\n");
				CuTFMenuSound(#MENUSOUND_WRONG);
				self.impulse = 0;
				return;
			}

			self.building.angles_z = 180;
			self.building.velocity_z = #MINITURRET_LAUNCHSPEED;
			self.building.movetype = #MOVETYPE_FLY;

			setsize(self.building,'-16 -16 -32','16 16 -16');
			setorigin(self.building,self.building.origin + '0 0 32');
			dremove(self.building.demon_one); // Remove base

			self.building.job = #TRUE; // Set to false when not turretizing/flying
			self.building.has_tesla = #TRUE; // Always TRUE for upside down mini's

			self.building.tf_items = self.building.tf_items | #NIT_TURRET;

			self.ammo_cells = self.ammo_cells - #METALCOST_MTURRET;

			// March 2025 - Fixes Doc exploit
			self.building.view_ofs = '0 0 -32';
		}
	}
	// End December 2024
	if ((inp >= 1 && inp <= 4) || inp == 8)
	{
		ResetMenu();		
		self.impulse = 0;

		bound_other_ammo(self);

		if (self.armorvalue == 0)
		{
			self.armortype = 0;	// lost all armor
			self.armorclass = 0; // lost special armor
			self.items = self.items - (self.items & (#IT_ARMOR1 | #IT_ARMOR2 | #IT_ARMOR3));
		}

		W_SetCurrentAmmo();
	}
};

//=====================================================================================================================
// Used by the "delmini" impulse and cmd client-command, destroys the specified mini-turret. Returns TRUE if success

float(float deviceid) DelMiniTurret =
{
	local entity te;
	
    te = find(world, classname, "building_miniturret");
	
    while (te)
    {
		if (te.real_owner == self && (deviceid == te.has_sentry || deviceid == -1))
		{
			TF_T_Damage(te, world, world, te.health+100, 0, 0);
			return #TRUE;
		}

		te = find(te, classname, "building_miniturret");
	}
	
    return #FALSE;
};
