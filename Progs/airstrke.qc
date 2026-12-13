/*=======================================================//
// airstrke.QC - CustomTF 3.2.OfN         - 02/08/2020 - //
// by Sergio FumaÒa Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains the megatf-style airstrike functions
---------------------------------------------------------//
 I've tried to mimetize how the airstrike works for the
 sniper in MegaTF, if there are differences it's either 
 that I prefer it this way or simply wrong imitation.
=========================================================*/

// Airstrike settings

#define AIRSTRIKE_TIME        130 // Seconds to charge the airstrike // May 2021 was 160
#define AIRSTRIKE_VARIABILITY  20 // Seconds of randomness added or substracted to time, +/- this
#define AIRSTRIKE_DMG         800 // Radius damage the airstrike does - currently same as detpack, 800
#define AIRSTRIKE_MAXSPRITES    8 // Maximum amount of sprites/particle events to randomly spawn on explosion
#define AIRSTRIKE_MINSPRITES    5 // Minimum amount of sprites/particle events to randomly spawn on explosion
#define AIRSTRIKE_VECMAXZONE  224 // Value +/- to be added to the central origin for calculating the random zone x and y

// For testing...
#ifdef AIRSTRIKE_TEST
#define AIRSTRIKE_TIME        10 // Seconds to charge the airstrike
#define AIRSTRIKE_VARIABILITY  2 // Seconds of randomness added or substracted to time
#endif

// Step/phase-delays for the airstrike event
#define AIRSTRIKE_TIME_FIRST  10
#define AIRSTRIKE_TIME_SECOND  4
#define AIRSTRIKE_TIME_THIRD   1.8
#define AIRSTRIKE_TIME_FOURTH  5

#define AIRSTRIKE_COMEBACK #AIRSTRIKE_TIME_FIRST + #AIRSTRIKE_TIME_SECOND + #AIRSTRIKE_TIME_THIRD + #AIRSTRIKE_TIME_FOURTH + 3.2

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For player entity:
------------------

.airstrike_ready - (dedicated field) We have an airstrike ready if TRUE, if FALSE, still waiting
.airstrike_time  - (dedicated field) Used to restrict/control reissues of the airstrike impulse 

For the Airstrike timer entity:
-------------------------------

(None)

For the Airstrike dot/event entity:
-----------------------------------

.has_sentry     - Status/step/phase currently happening for the airstrike event

================================================================================================*/

//-------------------------------------------------------//
// Function declarations                                 //
//-------------------------------------------------------//

void() AirstrikeTimer_think;
entity(entity player) GetLaserSightEnt;
float(vector spot) IsValidAirstrikeSpot;
//void(vector spot) SetAirstrikeSpot;
void(entity sight) SetAirstrikeSpot;
void() AirstrikeDot_think;
void() AirstrikeSpriteCallback;
string(float thinktime) GetRemainingTimeForAirstrike;

//===============================================================
// Airstrike related precache's

void() AirstrikePrecache =
{
	// Airstrike related sounds
	precache_sound("weapons/notarget.wav");
	precache_sound("weapons/radioair.wav");
	precache_sound("weapons/fighter.wav");
	precache_sound("weapons/airstrik.wav");	

	precache_model2("progs/colsight.spr"); // STAL: the spot uses it, even without megatf sights
};

//===============================================================
// Gets our airstrike timer entity (if any) for the player

entity(entity player) GetAirstrikeTimer = 
{
	local entity te;
	te = world;

	te = find(world, classname, "airstrike_timer");
	
	while (te)
	{
		if (te.owner == player)
			return te;

		te = find(te, classname, "airstrike_timer");
	}

	return world;
};

//================================================================
// Removes player's Air-Strike timer, if any

float(entity player) RemoveAirstrikeTimer =
{
	local entity tent;
	tent = GetAirstrikeTimer(player);

	player.airstrike_ready = #FALSE;

	if (tent != world)
	{
		dremove(tent);
		return #TRUE;
	}

	return #FALSE;
};

//=============================================================
// Sets the main Air-Strike timer on

void(entity player) SetAirstrikeTimer =
{
	// This function gets called without even checking the basics, so...
	if (!(player.cutf2_items & #CUTF2_AIRSTRIKE))
		return;
	
	// July 2021 - Sanity
	if (player.classname != "player" || !(player.flags & #FL_CLIENT))
		return;

	if (player.airstrike_ready) // Timer already did hit time
		return;

	// Check if we got an Airstrike timer already
	if (GetAirstrikeTimer(player) != world)
		return;  // yeah so return;

	local entity te;

	te = spawn();
	te.owner = player;
	te.classname = "airstrike_timer";
	te.nextthink = time + #AIRSTRIKE_TIME + crandom() * #AIRSTRIKE_VARIABILITY;
	te.think = AirstrikeTimer_think;

	#ifdef AIRSTRIKE_DISPLAY_TIMELEFT
	local string tmpstr;
	tmpstr = GetRemainingTimeForAirstrike(te.nextthink);

	sprint(player,#PRINT_HIGH,"Airforceç Time left for next bomber raid is ",tmpstr,"\n");
	#endif
};

//====================================================================
// Main think for the Airstrike timer

void() AirstrikeTimer_think =
{
	// First check for consistency
	if (self.owner.classname != "player"
		|| self.owner.airstrike_ready // we have an airstrike ready
		|| !(self.owner.cutf2_items & #CUTF2_AIRSTRIKE) // don't have airstrike item
		// || // 
		) 
	{
		dremove(self);
		return;
	}

	// Flag player as airstrike-ready
	self.owner.airstrike_ready = #TRUE;

	local float rnum;
	rnum = random();

	if (rnum < 0.25)
		sprint(self.owner,#PRINT_HIGH,"Airforceç Falcon wing confirms aerial support!\n");
	else if (rnum < 0.5)
		sprint(self.owner,#PRINT_HIGH,"Airforceç Reporting full coverage of the zone!\n");
	else if (rnum < 0.75)
		sprint(self.owner,#PRINT_HIGH,"Airforceç Falcon-one reports zone coverage!\n");
	else
		sprint(self.owner,#PRINT_HIGH,"Airforceç Aerial units deployed and ready!\n");

	PlayRadioBuzz(self.owner); // April 2021
	
	// Remove timer entity
	dremove(self);
};

//======================================================================
// Player has used the airstrike impulse/alias (Watchout: using self)

void() AirstrikeImpulse =
{
	#ifdef ARMYEXTRAS_TEST
	if (self.job & #JOB_ARMY)
	{
		if (self.demon_three)
		{
			self.demon_three.frags = self.demon_three.frags +2;
		}
		else if (self.demon_two)
		{
			self.demon_two.frags = self.demon_two.frags +2;
		}
		else if (self.demon_one)
		{
			self.demon_one.frags = self.demon_one.frags +2;
		}
		
	}
	return;
	#endif

	#ifdef FLOATING_TEST
	ThrowGibTest();
	return;
	#endif
	

// TEST DECEMBER 2021 -----------------------//

	/*local entity te;
	local float counter;
	te = find(world,classname,"item_tfgoal");
	
	counter = 0;

	while (te)
	{
		if (te.netname == "Poison")
			counter = counter + 1;

		te = find(te, classname, "item_tfgoal");
	}

	if (!counter)
		sprint(self,#PRINT_HIGH,"No poison entities\n");
	else
	{
		if (counter == 1)
			sprint(self,#PRINT_HIGH,"Only one poison\n");
		else
		{
			local string tempstring;
			tempstring = ftos(counter);
			sprint(self,#PRINT_HIGH,tempstring," poison entities!!!\n");
		}
	}*/


//-------------------------------------------//

	// TOCHECK: REMOVE THIS: Used to test a fragfile
	//bprint(#PRINT_MEDIUM,self.netname, " takes 2 loads of "," TESTstring buckshot\n");
	//return;
	//bprint(#PRINT_MEDIUM,self.netname," fell to his death\n");

	//bprint(#PRINT_HIGH,"&cf00Hey sup?&r\n");
	//return;

	// TEST STRINGS

	//sprint(self,#PRINT_HIGH,"d_n_n = \""," ‰ÚÔÂ‰ ‚ÏıÂßÛ ÊÏ·Á°\"\n\nd_n_t = \" ‰ÚÔÂ‰ ‚ÏıÂßÛ ÊÏ·Á°\"\n\nn_b = \" ÁÔÙ ‚ÏıÂßÛ ÊÏ·Á°\"\n");
	//sprint(self,#PRINT_HIGH," „·ÙıÚÂ‰ ÚÂ‰ßÛ ÊÏ·Á°\n");
	//return;

	// END TEST STRINGS

	#ifdef BIOMONSTER_TEST
	
	local entity targ;
	local entity BioInfection;

	targ = find(world, classname, "monster_shambler");

	if (!targ)
	{
		sprint(self,#PRINT_HIGH,"No shamblers\n");
		return;
	}


	trace_ent = targ;

	local string tmps;
	tmps = GetMonsterName(trace_ent);
	sprint(trace_ent.real_owner,#PRINT_HIGH,"Your ",tmps," ",trace_ent.netname," has been infected!\n");

	// Report to infecter
	sprint(self,#PRINT_HIGH,"You infect the ",tmps, " ", trace_ent.netname,"!\n");

    // Report to teammates of owner
    teamprefixsprint(trace_ent.real_owner.team_no,trace_ent.real_owner);
    teamsprint6(trace_ent.real_owner,"The ",tmps," ", trace_ent.netname," has been infected!\n","");



	targ.tfstate = targ.tfstate | #TFSTATE_INFECTED;
	
    BioInfection = spawn ();
    BioInfection.classname = "timer";
    BioInfection.netname = "biotimer";
    BioInfection.owner = self;
    BioInfection.nextthink = time + 2;
    BioInfection.think = BioInfection_MonsterDecay;
    BioInfection.enemy = targ;
	
    targ.infection_team_no = self.team_no;
	return;
	#endif

	#ifdef MULTIFRAG_TEST
	MultiFrag_event(self,self);
	return;
	#endif

	#ifdef ANGLESHOW_TEST
	local string ts;
	ts = ftos(self.angles_x);
	sprint(self,#PRINT_HIGH,"X = ", ts," - ");
	ts = ftos(self.angles_y);
	sprint(self,#PRINT_HIGH,"Y = ", ts," - ");
	ts = ftos(self.angles_z);
	sprint(self,#PRINT_HIGH,"Z = ", ts,"\n");
	return;
	#endif

	//===================== CODE TO TRIGGER Telsa And scrags toward owner, for the 2nd promotional video of PROZACQW


	/*local entity scrag, oself;

	scrag = find(world,classname,"monster_wizard");

	if (scrag)
	{
		oself = self;

		self = scrag;
		self.enemy = oself;
		HuntTarget();

		self = oself;
	}*/

	/*local entity tesla, oself, scrag;

	tesla = find(world, classname, "building_tesla");
	
	if (tesla)
	{
		oself = self;

		self = tesla;

		scrag = find(world, classname, "monster_wizard");

		if (scrag)
		{
			self.enemy = scrag;
			self.oldenemy = self.enemy; //CH for sbar
	
			Tesla_FoundTarget ();		

			self.waitmax = #TRUE;
		}

		self = oself;

		self.enemy = oself;
		self.oldenemy = self.enemy; //CH for sbar
	
		Tesla_FoundTarget ();		

		self.waitmax = #TRUE;

		self = oself;
	}*/


	//============================= END ================================
	
	if (!(self.cutf2_items & #CUTF2_AIRSTRIKE)) // Don't have Airstrike
		return;

	if (!(self.tfstate & #TFSTATE_AIMING)) // Not aiming with the sniper rifle
		return;

	if (self.airstrike_time > time) // Not allowed right now
		return;

	if (!self.airstrike_ready) // Timer didn't hit yet
	{
		local float rnum;
		local string tstr;
		local entity te;
		
		rnum = random();

		if (rnum < 0.25)
			sprint(self,#PRINT_HIGH, "Airforceç Aerial support is not ready!");
		else if (rnum < 0.5)
			sprint(self,#PRINT_HIGH, "Airforceç Bird is not available yet!");
		else if (rnum < 0.75)
			sprint(self,#PRINT_HIGH, "Airforceç Falcons are too far away still!");
		else
			sprint(self,#PRINT_HIGH, "Airforceç Wings are still not deployed!");

		#ifdef AIRSTRIKE_DISPLAY_TIMELEFT
		te = GetAirstrikeTimer(self);
		if (te)
		{
			tstr = GetRemainingTimeForAirstrike(te.nextthink);
			sprint(self,#PRINT_HIGH,"\n          Next bombing raid in ",tstr);
		}		
		#endif

		sprint(self,#PRINT_HIGH,"\n");

		self.airstrike_time = time + 2;
		return;
	}	
	
	// Get sniper laser dot
	local entity sight;
	sight = GetLaserSightEnt(self);

	// If not able to get it, just abort
	if (!sight)
		return;

	// Check if valid spot/place for an airstrike laser target and fire up the event if so
	if (!IsValidAirstrikeSpot(sight.origin))
	{
		sprint(self,#PRINT_HIGH,"Airforceç Target not visible from the sky!\n");
		sound(self, #CHAN_AUTO,"weapons/notarget.wav",1,#ATTN_NORM);
		self.airstrike_time = time + 3.2;
	}
	else
	{
		// Go for it!
		SetAirstrikeSpot(sight);
		self.airstrike_time = time + #AIRSTRIKE_COMEBACK;//24; // WARNING: Must be greater than all the event phase delays sum, or shit breaks!

		// Notify teammates
		teamprefixsprint(self.team_no,self);
		teamsprint6(self,self.netname," has commanded an airstrike upon the area!\n","","","","");
	}
};

//=====================================================================
// Gets the sniper rifle laser dot entity for player, if any

entity(entity player) GetLaserSightEnt =
{
	local entity te;
	te = world;

	te = find(world, classname, "timer");
	
	while (te)
	{
		if (te.owner == player)
		if (te.netname == "sniperdot")
			return te;

		te = find(te, classname, "timer");
	}

	return world;
};

//=========================================================================================
// Returns TRUE if spot is valid and is visible from sky (WARNING: using player as self)

float(vector spot) IsValidAirstrikeSpot =
{
	local vector org;

	// First do a traceline to hit test bounding box entities and moving edicts
	makevectors(self.v_angle);

	// this code is mirrored from sniper laser sight update routine
	org = self.origin + v_forward*10;
	org_z = self.absmin_z + self.size_z * 0.7;

	// Do the traceline checking for ents too
    traceline (org, org + v_forward*9192, #TL_ANY_SOLID, self);

	// Did it hit a non-BSP or moving ent?
	if (trace_ent != world)
		return #FALSE; // Yeah, so failure

	// Check if spot is in the sky (thanks to Doc for pointing this out)
	if (pointcontents(spot) == #CONTENT_SKY)
		return #FALSE; // Yeah, so invalid

	// Do a traceline up from the spot to check for open area above it
	traceline(spot, spot + '0 0 8192', #TL_BSP_ONLY, world);

	// Hits sky on its vertical?
    if (pointcontents(trace_endpos) == #CONTENT_SKY)
        return #TRUE; // Ok, spot is fine
  
    return #FALSE; // failure
};

//==========================================================================
// Sets the laser and starts the airstrike (WARNING: self is the player)

void(entity sight) SetAirstrikeSpot =
{
	local entity newsight;

	newsight = spawn();
	newsight.owner = self;
	newsight.classname = "airstrike_spot";
	#ifdef ORIENTED_SIGHTS
	newsight.mdl = "progs/colsight2.spr";
	#else
	newsight.mdl = "progs/colsight.spr";
	#endif
	newsight.takedamage = #DAMAGE_NO;
	newsight.movetype = #MOVETYPE_NONE;
	newsight.solid = #SOLID_NOT;
	newsight.frame = 2;
	newsight.effects = #EF_BRIGHTLIGHT;
	setmodel(newsight,newsight.mdl);
	setorigin(newsight,sight.origin);//spot);

	#ifdef ORIENTED_SIGHTS
	newsight.angles = sight.angles;
	#endif

	newsight.nextthink = time + #AIRSTRIKE_TIME_FIRST;
	newsight.think = AirstrikeDot_think;

	newsight.has_sentry = 0; // starting step

	sound(self,#CHAN_AUTO,"weapons/radioair.wav",1,#ATTN_NORM);

	sprint(self,#PRINT_HIGH,"Airforceç Target ·ÈÓÙÂ‰!\n");
};

//================================================================================
// Reports damage done by the airstrike

void() Airstrike_dmgReport =
{
	if (self.owner.classname != "player" || !self.owner.is_connected)
	{
		dremove(self);
		return;
	}

	local float tf;
	local string ts;

	if (self.dmg < 0)
	{
		sprint(self.owner, #PRINT_HIGH, "Your airstrike accomplished a ÁÔ·Ï!\n");

		if (self.dmg == #TRD_NEGATIVE_NODMG_BUTGOAL)
		{
			dremove(self);
			return;
		}
		else
		{
			self.dmg = fabs(self.dmg);
			tf = self.dmg / #MAX_AIRSTRIKE_REPORTDMG;
		}
	}
	else
		tf = self.dmg / #MAX_AIRSTRIKE_REPORTDMG;

	ts = ftos(floor(self.dmg));
	if (tf == 0)
		ts = "no";

	sprint(self.owner,#PRINT_HIGH,"Your airstrike inflicted ");
	StartEffectColorText(self.owner,#PRINT_HIGH, tf);
	sprint(self.owner,#PRINT_HIGH, ts, " damage");
	EndColoredText(self.owner,#PRINT_HIGH);
	sprint(self.owner,#PRINT_HIGH,"!\n");

	dremove(self);
};

//=========================================================================
// Main think of the airstrike laser dot and all the event overall

void() AirstrikeDot_think =
{
	if (self.has_sentry == 0) // First phase, start bomber sound and bprint incoming message
	{
		sound(self,#CHAN_AUTO + #CHAN_NO_PHS_ADD,"weapons/fighter.wav",1,#ATTN_NONE); // Added phs exclusion, idea from Pulse
		bprint(#PRINT_HIGH,"é…Ó„ÔÌÈÓÁ ¡ÈÚÛÙÚÈÎÂ°é\n");
		self.has_sentry = 1;
		self.nextthink = time + #AIRSTRIKE_TIME_SECOND;
		return;
	}
	else if (self.has_sentry == 1) // Second phase, start missile/bomb sound
	{
		sound(self,#CHAN_AUTO + #CHAN_NO_PHS_ADD,"weapons/airstrik.wav",1,#ATTN_NONE); // Added phs exclusion, idea from Pulse
		self.has_sentry = 2;
		self.nextthink = time + #AIRSTRIKE_TIME_THIRD;
		return;		
	}
	else if (self.has_sentry == 2) // Third phase, do the actual explosion effect and perform radius damage
	{
		self.has_sentry = 3;
		self.nextthink = time + #AIRSTRIKE_TIME_FOURTH;

		AirstrikeExplosion(self.origin); // Encapsulated

		// Make the dot disappear and reset effects on it
		self.modelindex = modelindex_null;
		self.effects = 0;

		local float damage;

		// Set death message, and perform a det-like-triggering radius damage explosion
		deathmsg = #DMSG_AIRSTRIKE;
		damage = T_RadiusDamageEx(self, self.owner, #AIRSTRIKE_DMG, world, #TF_TD_NOCURSE, #TF_TD_EXPLOSION, #TRD_DETGOALS | #TRD_SETOFFMINES | #TRD_COOLPUSH | #TRD_RECORD_DMG | #TRD_NEG_ONGOALS);

		// Spawn the damage report entity
		newmis = spawn();
		newmis.owner = self.owner;
		newmis.think = Airstrike_dmgReport;
		EntNextRange(newmis, 0.4, 0.8);
		newmis.dmg = damage;

		// Add some random-origin (within the impact zone) flame entities
		local float numsprites;
		local vector zonerange;
		zonerange_x = #AIRSTRIKE_VECMAXZONE;
		zonerange_y = #AIRSTRIKE_VECMAXZONE;
		zonerange_z = 32;
		numsprites = RandomRange(#AIRSTRIKE_MINSPRITES, #AIRSTRIKE_MAXSPRITES);
		numsprites = rint(numsprites);
		//SpawnSprite(numsprites, #SPRITE_AIRBURST, self.origin + '0 0 32', zonerange, #SPRITEMOVE_RNDORG, 0.1, AirstrikeSpriteCallback);
		local entity sprite; // STAL backport: SpawnSprite has no callback arg
		while (numsprites > 0)
		{
			sprite = SpawnSprite(1, #SPRITE_AIRBURST, self.origin + '0 0 32', zonerange, #SPRITEMOVE_RNDORG, 0.1);
			sprite.effects = #EF_DIMLIGHT;
			numsprites = numsprites - 1;
		}

		// Shake people around the explosion
		ShakeEveryone(self.origin);
		return;
	}
	else if (self.has_sentry == 3) // Fourth phase, ending
	{
		// Airstrike event has finished, reset timer, and remove this entity
		self.owner.airstrike_ready = #FALSE;
		SetAirstrikeTimer(self.owner);
		dremove(self);
	}
};

//==========================================================================================================================
// Callback called for every sprite instance on spawn to set special effects

void() AirstrikeSpriteCallback =
{
	self.effects = #EF_DIMLIGHT;
};

//===================================================================
// Removes the player's airstrike event, if any, the dot/spot entity

void(entity player) RemovePendingAirstrike =
{
	local entity te;

	te = find(world, classname, "airstrike_spot");

	while (te)
	{
		if (te.owner == player)
		{
			dremove(te);
			return;
		}

		te = find(te, classname, "airstrike_spot");
	}
};

//==============================================================================
// Returns a formatted string containing the time left for next airstrike

string(float thinktime) GetRemainingTimeForAirstrike =
{
	local float minutes;
	local float seconds;

	local string minutes_str;
	local string seconds_str;
	
	local string result;

	minutes = floor((thinktime - time)/60);
	seconds = floor((thinktime - time) - (minutes*60));

	minutes_str = ftos(minutes);
	seconds_str = ftos(seconds);

	result = strcat("€",minutes_str);
	result = strcat(result,":");
	if (seconds < 10)
		result = strcat(result,"0");
	result = strcat(result,seconds_str);
	result = strcat(result,"›");

	result = colstr(result,#COLSTR_NUMBER);
	result = colstr(result,#COLSTR_RED);

	return result;
};
