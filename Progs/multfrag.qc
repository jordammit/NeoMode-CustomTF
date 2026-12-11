/*=======================================================//
// multfrag.QC - CustomTF 3.2.OfN         - 04/09/2020 - //
// by Sergio Fumaסa Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains functions related to the multi-frag
---------------------------------------------------------//
 I did find the samples inside my fortress dir, don't 
 know if I got them from megaTF or another mod, or several 
 different sources...
=========================================================*/

// STAL: ported from modern prozac 2026-12-10 - only change is that Teammate() takes entities
// GibBot calls commented out. Mini-turret parts won't work until mini-turrets are ported.

// Definitions
#define MULTIF_TIME_TOCHAIN         3 //1.5 // Time to discard any chained kill or flush of entity

// Killing spree thresholds
#define MULTIF_KILLS_OWNED1         7
#define MULTIF_KILLS_OWNED2        14 
#define MULTIF_KILLS_OWNED3        21

// Kind of status'es to be ran on think
#define MULTIF_NOEVENT              0 // Nothing happens
#define MULTIF_DOUBLE               1 // double kill
#define MULTIF_TRIPLE               2 // triple kill
#define MULTIF_MULTIPLE             3 // multiple kill
//#define MULTIF_RAMPAGE              4 // Rampage
//#define MULTIF_GODLIKE              5 // God-like
//#define MULTIF_HOLYSHIT             6 // Holy shit!

// Sound sample items to play on events
#define MULTIF_SOUND_DOUBLE         1
#define MULTIF_SOUND_TRIPLE         2
#define MULTIF_SOUND_MULTIPLE       3
#define MULTIF_SOUND_RAMPAGE        4
#define MULTIF_SOUND_GODLIKE        5
#define MULTIF_SOUND_HOLYSHIT       6

// Type of machine that fragged or has been killed
#define MULTIF_MACHINE_NOMACHINE    0
#define MULTIF_MACHINE_SENTRY       1
#define MULTIF_MACHINE_TESLA        2
#define MULTIF_MACHINE_MINITURRET   3

/*===============================================================================================

EXPLANATION OF HOW THE ENTITY FIELDS ARE USED (thnx? np.. :P)
---------------------------------------------

For player entity:
------------------

.multif_ent - (dedicated field) Points to the player's multifrag entity, if any exists
.material   - Number of consecutive kills without dying for the player

For the multi-frag entity:
--------------------------

.has_sentry     - Number of kills this player has in the chain stack
.ltime          - Last kill time
.has_sensor     - Kind of think to run on main subroutine

================================================================================================*/

#ifdef MULTIFRAG_ENABLED // Standard MultiFrag enabled code follows this:

// Function declarations
void() MultiFrag_think;
void(float kind) PlayMultiFragSample;
void(entity targ, entity attacker, float kindmachine) MachineFrag;
void(entity targ, entity attacker, float kindmachine) MachineKilled;
float(entity thing) IsSentryOrTesla;

//==============================================================================
// Voice precaches

void() MultiFragPrecache =
{
	precache_sound("misc/doublekill.wav");
	precache_sound("misc/tripplekill.wav");
	precache_sound("misc/multikill.wav");
	precache_sound("misc/rampage.wav");
	precache_sound("misc/godlike.wav");
	precache_sound("misc/holyshit.wav");
};

//===============================================================================================
// Called when a kill has been made just after the obit and before th_die() is ran

void(entity targ, entity attacker) MultiFrag_event =
{
	// Skip everything if this is disabled
	if (!multifrag)
		return;
	
	// disallow auto kills by self
	#ifndef MULTIFRAG_TEST
	if (targ == attacker)
		return;
	#endif

	local float testfloat;

	// Get rid of kills by non-players, except for sentries and teslas...
	if (attacker.classname != "player")
	{
		testfloat = IsSentryOrTesla(attacker);

		if (testfloat != #MULTIF_MACHINE_NOMACHINE)
			MachineFrag(targ,attacker,testfloat);
		
		// Not a valid attacker or job done, so return and skip all code
		return;
	}	

	// Also skip non-monster non-player kills, except for sentries and teslas...
	if (targ.classname != "player" && !IsMonster(targ))
	{
		testfloat = IsSentryOrTesla(targ);

		if (testfloat != #MULTIF_MACHINE_NOMACHINE)
			MachineKilled(targ,attacker,testfloat);
		
		// Not a valid target or job done, so return and skip all code
		return;
	}

	#ifndef MULTIFRAG_TEST
	if (Teammate(attacker, targ)) // STAL: Teammate takes entities (modern prozac passes team_no)
		return;
	#endif

	if (attacker.multif_ent) // Existing multifrag entity?
	{
		attacker.multif_ent.has_sensor = attacker.multif_ent.has_sentry;			
		attacker.multif_ent.has_sentry = attacker.multif_ent.has_sentry + 1;
			
		attacker.multif_ent.ltime = time;
		attacker.multif_ent.nextthink = time + #MULTIF_TIME_TOCHAIN;
	}
	else // Multifrag entity not existing...
	{
		attacker.multif_ent = spawn();
		attacker.multif_ent.owner = attacker;

		attacker.multif_ent.has_sentry = 1;
		attacker.multif_ent.ltime = time;
		attacker.multif_ent.has_sensor = #MULTIF_NOEVENT;

		attacker.multif_ent.think = MultiFrag_think;
		attacker.multif_ent.nextthink = time + #MULTIF_TIME_TOCHAIN;
	}

	// Increase our non-time-based counter
	attacker.material = attacker.material + 1;

	// Add maximum spree stats if exceeded
	attacker.pmax_spree = maxvalue(attacker.material, attacker.pmax_spree);

	local string tstr;

	// Check if stopping someone's spree, if target is a player
	if (targ.classname == "player")
	if (targ.material >= #MULTIF_KILLS_OWNED1)
	{
		if (targ.material >= #MULTIF_KILLS_OWNED3)
		{		
			bprint(#PRINT_MEDIUM,attacker.netname, " has stopped ",targ.netname, "'s killing spree! (");
			tstr = ftos(targ.material);
			tstr = colstr(tstr,#COLSTR_NUMBER);
			bprint(#PRINT_MEDIUM,tstr," כיללף)\n");
		}
		else
		{
			bprint(#PRINT_MEDIUM,attacker.netname, " has stopped ",targ.netname, "'s killing spree!\n");
		}

		//GB_E_StoppedSpree(attacker, targ); // GibBot not ported
	}

	if (attacker.material == #MULTIF_KILLS_OWNED1)
	{
		PlayMultiFragSample(#MULTIF_SOUND_RAMPAGE);
		bprint(#PRINT_MEDIUM,attacker.netname, " is on a rampage!\n");
		//GB_E_Spree(attacker); // GibBot not ported
	}
	else if (attacker.material == #MULTIF_KILLS_OWNED2)
	{
		PlayMultiFragSample(#MULTIF_SOUND_GODLIKE);
		bprint(#PRINT_MEDIUM,attacker.netname, " is giving a lesson!\n");
		//GB_E_Spree(attacker); // GibBot not ported
	}
	else if (attacker.material == #MULTIF_KILLS_OWNED3)
	{
		PlayMultiFragSample(#MULTIF_SOUND_HOLYSHIT);
		bprint(#PRINT_MEDIUM,attacker.netname, " couldn't just stop killing!\n");
		//GB_E_Spree(attacker); // GibBot not ported
	}
	else if (attacker.material > #MULTIF_KILLS_OWNED3)
	{
		local float tint, tfloat;

		tfloat = attacker.material / #MULTIF_KILLS_OWNED1;
		tint = floor(attacker.material / #MULTIF_KILLS_OWNED1);

		if (tfloat == tint)
		{			
			tstr = ftos(attacker.material);
			tstr = colstr(tstr,#COLSTR_NUMBER);

			PlayMultiFragSample(#MULTIF_SOUND_HOLYSHIT);
			bprint(#PRINT_MEDIUM, "Jeez! ",attacker.netname, " sure knows how to play! (", tstr, " consecutive כיללף)\n");
			//GB_E_Spree(attacker); // GibBot not ported
		}
	}
};

//=======================================================================================
// Sentry gun or tesla (or miniturret) has fragged someone

void(entity targ, entity attacker, float kindmachine) MachineFrag =
{
	local string mdesc;
	local string tstr;

	mdesc = "sentry gun";
	
	if (kindmachine == #MULTIF_MACHINE_TESLA)
		mdesc = "tesla coil";

	// April 2021
	if (kindmachine == #MULTIF_MACHINE_MINITURRET)
		mdesc = "mini-turret";

	if (targ.classname == "player")
	{
		#ifndef MULTIFRAG_TEST
		if (Teammate(attacker.real_owner, targ)) // STAL: Teammate takes entities (modern prozac passes team_no)
			return;		
		#endif
	}
	else if (IsMonster(targ))
	{
		if (Teammate(attacker.real_owner, targ.real_owner)) // STAL: Teammate takes entities (modern prozac passes team_no)
			return;
	}
	else
		return;

	attacker.material = attacker.material + 1;

	if (attacker.material == #MULTIF_KILLS_OWNED1)
	{
		bprint(#PRINT_MEDIUM, attacker.real_owner.netname,"'s ", mdesc," accomplishes its function\n");
		PlayMultiFragSample(#MULTIF_SOUND_RAMPAGE);
		//GB_E_Spree_Mach(attacker.real_owner, kindmachine, attacker.material); // GibBot not ported
	}
	else if (attacker.material == #MULTIF_KILLS_OWNED2)
	{
		bprint(#PRINT_MEDIUM, attacker.real_owner.netname,"'s ", mdesc," has some frenzy!\n");
		PlayMultiFragSample(#MULTIF_SOUND_RAMPAGE);
		//GB_E_Spree_Mach(attacker.real_owner, kindmachine, attacker.material); // GibBot not ported
	}
	else if (attacker.material == #MULTIF_KILLS_OWNED3)
	{
		bprint(#PRINT_MEDIUM, attacker.real_owner.netname,"'s ", mdesc," is reaching glory!\n");
		PlayMultiFragSample(#MULTIF_SOUND_RAMPAGE);
		//GB_E_Spree_Mach(attacker.real_owner, kindmachine, attacker.material); // GibBot not ported
	}
	else if (attacker.material > #MULTIF_KILLS_OWNED3)
	{
		local float tint, tfloat;

		tfloat = attacker.material / #MULTIF_KILLS_OWNED1;
		tint = floor(attacker.material / #MULTIF_KILLS_OWNED1);

		if (tfloat == tint)
		{			
			tstr = ftos(attacker.material);
			tstr = colstr(tstr,#COLSTR_NUMBER);

			PlayMultiFragSample(#MULTIF_SOUND_HOLYSHIT);
			bprint(#PRINT_MEDIUM, attacker.real_owner.netname, "'s ", mdesc," owns the game! (", tstr, " כיללף)\n");
			//GB_E_Spree_Mach(attacker.real_owner, kindmachine, attacker.material); // GibBot not ported
		}
	}
	
	// If a player and on a spree, report it
	if (targ.classname == "player")
	if (targ.material >= #MULTIF_KILLS_OWNED1)
	{
		if (targ.material >= #MULTIF_KILLS_OWNED3)
		{		
			bprint(#PRINT_MEDIUM,attacker.real_owner.netname, "'s ",mdesc, " has stopped ",targ.netname, "'s killing spree! (");
			tstr = ftos(targ.material);
			tstr = colstr(tstr,#COLSTR_NUMBER);
			bprint(#PRINT_MEDIUM,tstr," כיללף)\n");
		}
		else
		{
			bprint(#PRINT_MEDIUM,attacker.real_owner.netname, "'s ",mdesc, " has stopped ",targ.netname, "'s killing spree!\n");
		}
	}
};

//======================================================================================
// Sentry gun or tesla (or miniturret) has been destroyed

void(entity targ, entity attacker, float kindmachine) MachineKilled =
{
	local string mdesc;
	local string tstr;
	local float ismonster;

	mdesc = "sentry gun";
	
	if (kindmachine == #MULTIF_MACHINE_TESLA)
		mdesc = "tesla coil";

	if (kindmachine == #MULTIF_MACHINE_MINITURRET)
		mdesc = "mini-turret";

	if (attacker.classname == "player")
	{
		if (Teammate(attacker, targ.real_owner)) // Teammate takes entities
			return;		

		ismonster = #FALSE;
	}
	else if (IsMonster(attacker))
	{
		if (Teammate(attacker.real_owner, targ.real_owner)) // Teammate takes entities
			return;

		ismonster = #TRUE;
	}
	else
		return;

	// Check if this machine was on a frenzyness of a killing spree...
	if (targ.material >= #MULTIF_KILLS_OWNED1)
	{		
		if (ismonster) // Monster killed us
		{
			local string monsterdesc;
			monsterdesc = GetMonsterName(attacker);

			if (targ.material >= #MULTIF_KILLS_OWNED3)
			{		
				if (attacker.classname == "monster_dog")
					bprint(#PRINT_MEDIUM, "The ");
				else
					bprint(#PRINT_MEDIUM, attacker.real_owner.netname, "'s ");
				
				bprint(#PRINT_MEDIUM, monsterdesc," ",attacker.netname, " has ended ");
				bprint(#PRINT_MEDIUM,targ.real_owner.netname, "'s ",mdesc, " domination! (");
				tstr = ftos(targ.material);
				tstr = colstr(tstr,#COLSTR_NUMBER);
				bprint(#PRINT_MEDIUM,tstr," כיללף)\n");
			}
			else
			{
				if (attacker.classname == "monster_dog")
					bprint(#PRINT_MEDIUM, "The ");
				else
					bprint(#PRINT_MEDIUM, attacker.real_owner.netname, "'s ");

				bprint(#PRINT_MEDIUM, monsterdesc," ",attacker.netname, " has stopped ");
				bprint(#PRINT_MEDIUM,targ.real_owner.netname, "'s ",mdesc, " rising!\n");
			}
		}
		else // player killed us
		{			
			if (targ.material >= #MULTIF_KILLS_OWNED3)
			{		
				bprint(#PRINT_MEDIUM,attacker.netname, " has ended ",targ.real_owner.netname, "'s ",mdesc, " domination! (");
				tstr = ftos(targ.material);
				tstr = colstr(tstr,#COLSTR_NUMBER);
				bprint(#PRINT_MEDIUM,tstr," כיללף)\n");
				//GB_E_StoppedSpree_Mach(attacker, targ.real_owner, kindmachine, targ.material); // GibBot not ported
			}
			else
			{
				bprint(#PRINT_MEDIUM,attacker.netname, " has stopped ",targ.real_owner.netname, "'s ",mdesc, " rising!\n");
				//GB_E_StoppedSpree_Mach(attacker, targ.real_owner, kindmachine, targ.material); // GibBot not ported
			}
		}
	}	
};

//==============================================================================
// Returns corresponding value if thing is a sentry gun or tesla coil

float(entity thing) IsSentryOrTesla =
{
	if (thing.classname == "building_sentrygun")
		return #MULTIF_MACHINE_SENTRY;
	if (thing.classname == "building_tesla")
		return #MULTIF_MACHINE_TESLA;
	if (thing.classname == "building_miniturret")
		return #MULTIF_MACHINE_MINITURRET;
	
	return #MULTIF_MACHINE_NOMACHINE;
};

//================================================================================================
// Think occuring on stacked or single events

void() MultiFrag_think =
{
	if (self.owner.classname != "player" || !self.owner.is_connected)
	{
		dremove(self);
		return;
	}
	
	if (self.has_sensor == #MULTIF_DOUBLE)
	{		
		PlayMultiFragSample(#MULTIF_SOUND_DOUBLE); // Sound double kill
		bprint(#PRINT_MEDIUM,self.owner.netname," got a double kill!\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}
	else if (self.has_sensor == #MULTIF_TRIPLE)
	{
		PlayMultiFragSample(#MULTIF_SOUND_TRIPLE);	// Sound triple kill
		bprint(#PRINT_MEDIUM,self.owner.netname," got a TRIPLE kill!\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}
	else if (self.has_sensor == #MULTIF_MULTIPLE)
	{		
		PlayMultiFragSample(#MULTIF_SOUND_MULTIPLE); // Sound four kills
		bprint(#PRINT_MEDIUM,self.owner.netname," imposes the FOUR rules of wisdom\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}
	else if (self.has_sensor == #MULTIF_MULTIPLE +1)
	{		
		PlayMultiFragSample(#MULTIF_SOUND_MULTIPLE); // Sound five kills
		bprint(#PRINT_MEDIUM, "Because FIVE is more than enough, right ", self.owner.netname, "?\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}
	else if (self.has_sensor == #MULTIF_MULTIPLE +2)
	{		
		PlayMultiFragSample(#MULTIF_SOUND_MULTIPLE); // Sound six kills
		bprint(#PRINT_MEDIUM,"That's SIX presents from ", self.owner.netname, "!\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}
	else if (self.has_sensor >= #MULTIF_MULTIPLE +3)
	{		
		PlayMultiFragSample(#MULTIF_SOUND_MULTIPLE); // Sound seven kills, or more
		local string tstr;
		tstr = ftos(self.has_sensor);
		tstr = colstr(tstr,#COLSTR_NUMBER);
		bprint(#PRINT_MEDIUM,self.owner.netname," owns, period. (",tstr," םץלפינלו)\n");
		//GB_E_Multiple(self.owner, self.has_sensor); // GibBot not ported
	}

	self.owner.multif_ent = world;
	dremove(self);
};

//==============================================================================================
// Broadcasts the specified kind of sound

void(float kind) PlayMultiFragSample =
{
	if (kind == #MULTIF_SOUND_DOUBLE)
		BroadcastSoundEx("misc/doublekill.wav", 1);
	else if (kind == #MULTIF_SOUND_TRIPLE)
		BroadcastSoundEx("misc/tripplekill.wav", 1);
	else if (kind == #MULTIF_SOUND_MULTIPLE)
		BroadcastSoundEx("misc/multikill.wav", 1);
	else if (kind == #MULTIF_SOUND_RAMPAGE)
		BroadcastSoundEx("misc/rampage.wav", 1);
	else if (kind == #MULTIF_SOUND_GODLIKE)
		BroadcastSoundEx("misc/godlike.wav", 1);
	else if (kind == #MULTIF_SOUND_HOLYSHIT)
		BroadcastSoundEx("misc/holyshit.wav", 1);
};

//=================================================================================================
///////////////////////////////////////////////////////////////////////////////////////////////////

#else // MULTIFRAG_ENABLED not defined code follows:

//=================================================================================================
//=================================================================================================
// Dummie functions so it may compile without complaining if multifrag not enabled...

void() MultiFragPrecache = {};
void(entity targ, entity attacker) MultiFrag_event = {};

// End of dummie functions
//=================================================================================================

#endif
