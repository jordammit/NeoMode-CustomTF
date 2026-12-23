/*=======================================================//
// camlook.QC - CustomTF 3.2.OfN          - 27/09/2020 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains functions related to the camera view
---------------------------------------------------------//
 I think Shaka tried to make viewing from cameras
 possible, as did SB-1 too. I'm the real pro, so I'll be
 the one who achieves it! ^_^
=========================================================*/

#define CAMLOOK_MELEE     0
#define CAMLOOK_WEAPON    1

#define oldweapon b_b

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For player entity:
------------------

.rotate           - Old v_angle before starting watching thru camera
.is_cameraviewing - TRUE if player is currently watching thru his/her camera
.b_b              - (#oldweapon) Name of the weapon view model .mdl file before starting watch

For the dummie entity:
----------------------

.b_b         - (#dummieflag) For fast searches, flag of dummie entities
.demon_one   - Points to the camera entity
.pos3        - Original dummie origin position

For the camera entity:
----------------------

.pos3       - Holds the view angle of the camera, separated from .angles

================================================================================================*/

void() SwitchToCamera;
void(float reportit) SwitchFromCamera;
entity() CreateDummie;
void() RemoveDummie;
void() DummieThink;
float() CanSwitchToCamera;
void(entity old_e, entity new_e) UpdateDummieTargets;
float(entity player) IsInvalidFromDummie;
void(entity player) StartValidationTimer;

//================================================================
// Called when a player used the corresponding impulse

void() CameraSwitchView =
{
	#ifndef CAMLOOK_DISABLED
	if (!(self.has_camera & 1))
		return;

	if (self.is_cameraviewing)
		SwitchFromCamera(#TRUE);
	else
	{
		if (!camlook)
		{
			sprint(self,#PRINT_HIGH,"Camera look-through is disabled!\n");
			return;
		}
		if (neo && self == neoLives) // STAL: Neo jumps to his camera instead
		{
			NeoCameraJump();
			return;
		}
		SwitchToCamera();
	}
	#endif
};

//===================================================================
// Switch to camera view

void() SwitchToCamera =
{
#ifndef CAMLOOK_DISABLED

	if (!camlook)
		return;

	local entity camera, dummie;
	local float done;
	
	if (!(self.has_camera & 1))
		return;
	if (self.is_cameraviewing)
		return;
	
	if (!CanSwitchToCamera())
	{
		sprint(self,#PRINT_HIGH,"Can't look through camera right now.\n");
		CuTFMenuSound(#MENUSOUND_WRONG);
		return;
	}

	camera = find(world, classname, "building_camera");
	if (camera.real_owner == self)
		done = #TRUE;
	while (!done)
	{
		camera = find(camera, classname, "building_camera");
		if (camera.real_owner == self)
			done = #TRUE;
		if (camera == world)
			done = #TRUE;
	}
	
	if (camera == world)
		return;

	if (camera.has_sentry == #FALSE) // April 2022, set to TRUE when it has stopped and set
		return;

	if (camera.is_malfunctioning & #SCREWUP_FOUR) // Assassin lens enemy hack
	{
		sprint(self, #PRINT_HIGH, "This camera is hacked to kill viewer!\n");
        deathmsg=#DMSG_CAMLENS;
        TF_T_Damage(self, self, camera, self.health + 50, #TF_TD_DIRECT | #TF_TD_IGNOREARMOUR | #TF_TD_IGNORERESIST, #TF_TD_OTHER);
            
        sound (self, #CHAN_MISC, "effects/crunch.wav", 1, #ATTN_NONE);
		return;
	}

	dummie = CreateDummie();

	if (!dummie)
		return;
		
	dummie.demon_one = camera;

	local vector tvec;

	self.rotate = self.v_angle;	
	
	//-----------------------------------------//
	tvec = camera.pos3;
	tvec_x = (tvec_x * -1);
	makevectors (tvec);
	self.angles = vectoangles (v_forward);
	//-----------------------------------------//

	self.view_ofs = '0 0 0';

	self.origin = camera.origin;

	if (camera.has_teleporter == #TRUE) // If we adjusted the camera vertically on its spawn, move down our viewing pos
		self.origin_z = self.origin_z - 16;

	setorigin(self,self.origin);
	
	self.fixangle = #TRUE;
	
	self.is_cameraviewing = #TRUE;
	self.#oldweapon = self.weaponmodel;

	self.takedamage = #DAMAGE_NO;
	self.flags = self.flags | #FL_NOTARGET;

	self.movetype = #MOVETYPE_NONE; // End of September
	self.solid = #SOLID_NOT; // End of september
	
	self.weaponmodel= "";
	self.frame = 0;
	self.weaponframe = 0;	

	self.modelindex = modelindex_null;
	
	self.tfstate = self.tfstate | #TFSTATE_CANT_MOVE;

	TeamFortress_SetSpeed(self);
	
	sprint(self, #PRINT_HIGH, "Camera view activated\n");

	self.current_menu = 0;
	self.StatusRefreshTime = time;
	self.building = world;

	local float jobslot;
	
	jobslot = GetJobSlot(self, #JOB_HACKER);

	if (jobslot)//if (self.job & #JOB_HACKER)
		self.hack_target = world; // STAL backport: CyberNet's .hack_target, no SetDemonTwo

	self.gravity = 0; // TOCHECK: April 2022

	CC_Init(camera);
#endif
};

//========================================================================
// Switch from camera view to normal state

void(float reportit) SwitchFromCamera =
{	
#ifndef CAMLOOK_DISABLED
	//if (!camlook)
	//	return; ENABLE THEM TO SWITCH FROM CAMERA BACK if server disables it in realtime

	if (!(self.has_camera & 1))
		return;
	if (!self.is_cameraviewing)
		return;
	
	RemoveDummie();

	self.v_angle = self.rotate;
	
	self.rotate_x = (self.rotate_x * -1);
    makevectors (self.rotate);
    self.angles = vectoangles (v_forward);

	self.view_ofs = '0 0 22';
	setorigin(self,self.origin);

	self.fixangle = #TRUE;
	
	self.weaponmodel = self.#oldweapon;
	self.weaponframe = 0;
			
	self.is_cameraviewing = #FALSE;

	self.tfstate = self.tfstate - (self.tfstate & #TFSTATE_CANT_MOVE);
	TeamFortress_SetSpeed(self);
	
	self.solid = #SOLID_SLIDEBOX; // End of September
	self.movetype = #MOVETYPE_WALK; // End of September

	self.takedamage = #DAMAGE_AIM;
	self.flags = self.flags - (self.flags & #FL_NOTARGET);

	// Report it if requested
	if (reportit)
		sprint(self, #PRINT_HIGH, "Returning to normal view\n");

	self.gravity = 1; // TOCHECK: April 2022


	CC_Quit();

	self.current_menu = 0;
	self.StatusRefreshTime = time;

	StartValidationTimer(self); // April 2022

#endif
};

//==========================================================================================
// Touch function for the dummie, basically switches from cam if touched by a tkd player

void() DummieTouch =
{
	// fixed with validation timer - FIXME: Tkd traspass as i tried here doesn't work properly, it causes the tkd'er to get stuck with kicked enemy sometimes
	if (other.classname != "player")
		return;

	if (!GetJobSlot(other, #JOB_TKD))//if (!(other.job & #JOB_TKD))
		return;

	self = SwitchDummie(self);

	player_touch();
};

//============================================================================================
// Create the dummie entity

entity() CreateDummie =
{
	if (self.frame < 12 || self.frame > 28)
		return world;
	
	newmis = spawn();
	
	newmis.solid = #SOLID_BBOX;
	newmis.movetype = #MOVETYPE_STEP;
	newmis.takedamage = #DAMAGE_AIM;

	newmis.health = 99999;// November 2024 was 1200;
	newmis.th_die = SUB_NullRet; // STAL backport: th_die returns a value

	setsize (newmis, #VEC_HULL_MIN, #VEC_HULL_MAX);

	newmis.classname = "cam_dummie";
	newmis.modelindex = self.modelindex;
	newmis.colormap = self.colormap;
	newmis.skin = self.skin;

	newmis.angles = self.angles;
	newmis.origin = self.origin;
	
	setmodel (newmis, "progs/player.mdl");
	
	newmis.owner = world;
	newmis.real_owner = self;
	
	newmis.think = DummieThink;
	newmis.touch = DummieTouch;//SUB_Null;//DummieTouch; // added touch in April 2022 //SUB_Null;
	newmis.nextthink = time + 0.1;

	newmis.team_no = self.team_no;
	newmis.is_connected = #TRUE; // June 2022

	setorigin(newmis, newmis.origin);

	if (self.frame >=17 && self.frame <= 28)
	{
		newmis.has_camera = #CAMLOOK_MELEE;
		newmis.frame = 17;
	}
	else if (self.frame >=12 && self.frame <=16)
	{
		newmis.has_camera = #CAMLOOK_WEAPON;
		newmis.frame = 12;
	}
	else // Abort
	{
		dremove(newmis);
		return world;
	}

	newmis.pos3 = newmis.origin;

	newmis.#dummieflag = #STRFLAG_DUMMIE;
	UpdateDummieTargets(self,newmis);

	return newmis;
};

//============================================================================
// Restores everything back to normal state and removes the dummie entity

void() RemoveDummie =
{
	local entity te;
	local float success;

	success = #FALSE;

	te = find(world, classname, "cam_dummie");

	while (te != world && success == #FALSE)
	{
		if (te.real_owner == self)
			success = #TRUE;
		else
			te = find(te, classname, "cam_dummie");
	}

	if (!success)
		return;

	setmodel (self, "progs/player.mdl");
	self.origin = te.origin;

	UpdateDummieTargets(te,self);

	te.is_connected = #FALSE;

	dremove(te);
};

//==============================================================================================================================
// Dummie think, just its animation frames update, moving angle of camera and check for movement, in which case we force out

void() DummieThink =
{
	if (self.demon_one.health <= 0) // April 2022
	{
		SwitchMeFromCamera(self.real_owner);
		return;
	}

	if (self.demon_one.is_malfunctioning & #SCREWUP_FOUR) // Assassin lens enemy hack
	{
		SwitchMeFromCamera(self.real_owner);

		sprint(self.real_owner, #PRINT_HIGH, "This camera is hacked to kill viewer!\n");
        deathmsg=#DMSG_CAMLENS;
        TF_T_Damage(self.real_owner, self.real_owner, self.demon_one, self.real_owner.health + 50, #TF_TD_DIRECT | #TF_TD_IGNOREARMOUR | #TF_TD_IGNORERESIST, #TF_TD_OTHER);
            
        sound (self.real_owner, #CHAN_MISC, "effects/crunch.wav", 1, #ATTN_NONE);
		return;
	}

	self.frame = self.frame + 1;

	if (self.has_camera) // Normal weapon?
	{
		if (self.frame >= 17)
			self.frame = 12;
	}
	else // Melee then
	{
		if (self.frame >= 29)
			self.frame = 17;	
	}
	
	self.nextthink = time + 0.1;

	local float contents;
	contents = pointcontents(self.origin);

	if (ceasefire || contents == #CONTENT_SLIME || contents == #CONTENT_LAVA || (contents == #CONTENT_WATER && !(self.real_owner.tf_items & #NIT_SCUBA)))//self.pos3 != self.origin || pointcontents(self.origin)!=#CONTENT_EMPTY) // If we somehow move switch back
	{
		local entity oself;
		oself = self;

		self = self.real_owner;
		
		SwitchFromCamera(#FALSE);

		self = oself;
		return;
	}

	if (!self.demon_one)
		return;

	// Update angle of camera, with our view angles
	self.demon_one.angles = self.real_owner.angles; 
	self.demon_one.pos3 = self.real_owner.v_angle; // for restoring view angle for camera on getting back to it
};

//===========================================================================
// Returns TRUE only if self could actually switch to camera view

float() CanSwitchToCamera =
{
	if (!(self.flags & #FL_ONGROUND))
		return #FALSE;
	if (self.gravity != 1)
		return #FALSE;
	if (self.velocity != '0 0 0')
		return #FALSE;
	if (self.attack_finished > time)
		return #FALSE;
	if (self.tfstate & (#TFSTATE_PSIONIZED | #TFSTATE_CANT_MOVE | #TFSTATE_RELOADING | #TFSTATE_AIMING | #TFSTATE_GRENTHROWING | #TFSTATE_GRENPRIMED | #TFSTATE_INFECTED | #TFSTATE_TRANQUILISED))
		return #FALSE;
	if (self.flags & #FL_FINALIZED)
		return #FALSE;
	if (self.items & (#IT_INVISIBILITY | #IT_QUAD | #IT_INVULNERABILITY | #IT_SUIT))
		return #FALSE;
	if (self.invisible_finished > time
			||self.invincible_finished > time
			||self.super_damage_finished > time
			||self.radsuit_finished > time)
		return #FALSE;
	if (self.modelindex != modelindex_player)
		return #FALSE;	
	if (intermission_running)
		return #FALSE;
	if (self.effects & (#EF_DIMLIGHT | #EF_BRIGHTLIGHT))
		return #FALSE;
	// October 2020
	if (self.is_feigning)
		return #FALSE;
	if (self.is_detpacking || self.is_toffingadet)
		return #FALSE;
	if (self.is_building)
		return #FALSE;
	if (self.is_haxxxoring)
		return #FALSE;
	if (self.deadflag)
		return #FALSE;
	//if (self.is_undercover)
	//	return #FALSE;
	if (self.playerclass == #PC_UNDEFINED)
		return #FALSE;
	if (self.done_custom & #CUSTOM_BUILDING)
		return #FALSE;
	if (ceasefire)
		return #FALSE;
	//if (self.job_finished >= time) // April 2022
	if (GetJobFinished(self, 1) >= time)
		return #FALSE;
	if (GetJobFinished(self, 2) >= time)
		return #FALSE;
	if (GetJobFinished(self, 3) >= time)
		return #FALSE;	
	if (self.job & #JOB_ACTIVE) // April 2022
		return #FALSE;
	if (self.job2 & #JOB_ACTIVE)
		return #FALSE;
	if (self.job3 & #JOB_ACTIVE)
		return #FALSE;

	return #TRUE;
};

//==============================================================================
// Sitches back to normal state when you aren't self

void(entity player) SwitchMeFromCamera =
{
	local entity oself;

	oself = self;

	self = player;

	SwitchFromCamera(#FALSE);

	self = oself;
};

//=================================================================================
// Swicthes dummie ent from camera and returns the player owner of the dummie

entity(entity dummie) SwitchDummie =
{
	//if (dummie.classname != "cam_dummie")
	//	return world;

	local entity plyr;
	plyr = dummie.real_owner;

	SwitchMeFromCamera(plyr);

	return plyr;
};

//=============================================================================
// Returns TRUE if a valid dummie

float(entity ent) IsDummie =
{
	if (ent.classname == "cam_dummie")
		return #TRUE;
	
	return #FALSE;
};

//===========================================================================
// Returns the dummie owner

entity(entity ent) DummieOwner =
{
	return ent.real_owner;
};

//=============================================================================
// Retrieves the dummie entity

entity(entity player) GetMyDummie =
{
	local entity te;

	te = world;

	te = find(world, classname, "cam_dummie");

	while (te)
	{
		if (te.real_owner == player)
			return te;

		te = find(te, classname, "cam_dummie");
	}

	return te;
};

//==============================================================================
// Traspasses target/enemy/goalentity's of all AI entities

void(entity old_e, entity new_e) UpdateDummieTargets =
{
	local entity te;

	// Sentry Guns
	te = find(world, classname, "building_sentrygun"); // STAL backport: building_sentry in modern Prozac
	
	while (te)
	{
		if (te.enemy == old_e)
			te.enemy = new_e;
		if (te.goalentity == old_e)
			te.goalentity = new_e;

		te = find(te, classname, "building_sentrygun");
	}

	// Tesla Coils
	te = find(world, classname, "building_tesla");
	
	while (te)
	{
		if (te.enemy == old_e)
			te.enemy = new_e;
		if (te.oldenemy == old_e)
			te.oldenemy = new_e;
		if (te.goalentity == old_e)
			te.goalentity = new_e;

		te = find(te, classname, "building_tesla");
	}

	// Mini-Turrets
	te = find(world, classname, "building_miniturret");
	
	while (te)
	{
		if (te.enemy == old_e)
			te.enemy = new_e;
		if (te.oldenemy == old_e)
			te.oldenemy = new_e;
		if (te.goalentity == old_e)
			te.goalentity = new_e;

		te = find(te, classname, "building_miniturret");
	}

	// MegaTF Base-Turrets
	te = find(world, classname, "monster_turret");
	
	while (te)
	{
		if (te.enemy == old_e)
			te.enemy = new_e;
		if (te.oldenemy == old_e)
			te.oldenemy = new_e;
		if (te.goalentity == old_e)
			te.goalentity = new_e;

		te = find(te, classname, "monster_turret");
	}

	// Monsters and AI
	te = find(world, #monsterflag, #STRFLAG_MONSTER);
	
	while (te)
	{
		if (te.enemy == old_e)
			te.enemy = new_e;
		if (te.oldenemy == old_e)
			te.oldenemy = new_e;
		if (te.goalentity == old_e)
			te.goalentity = new_e;

		te = find(te, #monsterflag, #STRFLAG_MONSTER);
	}
};

//==========================================================================================
// Returns TRUE if an enemy dummie and not a spy disguised as the tester team color 

float(entity tested, entity tester) IsEnemyDummie =
{
	if (tested.classname != "cam_dummie")
		return #FALSE;
	if (Teammate(tester, tested.real_owner))
		return #FALSE;
	if (UndercoverTeammate(tested.real_owner, tester)) // STAL backport: CuTF09 undercover test
		return #FALSE;

	return #TRUE;
};

//================================================================================================
// Returns the correct player entity for an entity taking into account the camera dummies

entity(entity ent) ResolveEntDummies =
{
	//if (ent.classname == "player")
	//	return ent;
	if (ent.classname == "cam_dummie")
		return ent.real_owner;

	return ent;
};

//=========================================================================================
// Returns TRUE if the player is camera viewing and so, has dummie entity

float(entity ent) IsInCameraView =
{
	if (ent.classname == "player")
		return ent.is_cameraviewing;
	
	return #FALSE;
};

//===================================================================================================
// Workaround for dummie stuck on players or other entities, returns TRUE if intersecting anything

#define CAMLOOK_TOUCHOFFSET 0//GIB --> 1.95//GIB--> 1.9//GIB --> 1.89//GIB--> 1.8 //stuck -> 2 //Stuck -> 1.99//stuck -> 1.985//stuck -> 1.98//Stuck -> 1.975
float(entity e1, entity e2) EntsTouching4 =
{
    if (e1.absmin_x + #CAMLOOK_TOUCHOFFSET > e2.absmax_x)
        return #FALSE;
    if (e1.absmin_y + #CAMLOOK_TOUCHOFFSET > e2.absmax_y)
        return #FALSE;
    if (e1.absmin_z + #CAMLOOK_TOUCHOFFSET > e2.absmax_z)
        return #FALSE;

    if (e1.absmax_x - #CAMLOOK_TOUCHOFFSET < e2.absmin_x)
        return #FALSE;
    if (e1.absmax_y - #CAMLOOK_TOUCHOFFSET < e2.absmin_y)
        return #FALSE;
    if (e1.absmax_z - #CAMLOOK_TOUCHOFFSET < e2.absmin_z)
        return #FALSE;

    return #TRUE;
};

float(entity player) IsInvalidFromDummie =
{
	local entity te;

	te = findradius(player.origin, 64);

	while (te)
	{
		if (te != player)
		if (EntsTouching4(te, player))
			return #TRUE;

		te = te.chain;
	}

	return #FALSE;
};

void() ValidationTimer_think =
{
	if (IsInvalidFromDummie(self.owner))
	{
		deathmsg = #DMSG_CAMCONFLICT;
		TF_T_Damage(self.owner, self.owner, self.owner, self.owner.health + 80, #TF_TD_DIRECT | #TF_TD_IGNOREARMOUR | #TF_TD_IGNORERESIST | #TF_TD_FORCEGIB | #TF_TD_FORCEDEATH | #TF_TD_NO_INVUL, #TF_TD_OTHER);
	}
	dremove(self);
};

void(entity player) StartValidationTimer =
{
	local entity tm;

	tm = spawn();
	tm.classname = "timer";
	tm.owner = player;
	tm.think = ValidationTimer_think;
	tm.nextthink = time + 0.1;
};