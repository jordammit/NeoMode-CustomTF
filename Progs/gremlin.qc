/*=======================================================//
// gremlin.QC - CustomTF 3.2.OfN          - 21/08/2020 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 This file contains the Gremlin main or related routines
---------------------------------------------------------//
 I've added this source file header today (August 2020)
 because I consider it a finished working code now. There
 would be some rare bugs still, but the monster is pretty
 decently coded and 100% playable already...
=========================================================*/

/*
==============================================================================

gremlin (from hipnotic mission pack)

Modified by OfteN [cp] on 04/07/2004

Mostly rewritten in 2020 by OfteN [cp]

==============================================================================

Usage of entity fields:
-----------------------

For the gremlin entity:

ORIGINAL FIELD   CURRENT FIELD

.stoleweapon -> .has_fieldgen
.gorging     -> .last_push
.lastvictim  -> .martyr_enemy // <-- Deprecated/unused

.#grem_warned is airstrike_ready, and is used to store low ammo warning flags
.#grem_weapon is the has_fieldgen
.#grem_gorging is last_push
.#grem_healed is has_tesla
.#grem_expanded is has_camera

==============================================================================
*/

// QuakeC fields used to store gremlin weapon mode, if he's gorging and if we already warned of low on ammo
#define grem_weapon   has_fieldgen
#define grem_gorging  last_push
#define grem_warned   airstrike_ready
// QuakeC fields to store gremlin gorge stats 
#define grem_healed   has_tesla
#define grem_expanded has_camera

#define GORGE_HEALS_OVER_MAX_HP		#TRUE
#define GREMLIN_HARD_HP_MAX			#GREMLIN_MAX_HP + 1200

#define GREM_MAXAMMO_SHELLS			100
#define GREM_MAXAMMO_NAILS			240
#define GREM_MAXAMMO_ROCKETS		60
#define GREM_MAXAMMO_CELLS			150

#define GREMLIN_VICTIM_RANGE        1600 // Original was 1200
#define GREMLIN_LIGHTNING_RANGE     1500 // Original is 600
#define GREMLIN_GORGE_RANGE         300

#define GREM_SHOTGUN_DIST           1536 // Original 1024
#define GREM_SSHOTGUN_DIST          1024 // Original 1024

#define GREMLIN_STAND_RATE          0.15 // 0.1 <-- Too fast // My original was 0.2

#define GREMLIN_CHANCE_STEALSUCCESS 0.85 // 1 = always steal, 0 = never, 0.5 will do 50% of the times, which was the original setting
#define GREMLIN_CHANCETO_LOOKANIM   0.25 // Chance for alternate idle stand animation to run (gremlin steers around)
#define GREM_CHANCE_TOGORGE_SEARCH  0.05 // Original = 0.075 // Chance when in stand or walk (every frame on them) to check for corpses to gorge
#define GREM_FLIPDEATH_CHANCE       1 // (1 = always) September was 0.90 // May 2021 was 0.75 // Original = 0.62 // Chance for gremlin to flip jump backwards on death, when it has been shot frontally

// Thresholds to warn if the gremlin gets low on ammo
#define GREM_SHELLS_TOWARN          24
#define GREM_NAILS_TOWARN           46
#define GREM_ROCKETS_TOWARN         14
#define GREM_CELLS_TOWARN           32

// Bitflags set by the low-ammo warnings, and kind of ammo
#define GREM_AMMO_SHELLS            1
#define GREM_AMMO_NAILS             2
#define GREM_AMMO_ROCKETS           4
#define GREM_AMMO_CELLS             8

// Possible kind of voice messages played on owner from gremlins
#define GREMLIN_VOICEKIND_LOWAMMO   1
#define GREMLIN_VOICEKIND_NOAMMO    2

// Initial weaponry loadouts, depending in monster level (heads used on summon)
#define GREMLIN_FULL_SET			#WEAP_SHOTGUN | #WEAP_SUPER_SHOTGUN | #WEAP_NAILGUN | #WEAP_SNG | #WEAP_LIGHTNING | #WEAP_ROCKET_LAUNCHER
#define GREMLIN_75_SET				#WEAP_SHOTGUN | #WEAP_SUPER_SHOTGUN | #WEAP_NAILGUN | #WEAP_SNG | #WEAP_LIGHTNING
#define GREMLIN_50_SET				#WEAP_SHOTGUN | #WEAP_SUPER_SHOTGUN | #WEAP_NAILGUN | #WEAP_SNG
#define GREMLIN_25_SET				#WEAP_SHOTGUN | #WEAP_NAILGUN
#define GREMLIN_0_SET				0 // No weapons at all

// Attack Finished ranges
#define GREM_AF_SHOTGUN_MIN         0.5
#define GREM_AF_SHOTGUN_MAX         0.75

#define GREM_AF_SSHOTGUN_MIN        0.6
#define GREM_AF_SSHOTGUN_MAX        0.8

#define GREM_AF_NAILGUN_MIN         0.5
#define GREM_AF_NAILGUN_MAX         0.65

#define GREM_AF_SNG_MIN             0.5
#define GREM_AF_SNG_MAX             0.75

#define GREM_AF_ROCKET_MIN          0.8
#define GREM_AF_ROCKET_MAX          0.8

#define GREM_AF_LIGHTNING_MIN       0.85
#define GREM_AF_LIGHTNING_MAX       0.85

//===========================================================================================================//

$cd hipwork\models\grem
$origin 0 0 23
$scale 2
$base grembase.asc

$skin grem

$frame stand1.asc stand2.asc stand3.asc stand4.asc stand5.asc stand6.asc
$frame stand7.asc stand8.asc stand9.asc stand10.asc stand11.asc stand12.asc
$frame stand13.asc stand14.asc stand15.asc stand16.asc stand17.asc

$frame walk1.asc walk2.asc walk3.asc walk4.asc walk5.asc walk6.asc
$frame walk7.asc walk8.asc walk9.asc walk10.asc walk11.asc walk12.asc

$frame run1.asc run2.asc run3.asc run4.asc run5.asc run6.asc run7.asc run8.asc
$frame run9.asc run10.asc run11.asc run12.asc run13.asc run14.asc run15.asc

$frame jump1.asc jump2.asc jump3.asc jump4.asc jump5.asc jump6.asc jump7.asc
$frame jump8.asc jump9.asc jump10.asc jump11.asc jump12.asc jump13.asc jump14.asc
$frame jump15.asc jump16.asc

$frame attk1.asc attk2.asc attk3.asc attk4.asc attk5.asc attk6.asc
$frame attk7.asc attk8.asc attk9.asc attk10.asc attk11.asc

$frame maul1.asc maul2.asc maul3.asc maul4.asc maul5.asc maul6.asc
$frame maul7.asc maul8.asc maul9.asc maul10.asc maul11.asc maul12.asc maul13.asc

$frame spawn1.asc spawn2.asc spawn3.asc spawn4.asc spawn5.asc spawn6.asc

$frame look1.asc look2.asc look3.asc look4.asc look5.asc look6.asc look7.asc
$frame look8.asc look9.asc look10.asc

$frame pain1.asc pain2.asc pain3.asc pain4.asc

$frame death1.asc death2.asc death3.asc death4.asc death5.asc death6.asc death7.asc
$frame death8.asc death9.asc death10.asc death11.asc death12.asc

$frame flip1.asc flip2.asc flip3.asc flip4.asc flip5.asc flip6.asc flip7.asc
$frame flip8.asc

$frame lunge1.asc lunge2.asc lunge3.asc lunge4.asc lunge5.asc lunge6.asc lunge7.asc
$frame lunge8.asc lunge9.asc lunge10.asc lunge11.asc

$frame gfire1.asc gfire2.asc gfire3.asc gfire4.asc gfire5.asc gfire6.asc

$frame glook1.asc glook2.asc glook3.asc glook4.asc glook5.asc glook6.asc glook7.asc
$frame glook8.asc glook9.asc glook10.asc glook11.asc glook12.asc glook13.asc
$frame glook14.asc glook15.asc glook16.asc glook17.asc glook18.asc glook19.asc glook20.asc

$frame gpain1.asc gpain2.asc gpain3.asc

$frame grun1.asc grun2.asc grun3.asc grun4.asc grun5.asc grun6.asc grun7.asc
$frame grun8.asc grun9.asc grun10.asc grun11.asc grun12.asc grun13.asc grun14.asc grun15.asc

//============================================================================

void(entity ent) MuzzleFlash;
float(entity e, float amount, float ignore) T_GorgeHeal;
//string(float monstertype) GetMonsterNameByType;
float() GREM_CurrentWeapStatus;

void() gremlin_gwalk1;
void() gremlin_gstand1;
void() gremlin_walk1;
void() gremlin_stand1;

float() UpdateGremStatus;

float(float weap) GREM_IsSelectable;
float(float weap1, float weap2, float weap3, float weap4, float weap5, float weap6, float weap7, float weap8) GREM_Preference;

void(float kindammo) GREM_UsedAmmo;

entity()GremlinFindVictim;
float() GremlinFindTarget;

float(entity player, float itemid, float storechange, float resetstored) StripSpecificItem;
void(entity player, string thesound, float vol) PlayClientSoundEx;
void(entity gremlin, float kindmsg) PlayGremlinVoiceToOwner;

void(float maxdist, float lookchance) GoGorge;
float(entity gremlin, entity player) GREM_BestWeaponToSteal;
void() GREM_Weapon_AttackFinished;
void(entity grem, entity victim, float weapstolen, float ammostolen) GREM_PrintStolenToOwner;
void() GREM_ReportGorgeCorpse;

void() GREM_StartedGorging;
void() GREM_StoppedGorging;

/*
===========
GremlinAttemptWeaponSteal

see if we can steal enemy's weapon
============
*/

void(entity grem) BoundGremlinAmmo;
void() GremlinGrenade;
void() GremlinDropBackpack;

float(float chance) GremlinAttemptWeaponSteal =
{
	local vector delta;
	local entity tempself;
	local float best;
	local entity victim;
	local float amount;

	if (!(self.enemy.flags & #FL_CLIENT))
    {
		return #FALSE;
    }

	delta = (self.enemy.origin - self.origin);

	if (vlen(delta) > 100)
		return #FALSE;
	if (random() > chance)// Modded on April 2021 #GREMLIN_CHANCE_STEALSUCCESS)
		return #FALSE;
	
	// we are within range so lets go for it
	victim = self.enemy;

	best = GREM_BestWeaponToSteal(self,victim);
	
	if (!best)
		return #FALSE;
	
	// give it to our gremlin
	self.weapons_carried = self.weapons_carried | best;
   
	//sound(self.enemy,#CHAN_AUTO,"zombie/z_shot1.wav",1,#ATTN_NORM);
	sound (self, #CHAN_VOICE, "grem/idle.wav", 1, #ATTN_NORM);
   
	if (best == #WEAP_SHOTGUN)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_shells - self.ammo_shells);
		earnedammo = floor(victim.ammo_shells);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;
		
		amount = victim.ammo_shells;
		victim.ammo_shells = victim.ammo_shells - amount;
		self.ammo_shells = self.ammo_shells + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Shotgun!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,14,#TRUE,#FALSE);
    }
	else if (best == #WEAP_SUPER_SHOTGUN)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_shells - self.ammo_shells);
		earnedammo = floor(victim.ammo_shells);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;
		
		amount = victim.ammo_shells;
		victim.ammo_shells = victim.ammo_shells - amount;
		self.ammo_shells = self.ammo_shells + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Super Shotgun!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,10,#TRUE,#FALSE);
    }
	else if (best == #WEAP_NAILGUN)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_nails - self.ammo_nails);
		earnedammo = floor(victim.ammo_nails);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;

		amount = victim.ammo_nails;
		victim.ammo_nails = victim.ammo_nails - amount;
		self.ammo_nails = self.ammo_nails + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Nailgun!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,12,#TRUE,#FALSE);
    }
	else if (best == #WEAP_SNG)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_nails - self.ammo_nails);
		earnedammo = floor(victim.ammo_nails);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;

		amount = victim.ammo_nails;
		victim.ammo_nails = victim.ammo_nails - amount;
		self.ammo_nails = self.ammo_nails + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Super Nailgun!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,8,#TRUE,#FALSE);
	}
	/*else if (best == #IT_GRENADE_LAUNCHER)
	{
		amount = victim.ammo_rockets;
		if (amount > 5)
			amount = 5;
		victim.ammo_rockets = victim.ammo_rockets - amount;
		self.ammo_rockets = self.ammo_rockets + amount;
		///self.items = self.items | #IT_ROCKETS;
		///self.currentammo = self.ammo_rockets;
		sprint (victim,#PRINT_HIGH, "Gremlin stole your Grenade Launcher\n");
	}*/
	else if (best == #WEAP_ROCKET_LAUNCHER)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_rockets - self.ammo_rockets);
		earnedammo = floor(victim.ammo_rockets);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;

		amount = victim.ammo_rockets;
		victim.ammo_rockets = victim.ammo_rockets - amount;
		self.ammo_rockets = self.ammo_rockets + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Rocket Launcher!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,3,#TRUE,#FALSE);
	}
	else if (best == #WEAP_LIGHTNING)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_cells - self.ammo_cells);
		earnedammo = floor(victim.ammo_cells);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;

		amount = victim.ammo_cells;
		victim.ammo_cells = victim.ammo_cells - amount;
		self.ammo_cells = self.ammo_cells + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Lightning Gun!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,6,#TRUE,#FALSE);
    }
   
	else if (best == #WEAP_GRENADE_LAUNCHER) // STAL: CuTF 09 grenade launcher and laser cannon too
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_rockets - self.ammo_rockets);
		earnedammo = floor(victim.ammo_rockets);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;
		amount = victim.ammo_rockets;
		victim.ammo_rockets = victim.ammo_rockets - amount;
		self.ammo_rockets = self.ammo_rockets + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Grenade Launcher!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,5,#TRUE,#FALSE);
	}
	else if (best == #WEAP_LASERCANNON)
	{
		local float earnedammo, allowedinc;
		allowedinc = floor(self.maxammo_cells - self.ammo_cells);
		earnedammo = floor(victim.ammo_cells);
		if (earnedammo > allowedinc)
			earnedammo = allowedinc;
		amount = victim.ammo_cells;
		victim.ammo_cells = victim.ammo_cells - amount;
		self.ammo_cells = self.ammo_cells + amount;
		sprint (victim,#PRINT_HIGH, "The gremlin has stolen your Laser Cannon!\n");
		GREM_PrintStolenToOwner(self,victim,best,earnedammo);
		StripSpecificItem(victim,19,#TRUE,#FALSE);
	}
	/*else if (best == #IT_LASER_CANNON)
    {
		amount = victim.ammo_cells;
		if (amount > 40)
			amount = 40;
		victim.ammo_cells = victim.ammo_cells - amount;
		self.ammo_cells = self.ammo_cells + amount;
		self.items = self.items | #IT_CELLS;
		self.currentammo = self.ammo_cells;
		sprint (victim, "Gremlin stole your Laser Cannon\n");
	}*/
	/*else if (best == #IT_PROXIMITY_GUN)
    {
		amount = victim.ammo_rockets;
		if (amount > 5)
			amount = 5;
		victim.ammo_rockets = victim.ammo_rockets - amount;
		self.ammo_rockets = self.ammo_rockets + amount;
		self.items = self.items | #IT_ROCKETS;
		self.currentammo = self.ammo_rockets;
		sprint (victim, "Gremlin stole your Proximity Gun\n");
    }*/

	BoundGremlinAmmo(self);

	tempself = self;
	self = victim;
    
	self.current_weapon = W_BestWeapon ();
	W_SetCurrentAmmo (); // STAL backport: no ResetMyReloadTimer or W_SetCurrentWeaponModel here

	UpdateWeaponItems();
	self = tempself;

	// tag the gremlin as having stolen a weapon
	UpdateGremStatus();
	
	return #TRUE;
};
//============================================================================

/*
===========
GremlinFindTarget

gremlin is currently not attacking anything, so try to find a target
============
*/
float() GremlinFindTarget =
{
	local entity   head;
	local float    result;

	if (self.#grem_weapon)
    {
		head = GremlinFindVictim();
		
		if (head != world)
        {
			self.enemy = head;
			FoundTarget();
			// Commented out in February 2021, why this --> self.attack_finished = time;
			self.search_time = time + 2.0;
			return #TRUE;
		}
    }

	result = FindTarget();
	self.search_time = time + 2.0;
	return result;
};

//============================================================================
/*
=============
gremlin_walk

The monster is walking it's beat
=============
*/
void(float dist) gremlin_walk =
{
	// Update Animations according to current weaponry and ammo
	if (UpdateGremStatus()) // Did it change status? if so update animation...
	{
		self.think = gremlin_main_walk; // this think will route to appropiate walk routine
		self.nextthink = time;
		return;
	}

	// Normal code follows
	movedist = dist;

	if (!AI_Check_Contents(self))
		return;

	// check for noticing a player
	if (GremlinFindTarget ())
		return;

	GoGorge(#GREMLIN_GORGE_RANGE,#GREM_CHANCE_TOGORGE_SEARCH);

	movetogoal (dist);

	//walkmove(0,0); // TOCHECK: Does this cause any problem? in any case it is not needed as movetogoal links the edict i think
};

//============================================================================

/*
=============
gremlin_stand

The monster is staying in one place for a while, with slight angle turns
=============
*/
void() gremlin_stand =
{
	// Update Animations according to current weaponry and ammo
	if (UpdateGremStatus()) // Did it change status? if so update animation...
	{
		self.think = gremlin_main_stand; // this think will route to appropiate stand routine
		self.nextthink = time;
		return;
	}
	
	// Normal code follows	
	if (FindTarget ())
		return;

	if (!AI_Check_Contents(self))
        return;

	GoGorge(#GREMLIN_GORGE_RANGE,#GREM_CHANCE_TOGORGE_SEARCH);

	walkmove(0,0);
};

//============================================================================

//void() gremlin_glook1;

/*
=============
gremlin_run

The monster has an enemy and it is trying to kill
=============
*/
void(float dist) gremlin_run =
{
	local float r;

	if (!AI_Check_Contents(self))
		return;

	// Update '.has_fieldgen' (grem_weapon) flag with current weapon capabilities
	UpdateGremStatus();
	
	movedist = dist;

	// Use grunX instead of runX frames if we have an usable weapon
	if (self.#grem_weapon)
		self.frame = self.frame + $grun1.asc - $run1.asc;

	if (self.#grem_gorging) // Gorging
	{
		traceline(self.origin, self.enemy.origin, #TL_BSP_ONLY, self);

		if (trace_fraction != 1.0) // if corpse isn't in sight reset to non-gorging
		{
			self.#grem_gorging = #FALSE;
			GREM_StoppedGorging(); // April 2021
			return;
        }
      
		if (!visible(self.enemy)) // If corpse not visible reset too
		{
			self.#grem_gorging = #FALSE;
			GREM_StoppedGorging(); // April 2021
			return;
        }
		
		r = vlen(self.enemy.origin - self.origin); // Check distance to corpse
		if (r < 130) // Close?
        {
			ai_face(); // Face to enemy, so the corpse to gorge

			if (r < 45) // Close enough for gorging?
			{
				self.th_melee (); // Do the thing
				self.attack_state = #AS_STRAIGHT;
				return;
            }
			else if (walkmove (self.angles_y, dist) == #FALSE) // Try to walk a bit towards it
            {
				self.#grem_gorging = #FALSE; // And go to non-gorging state if failure
				GREM_StoppedGorging(); // April 2021
				return;
            }
			
			// We are still not close enough for gorge action yet
			return; // So return and skip any other code
		}

		// We need to get closer still for the actual gorging
		movetogoal (dist);      // done in C code...
    }
	else // Not gorging
	{
		if (random()>0.97)
        {
			if (GremlinFindTarget())
				return;
		}
      
		ai_run(dist);
		self.nextthink = time + 0.1; // I don't think this is needed...
	}
};

//============================================================================

void()   Gremlin_JumpTouch;
void()   Gremlin_FlipTouch;
void(float side)  Gremlin_Melee;
void(float side)  Gremlin_Gorge;

void()   gremlin_stand1  =[ $stand1.asc, gremlin_stand2  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand2  =[ $stand2.asc, gremlin_stand3  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand3  =[ $stand3.asc, gremlin_stand4  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand4  =[ $stand4.asc, gremlin_stand5  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand5  =[ $stand5.asc, gremlin_stand6  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand6  =[ $stand6.asc, gremlin_stand7  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand7  =[ $stand7.asc, gremlin_stand8  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand8  =[ $stand8.asc, gremlin_stand9  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand9  =[ $stand9.asc, gremlin_stand10 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand10 =[ $stand10.asc,   gremlin_stand11 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand11 =[ $stand11.asc,   gremlin_stand12 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand12 =[ $stand12.asc,   gremlin_stand13 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand13 =[ $stand13.asc,   gremlin_stand14 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand14 =[ $stand14.asc,   gremlin_stand15 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand15 =[ $stand15.asc,   gremlin_stand16 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand16 =[ $stand16.asc,   gremlin_stand17 ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
//void()   gremlin_stand17 =[ $stand17.asc,   gremlin_stand1  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_stand17 =[ $stand17.asc,   gremlin_main_stand  ] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};

void()   gremlin_walk1 =[ $walk1.asc,      gremlin_walk2 ] 
{
	if (random() < 0.1)
		sound (self, #CHAN_VOICE, "grem/idle.wav", 1, #ATTN_IDLE);
	
	gremlin_walk(8);
};
void()   gremlin_walk2 =[ $walk2.asc,      gremlin_walk3 ] {gremlin_walk(8);};
void()   gremlin_walk3 =[ $walk3.asc,      gremlin_walk4 ] {gremlin_walk(8);};
void()   gremlin_walk4 =[ $walk4.asc,      gremlin_walk5 ] {gremlin_walk(8);};
void()   gremlin_walk5 =[ $walk5.asc,      gremlin_walk6 ] {gremlin_walk(8);};
void()   gremlin_walk6 =[ $walk6.asc,      gremlin_walk7 ] {gremlin_walk(8);};
void()   gremlin_walk7 =[ $walk7.asc,      gremlin_walk8 ] {gremlin_walk(8);};
void()   gremlin_walk8 =[ $walk8.asc,      gremlin_walk9 ] {gremlin_walk(8);};
void()   gremlin_walk9 =[ $walk9.asc,      gremlin_walk10 ] {gremlin_walk(8);};
void()   gremlin_walk10 =[ $walk10.asc,      gremlin_walk11 ] {gremlin_walk(8);};
void()   gremlin_walk11 =[ $walk11.asc,      gremlin_walk12 ] {gremlin_walk(8);};
void()   gremlin_walk12 =[ $walk12.asc,      gremlin_walk1 ] {gremlin_walk(8);};

void()   gremlin_run1 =[ $run1.asc,      gremlin_run2 ] 
{
	if (random() < 0.1)
		sound (self, #CHAN_VOICE, "grem/idle.wav", 1, #ATTN_IDLE);

	gremlin_run(0);
};
void()   gremlin_run2 =[ $run2.asc,      gremlin_run3 ] {gremlin_run(12);}; // original 8
void()   gremlin_run3 =[ $run3.asc,      gremlin_run4 ] {gremlin_run(16);}; // original 12
void()   gremlin_run4 =[ $run4.asc,      gremlin_run5 ] {gremlin_run(20);}; // original 16
void()   gremlin_run5 =[ $run5.asc,      gremlin_run6 ] {gremlin_run(20);}; // original 16
void()   gremlin_run6 =[ $run6.asc,      gremlin_run7 ] {gremlin_run(16);}; // original 12
void()   gremlin_run7 =[ $run7.asc,      gremlin_run8 ] {gremlin_run(12);}; // original 8
void()   gremlin_run8 =[ $run8.asc,      gremlin_run9 ] {gremlin_run(0);}; // original 0
void()   gremlin_run9 =[ $run9.asc,      gremlin_run10 ] {gremlin_run(12);}; // original 8
void()   gremlin_run10 =[ $run10.asc,      gremlin_run11 ] {gremlin_run(16);}; // original 12
void()   gremlin_run11 =[ $run11.asc,      gremlin_run12 ] {gremlin_run(20);}; // original 16
void()   gremlin_run12 =[ $run12.asc,      gremlin_run13 ] {gremlin_run(20);}; // original 16
void()   gremlin_run13 =[ $run13.asc,      gremlin_run14 ] {gremlin_run(16);}; // original 12
void()   gremlin_run14 =[ $run14.asc,      gremlin_run15 ] {gremlin_run(12);}; // original 8
void()   gremlin_run15 =[ $run15.asc,      gremlin_run1 ] {gremlin_run(0);}; // original 0

void() gremlin_jumping;

void()   gremlin_jump1   =[ $jump1.asc,     gremlin_jump2   ] {ai_face();};
void()   gremlin_jump2   =[ $jump2.asc,     gremlin_jump3   ] {ai_face();};
void()   gremlin_jump3   =[ $jump3.asc,     gremlin_jump4   ] {ai_face();};
void()   gremlin_jump4   =[ $jump4.asc,     gremlin_jump5   ] {ai_face();};
void()   gremlin_jump5   =[ $jump5.asc,     gremlin_jump6   ]
{
	ai_face();

	if (self.flags & #FL_ONGROUND) // FIXME/TODO: This is ugly and buggy!
    {
		self.touch = Gremlin_JumpTouch;
		makevectors (self.angles);
		self.origin_z = self.origin_z + 1;
		self.velocity = v_forward * 300 + '0 0 300';
		self.flags = self.flags - #FL_ONGROUND;
    }
	else
    {
		//gremlin_run1(); <-- Original code

		self.touch = Gremlin_JumpTouch;
		makevectors (self.angles);
		self.origin_z = self.origin_z + 1;
		self.velocity = v_forward * 300 + '0 0 300';
		self.flags = self.flags - #FL_ONGROUND;
    }
};
void()   gremlin_jump6   =[ $jump6.asc,     gremlin_jump7   ] {AI_Check_Contents(self);}; // October 2020 - Added all the AI_Check_Contents's
void()   gremlin_jump7   =[ $jump7.asc,     gremlin_jump8   ] {AI_Check_Contents(self);};
void()   gremlin_jump8   =[ $jump8.asc,     gremlin_jump9   ] {AI_Check_Contents(self);};
void()   gremlin_jump9   =[ $jump9.asc,     gremlin_jump10   ] {AI_Check_Contents(self);};
void()   gremlin_jump10   =[ $jump10.asc,     gremlin_jump11   ] {AI_Check_Contents(self);};
void()   gremlin_jump11   =[ $jump11.asc,     gremlin_jump1   ]
{
	//ORIGINAL CODE-> self.nextthink = time + 3; // FIXME/TODO: This is ugly and buggy!
	// if three seconds pass, assume gremlin is stuck and jump again

	self.think = gremlin_jumping;
	self.nextthink = time + 0.1;
	self.has_sentry = 0;

	AI_Check_Contents(self);
};

// October 2020
void() gremlin_jumping = [$jump11.asc,  gremlin_jumping] {

	self.has_sentry = self.has_sentry + 1;

	if (self.has_sentry > 30)
	{
		self.think = gremlin_jump1;
	}

	self.nextthink = time + 0.1;

	AI_Check_Contents(self);

};

void()   gremlin_jump12   =[ $jump12.asc,    gremlin_jump13  ] {AI_Check_Contents(self);};
void()   gremlin_jump13   =[ $jump13.asc,    gremlin_jump14  ] {AI_Check_Contents(self);};
void()   gremlin_jump14   =[ $jump14.asc,    gremlin_jump15  ] {AI_Check_Contents(self);};
void()   gremlin_jump15   =[ $jump15.asc,    gremlin_jump16  ] {AI_Check_Contents(self);};
void()   gremlin_jump16   =[ $jump16.asc,    gremlin_run1 ] {AI_Check_Contents(self);};

void()   gremlin_shot1 = [$gfire1.asc, gremlin_shot2   ] 
{
	MuzzleFlash(self);
};
void()   gremlin_shot2 = [$gfire2.asc, gremlin_shot3   ] {};
void()   gremlin_shot3 = [$gfire3.asc, gremlin_shot4   ] {};
void()   gremlin_shot4 = [$gfire4.asc, gremlin_shot5   ] {};
void()   gremlin_shot5 = [$gfire5.asc, gremlin_shot6   ] {};
void()   gremlin_shot6 = [$gfire6.asc, gremlin_run1   ] {};


//============================================================================
void(float ox) Gremlin_FireNailGun;
void(float ox) Gremlin_FireSuperNailGun;

void() gremlin_nail1   =[$gfire1.asc, gremlin_nail2  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail2   =[$gfire1.asc, gremlin_nail3  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail3   =[$gfire1.asc, gremlin_nail4  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail4   =[$gfire1.asc, gremlin_nail5  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail5   =[$gfire1.asc, gremlin_nail6  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail6   =[$gfire1.asc, gremlin_nail7  ]
{
	MuzzleFlash(self);
	if (self.weapon == #WEAP_NAILGUN)
		Gremlin_FireNailGun(4);
	else
		Gremlin_FireSuperNailGun(4);
};
void() gremlin_nail7 = [$gfire1.asc, gremlin_run1   ] {};


void(float ox) Gremlin_FireLaserGun;

void() gremlin_laser1   =[$gfire1.asc, gremlin_laser2  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser2   =[$gfire1.asc, gremlin_laser3  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser3   =[$gfire1.asc, gremlin_laser4  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser4   =[$gfire1.asc, gremlin_laser5  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser5   =[$gfire1.asc, gremlin_laser6  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser6   =[$gfire1.asc, gremlin_laser7  ]
{
	MuzzleFlash(self);
	Gremlin_FireLaserGun(4);
};
void() gremlin_laser7 = [$gfire1.asc, gremlin_run1   ] {};

//============================================================================

void() Gremlin_FireLightningGun;
void() gremlin_light1   =[$gfire1.asc, gremlin_light2  ]
{
	Gremlin_FireLightningGun();
};
void() gremlin_light2 = [$gfire1.asc, gremlin_light3   ]
{
	Gremlin_FireLightningGun();
};
void() gremlin_light3   =[$gfire1.asc, gremlin_light4  ]
{
	Gremlin_FireLightningGun();
};
void() gremlin_light4 = [$gfire1.asc, gremlin_light5   ]
{
	Gremlin_FireLightningGun();
};
void() gremlin_light5 = [$gfire1.asc, gremlin_run1   ] {};

//============================================================================

void()   gremlin_rocket1 = [$gfire1.asc, gremlin_rocket2   ] 
{
	MuzzleFlash(self);
};
void()   gremlin_rocket2 = [$gfire2.asc, gremlin_rocket3   ] {};
void()   gremlin_rocket3 = [$gfire3.asc, gremlin_rocket4   ] {};
void()   gremlin_rocket4 = [$gfire4.asc, gremlin_rocket5   ] {};
void()   gremlin_rocket5 = [$gfire5.asc, gremlin_rocket6   ] {};
void()   gremlin_rocket6 = [$gfire6.asc, gremlin_run1   ] {};

void()   gremlin_lunge1   =[ $lunge1.asc,     gremlin_lunge2   ] {ai_charge(0);};
void()   gremlin_lunge2   =[ $lunge2.asc,     gremlin_lunge3   ] {ai_charge(0);};
void()   gremlin_lunge3   =[ $lunge3.asc,     gremlin_lunge4   ] {ai_charge(0);};
void()   gremlin_lunge4   =[ $lunge4.asc,     gremlin_lunge5   ] {ai_charge(0);};
void()   gremlin_lunge5   =[ $lunge5.asc,     gremlin_lunge6   ] {ai_charge(0);};
void()   gremlin_lunge6   =[ $lunge6.asc,     gremlin_lunge7   ] {ai_charge(0);};
void()   gremlin_lunge7   =[ $lunge7.asc,     gremlin_lunge8   ] {ai_charge(15);};
void()   gremlin_lunge8   =[ $lunge8.asc,     gremlin_lunge9   ] {ai_charge(0);
// Added October 2020
if (self.health <= 0)
	return;

Gremlin_Melee(0);};
void()   gremlin_lunge9   =[ $lunge9.asc,     gremlin_lunge10] {ai_charge(0);};
void()   gremlin_lunge10  =[ $lunge10.asc,    gremlin_lunge11] {ai_charge(0);};
void()   gremlin_lunge11  =[ $lunge11.asc,    gremlin_run1] {ai_charge(0);};

void()   gremlin_claw1   =[ $attk1.asc,     gremlin_claw2   ] {ai_charge(0);};
void()   gremlin_claw2   =[ $attk2.asc,     gremlin_claw3   ] {ai_charge(0);};
void()   gremlin_claw3   =[ $attk3.asc,     gremlin_claw4   ] {ai_charge(0);};
void()   gremlin_claw4   =[ $attk4.asc,     gremlin_claw5   ] {ai_charge(0);};
void()   gremlin_claw5   =[ $attk5.asc,     gremlin_claw6   ] {ai_charge(0);};
void()   gremlin_claw6   =[ $attk6.asc,     gremlin_claw7   ] {ai_charge(0);
// Added October 2020
if (self.health <= 0)
	return;

Gremlin_Melee(200);};
void()   gremlin_claw7   =[ $attk7.asc,     gremlin_claw8   ] {ai_charge(15);};
void()   gremlin_claw8   =[ $attk8.asc,     gremlin_claw9   ] {ai_charge(0);};
void()   gremlin_claw9   =[ $attk9.asc,     gremlin_claw10] {ai_charge(0);};
void()   gremlin_claw10  =[ $attk10.asc,    gremlin_claw11] {ai_charge(0);};
void()   gremlin_claw11  =[ $attk11.asc,    gremlin_run1] {ai_charge(0);};

void()   gremlin_gorge1   =[ $maul1.asc,     gremlin_gorge2] {ai_charge(1);};
void()   gremlin_gorge2   =[ $maul2.asc,     gremlin_gorge3] {ai_charge(1);};
void()   gremlin_gorge3   =[ $maul3.asc,     gremlin_gorge4] {ai_charge(2);};
void()   gremlin_gorge4   =[ $maul4.asc,     gremlin_gorge5] {ai_charge(0);};
void()   gremlin_gorge5   =[ $maul5.asc,     gremlin_gorge6] {ai_charge(0);};
void()   gremlin_gorge6   =[ $maul6.asc,     gremlin_gorge7] {ai_charge(0);
// Added October 2020
if (self.health <= 0)
	return;

Gremlin_Gorge(200);};
void()   gremlin_gorge7   =[ $maul7.asc,     gremlin_gorge8] {ai_charge(0);};
void()   gremlin_gorge8   =[ $maul8.asc,     gremlin_gorge9] {ai_charge(0);
// Added October 2020
if (self.health <= 0)
	return;

Gremlin_Gorge(-200);};
void()   gremlin_gorge9   =[ $maul9.asc,     gremlin_gorge10] {ai_charge(0);};
void()   gremlin_gorge10   =[ $maul10.asc,     gremlin_gorge11] {ai_charge(0);};
void()   gremlin_gorge11   =[ $maul11.asc,     gremlin_gorge12] {ai_charge(0);};
void()   gremlin_gorge12   =[ $maul12.asc,     gremlin_gorge13] {ai_charge(0);};
void()   gremlin_gorge13   =[ $maul13.asc,     gremlin_gorge1] {ai_charge(0);};

/* Commented out in January 2021 - UNUSED?
void()   gremlin_look1   =[ $look1.asc,     gremlin_look2] {self.nextthink = time + 0.2;};
void()   gremlin_look2   =[ $look2.asc,     gremlin_look3] {self.nextthink = time + 0.2;};
void()   gremlin_look3   =[ $look3.asc,     gremlin_look4] {self.nextthink = time + 0.2;};
void()   gremlin_look4   =[ $look4.asc,     gremlin_look5] {self.nextthink = time + 0.2;};
void()   gremlin_look5   =[ $look5.asc,     gremlin_look6] {self.nextthink = time + 0.2;};
void()   gremlin_look6   =[ $look6.asc,     gremlin_look7] {self.nextthink = time + 0.2;};
void()   gremlin_look7   =[ $look7.asc,     gremlin_look8] {self.nextthink = time + 0.2;};
void()   gremlin_look8   =[ $look8.asc,     gremlin_look9] {self.nextthink = time + 0.2;};
void()   gremlin_look9   =[ $look9.asc,     gremlin_run1]
{
	MonsterIdle(self);
};

void()   gremlin_glook1   =[ $glook1.asc,     gremlin_glook2] {};
void()   gremlin_glook2   =[ $glook2.asc,     gremlin_glook3] {};
void()   gremlin_glook3   =[ $glook3.asc,     gremlin_glook4] {};
void()   gremlin_glook4   =[ $glook4.asc,     gremlin_glook5] {};
void()   gremlin_glook5   =[ $glook5.asc,     gremlin_glook6] {};
void()   gremlin_glook6   =[ $glook6.asc,     gremlin_glook7] {};
void()   gremlin_glook7   =[ $glook7.asc,     gremlin_glook8] {};
void()   gremlin_glook8   =[ $glook8.asc,     gremlin_glook9] {};
void()   gremlin_glook9   =[ $glook9.asc,     gremlin_glook10] {};
void()   gremlin_glook10   =[ $glook10.asc,     gremlin_glook11] {};
void()   gremlin_glook11   =[ $glook11.asc,     gremlin_glook12] {};
void()   gremlin_glook12   =[ $glook12.asc,     gremlin_glook13] {};
void()   gremlin_glook13   =[ $glook13.asc,     gremlin_glook14] {};
void()   gremlin_glook14   =[ $glook14.asc,     gremlin_glook15] {};
void()   gremlin_glook15   =[ $glook15.asc,     gremlin_glook16] {};
void()   gremlin_glook16   =[ $glook16.asc,     gremlin_glook17] {};
void()   gremlin_glook17   =[ $glook17.asc,     gremlin_glook18] {};
void()   gremlin_glook18   =[ $glook18.asc,     gremlin_glook19] {};
void()   gremlin_glook19   =[ $glook19.asc,     gremlin_glook20] {};
void()   gremlin_glook20   =[ $glook20.asc,     gremlin_glook20]
{
	MonsterIdle(self);
};
*/

void()   gremlin_pain1   =[ $pain1.asc,     gremlin_pain2   ] {ai_back(4);};
void()   gremlin_pain2   =[ $pain2.asc,     gremlin_pain3   ] {ai_back(4);};
void()   gremlin_pain3   =[ $pain3.asc,     gremlin_pain4   ] {ai_back(2);};
void()   gremlin_pain4   =[ $pain4.asc,     gremlin_run1 ] {};

void()   gremlin_gunpain1   =[ $gpain1.asc,     gremlin_gunpain2   ] {ai_back(4);};
void()   gremlin_gunpain2   =[ $gpain2.asc,     gremlin_gunpain3   ] {ai_back(2);};
void()   gremlin_gunpain3   =[ $gpain3.asc,     gremlin_run1 ] {};

void(entity attacker, float damage) gremlin_pain =
{
	if (self.health <= 0)
		return;		// already dying, don't go into pain frame

	local float r;
	
	if (self.touch == Gremlin_JumpTouch)
		return;

	AI_CheckAttacker(attacker);

	if (self.pain_finished > time)
		return;
    
	self.pain_finished = RandomFutureAdd(1, 2);//time + 1 + random()*2;

	r = random();
	if (r<0.33)
		sound (self, #CHAN_VOICE, "grem/pain1.wav", 1, #ATTN_NORM);
	else if (r<0.66)
		sound (self, #CHAN_VOICE, "grem/pain2.wav", 1, #ATTN_NORM);
	else
		sound (self, #CHAN_VOICE, "grem/pain3.wav", 1, #ATTN_NORM);

	if (self.#grem_weapon)
    	gremlin_gunpain1 ();
    else
    	gremlin_pain1 ();
};

void()   gremlin_spawn1 =[ $spawn1.asc,      gremlin_spawn2 ] {self.nextthink = time + 0.3;
	self.th_pain = SUB_Null;
};
void()   gremlin_spawn2 =[ $spawn2.asc,      gremlin_spawn3 ] {self.nextthink = time + 0.3;};
void()   gremlin_spawn3 =[ $spawn3.asc,      gremlin_spawn4 ] {self.nextthink = time + 0.3;};
void()   gremlin_spawn4 =[ $spawn4.asc,      gremlin_spawn5 ] {self.nextthink = time + 0.3;};
void()   gremlin_spawn5 =[ $spawn5.asc,      gremlin_spawn6 ] {self.nextthink = time + 0.3;};
void()   gremlin_spawn6 =[ $spawn6.asc,      gremlin_run1 ] {
	self.th_pain = gremlin_pain;
};

#define has_died has_mini

void()   gremlin_die1    =[ $death1.asc,    gremlin_die2 ] {
if (!self.#has_died)
	sound (self, #CHAN_VOICE + #NOPHS_ADD_MONSTERDIE, "grem/death.wav", 1, #ATTN_MONSTERDIE);

self.#has_died = #TRUE;
	
};
void()   gremlin_die2    =[ $death2.asc,    gremlin_die3 ] {ai_forward(2);};
void()   gremlin_die3    =[ $death3.asc,    gremlin_die4 ] {ai_forward(1);};
void()   gremlin_die4    =[ $death4.asc,    gremlin_die5 ] {ai_forward(2);};
void()   gremlin_die5    =[ $death5.asc,    gremlin_die6 ] {ai_forward(1);};
void()   gremlin_die6    =[ $death6.asc,    gremlin_die7 ]
{self.solid = #SOLID_NOT;};
void()   gremlin_die7    =[ $death7.asc,    gremlin_die8 ] {ai_forward(2);};
void()   gremlin_die8    =[ $death8.asc,    gremlin_die9 ] {ai_forward(1);};
void()   gremlin_die9    =[ $death9.asc,    gremlin_die10 ] {ai_forward(2);};
void()   gremlin_die10    =[ $death10.asc,    gremlin_die11 ] {ai_forward(1);};
void()   gremlin_die11    =[ $death11.asc,    gremlin_die12 ] {ai_forward(2);};
void()   gremlin_die12    =[ $death12.asc,    gremlin_die12 ] {
    MonsterCorpse();    
};

void() gremlin_gib =
{
	sound (self, #CHAN_VOICE, "player/udeath.wav", 1, #ATTN_NORM);
	ThrowMonsterHead("progs/h_grem.mdl", -35);
	ThrowGib ("progs/gib1.mdl", -35,#TRUE,0,#GIB1_KGS, #FALSE);
	ThrowGib ("progs/gib2.mdl", -35,#TRUE,0,#GIB2_KGS, #FALSE);
	ThrowGib ("progs/gib3.mdl", -35,#TRUE,0,#GIB3_KGS, #FALSE);
	SpawnBloodEx(self.origin,0.66,9);
	dremove(self);
};

void()   gremlin_flip1    =[ $flip1.asc,    gremlin_flip2 ]
{
	ai_face();
	makevectors (self.angles);
	self.origin_z = self.origin_z + 1;
	self.velocity = '0 0 350' - (v_forward * 200);
	
	if (self.flags & #FL_ONGROUND)
		self.flags = self.flags - #FL_ONGROUND;
	

	if (!self.#has_died)
		sound (self, #CHAN_VOICE + #NOPHS_ADD_MONSTERDIE, "grem/death.wav", 1, #ATTN_MONSTERDIE);
	else
	{
		self.frame = $flip8.asc;
		self.solid = #SOLID_NOT;
		MonsterCorpse();
		self.velocity = '0 0 0';
	}
	
	self.#has_died = #TRUE;
};

void()   gremlin_flip2    =[ $flip2.asc,    gremlin_flip3 ] {ai_face();};
void()   gremlin_flip3    =[ $flip3.asc,    gremlin_flip4 ] {};
void()   gremlin_flip4    =[ $flip4.asc,    gremlin_flip5 ] {};
void()   gremlin_flip5    =[ $flip5.asc,    gremlin_flip6 ] {};
void()   gremlin_flip6    =[ $flip6.asc,    gremlin_flip7 ] {self.touch = Gremlin_FlipTouch;};
void()   gremlin_flip7    =[ $flip7.asc,    gremlin_gib ]
{
	self.nextthink = time + 3;
	// if three seconds pass, assume gremlin is stuck and gib him
};

void()   gremlin_flip8    =[ $flip8.asc,    gremlin_flip8 ]
{
	self.solid = #SOLID_NOT;
    MonsterCorpse();
};

//=================================================================

void() gremlin_die = // STAL backport: float() in modern Prozac, CuTF09 th_die is void()
{
	self.effects=0;
    
    if (self.real_owner.classname == "player")
	{
		sprint(self.real_owner,#PRINT_HIGH,"Your gremlin ");
		sprint(self.real_owner,#PRINT_HIGH,self.netname);       
        sprint(self.real_owner,#PRINT_HIGH," is dead.\n");
		//self.real_owner.job_finished = time + 5; // Can't summon streams of demons SB can so
		SetWarlockJobFinished(self.real_owner, time + 5);
        ResetSlotPointer(self.real_owner, self.increase_team1); // STAL backport: no job argument here
	}
   
	local vector   vec;
	local float		dot;

	makevectors (self.angles);
	vec = normalize (damage_attacker.origin - self.origin); // FIXME: This only makes sense for trace attack weapons, may not for rockets or nails and other projectiles
	dot = vec * v_forward;

	// Temporary fix for projectiles, see above ^
	dot = 0; // STAL backport: no is_traceattack here

	#ifdef MONSTERS_GIBBED_EASY
	if (self.health >= #GREMLIN_GIB_BELOWTHIS)
	    self.health = #GREMLIN_GIB_BELOWTHIS - 5;
	#endif

	if (self.weapons_carried) // STAL: CuTF 09 drops its ammo
		GremlinDropBackpack();

	if (self.health < #GREMLIN_GIB_BELOWTHIS)
    {
		sound (self, #CHAN_VOICE + #NOPHS_ADD_MONSTERDIE, "player/udeath.wav", 1, #ATTN_MONSTERDIE);
		ThrowMonsterHead ("progs/h_grem.mdl", self.health);
		ThrowGib ("progs/gib1.mdl", self.health,#TRUE,0,#GIB1_KGS, #FALSE);
		ThrowGib ("progs/gib2.mdl", self.health,#TRUE,0,#GIB2_KGS, #FALSE);
		ThrowGib ("progs/gib3.mdl", self.health,#TRUE,0,#GIB3_KGS, #FALSE);
        SpawnBloodEx(self.origin,0.66,9);

		//GibbedBloodSplash(self, self.health); // no GibbedBloodSplash
        dremove(self);
		return;
	}
   
	// Spawn bubbles if under water/slime
	local float contres;
	contres = pointcontents(self.origin);
	if (contres == #CONTENT_WATER || contres == #CONTENT_SLIME)
		DeathBubbles(5);

	// If shot frontally make it do a funny flip jump backwards when dying...
	if (dot>0.7 && (random() < #GREM_FLIPDEATH_CHANCE) && (self.flags & #FL_ONGROUND))
    {
		MonsterDead();
		gremlin_flip1();
		return;
	}

	// regular death
	MonsterDead();
	gremlin_die1 ();
	return;
};

float() GremlinWeaponAttack;
void() Gremlin_MeleeAttack =
{
	local float num;
	if (self.#grem_gorging) // Gorging
    {
		gremlin_gorge1();
    }
	else // Not gorging
    {
    	num = random();
		if (num<0.3)
        	gremlin_claw1 ();
        else if (num < 0.6)
        	gremlin_lunge1 ();
        else
        	gremlin_claw1 ();        
	}
};

/*
============
GremlinFindVictim

find a victim to shoot at
============
*/
entity() GremlinFindVictim =
{
	local entity head;
	local entity selected;
	
	self.search_time = time + 1.0;

	// look in our immediate vicinity
	if (ceasefire)
		return world;

	selected = world;
	head = findradius(self.origin, #GREMLIN_VICTIM_RANGE); // Was 1000
	while(head != world && selected == world)
	{
		// AUGUST 2020	
		if (visible3(head,self) && self != head)
		{
			#ifdef MAD_MONSTERS

			#ifdef MAD_MONSTERS_BETWEEN_THEM
			if (IsMonster(head)) // Between monsters
				selected = head;

			#else // else BETWEEN_THEM, "normal" Mad monsters follows

			if (head.classname == "player" && head.health > 0)
				selected = head;
			#endif

			#else // Normal standard targetting code follows:

			if (head.classname == "player")
			{
				if (Pharse_Client(head,self,0,0,0,0)) // Could we remove this last 1? ceasefire is checked above!
				{
					selected = head;
				}
			}
			else if (IsMonster(head))
			{
				if (!Teammate(head.real_owner, self.real_owner))
				{
					selected = head;
				}
			}
			#ifndef CAMLOOK_DISABLED
			// April 2022
			else if (IsEnemyDummie(head,self))
			{
				selected = head;
			}
			// September 2020
			//else if (head.classname == "cam_dummie")
			//{
			//	if (!Teammate(head.real_owner, self.real_owner))
			//	{
			//		selected = head;
			//	}
			//}
			// END September 2020
			#endif // CAMLOOK

			#endif // else MAD_MONSTERS - End of standard targetting code
		}

		head = head.chain;
	}
	
	return selected;
};

/*
============
Gremlin_FireRocket

fire a rocket
============
*/
void() Gremlin_FireRocket =
{
	local	entity missile;
	local vector dir, lead_dir, final_dir; // October 2023 lead_dir and final_dir

	self.currentammo = self.ammo_rockets = self.ammo_rockets - 1;
	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/sgun1.wav", 1, #ATTN_NORM);

	missile = spawn ();
	missile.owner = self;
	missile.movetype = #MOVETYPE_FLYMISSILE;
	missile.solid = #SOLID_BBOX;
	missile.classname = "rocket"; // was "missile"

	// set missile speed
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	if (random() > self.#monster_level) // RANDOMNESS not a weakness in this case?
		dir = dir + crandom()* 0.02 * v_right + crandom()* 0.02 *v_up;
		
	// October 2023 lead shot
	dir = normalize(dir);
	lead_dir = LeadShot(self.origin, self.enemy.origin, self.enemy.velocity, #ROCKET_SPEED);
	final_dir = InterpolateDirs(dir, lead_dir, random());
	// End October 2023

	missile.velocity = final_dir;//normalize(final_dir);//dir);
	missile.velocity = missile.velocity * #ROCKET_SPEED; // Original -> 1000;
	missile.angles = vectoangles(missile.velocity);

	missile.touch = T_MissileTouch;

	// set missile duration
	missile.nextthink = time + 5;
	missile.think = SUB_Remove;

	missile.weapon = #DMSG_ROCKETL;

	setmodel (missile, "progs/missile.mdl");
	setsize (missile, '0 0 0', '0 0 0');
	setorigin (missile, self.origin + v_forward*8 + '0 0 16');
};

/*
============
Gremlin_FireNailGun

fire a nailgun
============
*/
void(float ox) Gremlin_FireNailGun =
{
	local vector dir, lead_dir, final_dir; // October 2023 lead_dir and final_dir;

	if (self.ammo_nails <= 0)
	{
		self.attack_state = 0;
		gremlin_run1();
		return;
	}

	self.currentammo = self.ammo_nails = self.ammo_nails - 1;
	
	GREM_UsedAmmo(#GREM_AMMO_NAILS);

	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/rocket1i.wav", 1, #ATTN_NORM);
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	if (random() > self.#monster_level)
		dir = dir + crandom()* 0.01 * v_right + crandom()* 0.01 *v_up;
	
	// October 2023 lead shot
	dir = normalize(dir);
	lead_dir = LeadShot(self.origin, self.enemy.origin, self.enemy.velocity, #NAIL_SPEED);
	final_dir = InterpolateDirs(dir, lead_dir, random());
	// End Octobed 2023


	//dir = normalize(dir); commented out in October 2023
	launch_spike (self.origin + '0 0 16', final_dir);//dir);
};

/*
============
Gremlin_FireSuperNailGun

fire a nailgun
============
*/
void(float ox) Gremlin_FireSuperNailGun =
{
	local vector dir, lead_dir, final_dir; // October 2023 lead_dir and final_dir;;

	if (self.ammo_nails <= 1)
	{
		self.attack_state = 0;
		gremlin_run1();
		return;
	}

	self.currentammo = self.ammo_nails = self.ammo_nails - 2;

	GREM_UsedAmmo(#GREM_AMMO_NAILS);
	
	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/spike2.wav", 1, #ATTN_NORM);
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	if (random() > self.#monster_level)
		dir = dir + crandom()* 0.01 * v_right + crandom()* 0.01 *v_up;
	
	// October 2023 lead shot
	dir = normalize(dir);
	lead_dir = LeadShot(self.origin, self.enemy.origin, self.enemy.velocity, #NAIL_SPEED);
	final_dir = InterpolateDirs(dir, lead_dir, random());
	// End Octobed 2023

	//dir = normalize(dir); commented out in October 2023
	launch_spike (self.origin + '0 0 16', final_dir);//dir);

	newmis.touch = superspike_touch;
	newmis.weapon = #DMSG_SNG;
	setmodel (newmis, "progs/s_spike.mdl");
	setsize (newmis, #VEC_ORIGIN, #VEC_ORIGIN);
};

/*
============
Gremlin_FireLaserGun

fire a laser cannon
============
*/
// STAL: CuTF 09's grenade and death backpack
void() GremlinGrenade =
{
	  local vector dir;

	self.currentammo = self.ammo_rockets = self.ammo_rockets - 1;
	sound (self, #CHAN_WEAPON, "weapons/grenade.wav", 1, #ATTN_NORM);
	newmis = spawn ();
	newmis.owner = self;
	newmis.movetype = #MOVETYPE_BOUNCE;
	newmis.solid = #SOLID_BBOX;

	newmis.weapon = #DMSG_GRENADEL;
	newmis.classname = "grenade";
	newmis.touch = GrenadeTouch;
	newmis.nextthink = time + 2.5;

	  dir = normalize(self.enemy.origin - self.origin);
	  self.v_angle = vectoangles(dir);
	  makevectors(self.v_angle);
	  dir = normalize(dir);

	// set newmis speed
	makevectors (self.v_angle);
	  newmis.velocity = dir * 600;
	newmis.velocity_z = 200;

	newmis.avelocity = '300 300 300';
	newmis.angles = vectoangles(newmis.velocity);

	newmis.think = GrenadeExplode;
	setmodel (newmis, "progs/grenade2.mdl");
	setsize (newmis, '0 0 0', '0 0 0');
	setorigin (newmis, self.origin);
};

void() GremlinDropBackpack =
{
	local entity	item;

	item = spawn();
	item.origin = self.origin - '0 0 24';

   self.items = self.items - ( self.items & (#IT_SHELLS | #IT_NAILS | #IT_ROCKETS | #IT_CELLS ) );
   item.items = self.items;

   if (item.items & #IT_AXE)
		item.netname = "Axe";
   else if (item.items & #WEAP_SHOTGUN)
		item.netname = "Shotgun";
   else if (item.items & #WEAP_SUPER_SHOTGUN)
		item.netname = "Double-barrelled Shotgun";
   else if (item.items & #WEAP_NAILGUN)
		item.netname = "Nailgun";
   else if (item.items & #WEAP_SNG)
		item.netname = "Super Nailgun";
   else if (item.items & #WEAP_GRENADE_LAUNCHER)
		item.netname = "Grenade Launcher";
   else if (item.items & #WEAP_ROCKET_LAUNCHER)
		item.netname = "Rocket Launcher";
   else if (item.items & #WEAP_LIGHTNING)
		item.netname = "Thunderbolt";
   /*else if (item.items & #IT_LASER_CANNON)
	  item.netname = "Laser Cannon";
   else if (item.items & #IT_PROXIMITY_GUN)
	  item.netname = "Proximity Gun";
   else if (item.items & #IT_MJOLNIR)
	  item.netname = "Mjolnir";*/
   else
		item.netname = "";

   item.ammo_shells = self.ammo_shells;
	item.ammo_nails = self.ammo_nails;
	item.ammo_rockets = self.ammo_rockets;
	item.ammo_cells = self.ammo_cells;
   if (item.ammo_shells < 0) item.ammo_shells = 0;
   if (item.ammo_nails < 0) item.ammo_nails = 0;
   if (item.ammo_rockets < 0) item.ammo_rockets = 0;
   if (item.ammo_cells < 0) item.ammo_cells = 0;

	item.velocity_z = 300;
	item.velocity_x = -100 + (random() * 200);
	item.velocity_y = -100 + (random() * 200);

	item.flags = #FL_ITEM;
	item.solid = #SOLID_TRIGGER;
	item.movetype = #MOVETYPE_TOSS;
	setmodel (item, "progs/backpack.mdl");
	setsize (item, '-16 -16 0', '16 16 56');
	item.touch = BackpackTouch;

	item.nextthink = time + 120;	// remove after 2 minutes
	item.think = SUB_Remove;
};

void(float ox) Gremlin_FireLaserGun =
{
	local vector dir;

	self.currentammo = self.ammo_cells = self.ammo_cells - 1;
	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/rocket1i.wav", 1, #ATTN_NORM);
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	if (random() > self.#monster_level)
		dir = dir + crandom()* 0.1 * v_right + crandom()* 0.1 *v_up;
	
	dir = normalize(dir);
	HIP_LaunchLaser(self.origin + '0 0 16', dir, 0);
};

/*
============
Gremlin_FireShotGun

fire a shotgun
============
*/
void() Gremlin_FireShotGun =
{
	local vector dir;

	self.currentammo = self.ammo_shells = self.ammo_shells - 1;
	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/guncock.wav", 1, #ATTN_NORM);
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	//dir = dir + crandom()* 0.1 *v_right + crandom()* 0.1 *v_up;
	if (random() > self.#monster_level)
		dir = dir + crandom()* 0.01 *v_right + crandom()* 0.01 *v_up;
	
	dir = normalize(dir);
	self.v_angle = vectoangles(dir);
	deathmsg = #DMSG_SHOTGUN;
	FireBullets (7, dir, '0.04 0.04 0',#GREM_SHOTGUN_DIST); // Original was 1024 and 6 bullets
};

/*
============
Gremlin_FireSuperShotGun

fire a super shotgun
============
*/
void() Gremlin_FireSuperShotGun =
{
	local vector dir;

	self.currentammo = self.ammo_shells = self.ammo_shells - 2;
	MuzzleFlash(self);

	sound (self ,#CHAN_WEAPON, "weapons/shotgn2.wav", 1, #ATTN_NORM);
	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	//dir = dir + crandom()* 0.3 *v_right + crandom()* 0.3 *v_up;
	if (random() > self.#monster_level)
		dir = dir + crandom()* 0.05 *v_right + crandom()* 0.05 *v_up;
	
	dir = normalize(dir);
	self.v_angle = vectoangles(dir);
	deathmsg = #DMSG_SSHOTGUN;
	FireBullets (14, dir, '0.14 0.08 0',#GREM_SSHOTGUN_DIST);
};

/*
============
Gremlin_FireLightningGun

fire lightning gun
============
*/
void() Gremlin_FireLightningGun =
{
	local	vector	org, dir;
	local float cells;

	if (self.ammo_cells <= 0) // was 1, August 2020
	{
		self.attack_state = 0;
		gremlin_run1();
		return;
	}
	
	// explode if under water
	if (self.watertype <= #CONTENT_WATER)
	{
		cells = self.ammo_cells;
		self.ammo_cells = 0;
		T_RadiusDamage (self, self, 35*cells, world);
		return;
	}

	MuzzleFlash(self);

	ai_face ();

	self.currentammo = self.ammo_cells = self.ammo_cells - 1;
	
	GREM_UsedAmmo(#GREM_AMMO_CELLS);

	org = self.origin + '0 0 16';

	dir = normalize(self.enemy.origin - self.origin);
	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);
	
	if (random() > self.#monster_level) // Randomness depends on level 0.0 to 1.0
		dir = dir + crandom()* 0.025 *v_right + crandom()* 0.025 *v_up;
	
	dir = normalize(dir);

	// ORIGINAL CODE before January 2021 --> traceline (org, self.origin + dir*#GREMLIN_LIGHTNING_RANGE, #TL_BSP_ONLY, self);

	// Added 2021 January - Make it blocked by force fields
	// OfN - Check for force field
    traceline (org, self.origin + dir*#GREMLIN_LIGHTNING_RANGE, #TL_ANY_SOLID, self);

    if (trace_ent.classname == "force_field")
    {
        FieldEvent(trace_ent,trace_endpos,trace_ent);

		/*
        WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
        WriteByte (#MSG_BROADCAST, #TE_LIGHTNING1);
        WriteEntity (#MSG_BROADCAST, self);
        WriteCoord (#MSG_BROADCAST, org_x);
        WriteCoord (#MSG_BROADCAST, org_y);
        WriteCoord (#MSG_BROADCAST, org_z);
        WriteCoord (#MSG_BROADCAST, trace_endpos_x);
        WriteCoord (#MSG_BROADCAST, trace_endpos_y);
        WriteCoord (#MSG_BROADCAST, trace_endpos_z);
        multicast (org, #MULTICAST_PHS);*/
		StdLightning(self, org, trace_endpos, 1);
        return;
    }

	traceline (org, self.origin + dir*#GREMLIN_LIGHTNING_RANGE, #TL_BSP_ONLY, self);
    //_------------------------------------_// END JANUARY 2021

	/*WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
	WriteByte (#MSG_BROADCAST, #TE_LIGHTNING2);
	WriteEntity (#MSG_BROADCAST, self);
	WriteCoord (#MSG_BROADCAST, org_x);
	WriteCoord (#MSG_BROADCAST, org_y);
	WriteCoord (#MSG_BROADCAST, org_z);
	WriteCoord (#MSG_BROADCAST, trace_endpos_x);
	WriteCoord (#MSG_BROADCAST, trace_endpos_y);
	WriteCoord (#MSG_BROADCAST, trace_endpos_z);
    multicast (org, #MULTICAST_PHS);*/
	StdLightning(self, org, trace_endpos, 2);

	deathmsg = #DMSG_LIGHTNING;
	//LightningDamage (org, trace_endpos+(dir*4), self, 30); ORIGINAL CODE
	LightningDamage (org, trace_endpos, self, 30);
};

/*
============
GremlinWeaponAttack

attack with a weapon
============
*/
void()   gremlin_shot1;
void()   gremlin_nail1;
void()   gremlin_light1;
void()   gremlin_rocket1;

float(float dist) GREM_GetBestWeaponForCurrentState;

float() GremlinWeaponAttack =
{
	local float dist;
	dist = vlen(self.origin - self.enemy.origin);

	self.weapon = GREM_GetBestWeaponForCurrentState(dist);

	if (self.weapon == 0) // No weapon applicable or enough ammo for any of them...
		return #FALSE;
	
	self.show_hostile = time + 1; // wake monsters up

    MonsterAuraPower();

	if (self.weapon == #WEAP_SHOTGUN)
    {
		gremlin_shot1 ();
		Gremlin_FireShotGun();
		GREM_UsedAmmo(#GREM_AMMO_SHELLS);
    }
	else if (self.weapon == #WEAP_SUPER_SHOTGUN)
    {
		gremlin_shot1 ();
		Gremlin_FireSuperShotGun();
		GREM_UsedAmmo(#GREM_AMMO_SHELLS);
    }
	else if (self.weapon == #WEAP_NAILGUN)
    {
		gremlin_nail3 ();		
    }
	else if (self.weapon == #WEAP_SNG)
    {
		gremlin_nail3 ();
    }
	/*else if (self.weapon == #IT_GRENADE_LAUNCHER)
      {
      gremlin_rocket1();
      OgreFireGrenade();
      self.currentammo = self.ammo_rockets = self.ammo_rockets - 1;
      Attack_Finished(1);
      }*/
	else if (self.weapon == #WEAP_ROCKET_LAUNCHER)
    {
		gremlin_rocket1();
		Gremlin_FireRocket();
		GREM_UsedAmmo(#GREM_AMMO_ROCKETS);
    }
	else if (self.weapon == #WEAP_LIGHTNING)
    {
		gremlin_light1();
		sound (self, #CHAN_AUTO, "weapons/lstart.wav", 1, #ATTN_NORM);		
    }
	else if (self.weapon == #WEAP_GRENADE_LAUNCHER) // STAL: two extras, as CuTF 09 fired them
	{
		gremlin_rocket1();
		GremlinGrenade();
		GREM_UsedAmmo(#GREM_AMMO_ROCKETS);
	}
	else if (self.weapon == #WEAP_LASERCANNON)
	{
		gremlin_laser3();
		GREM_UsedAmmo(#GREM_AMMO_CELLS);
	}
	/*else if (self.weapon == IT_LASER_CANNON)
      {
      gremlin_laser3();
      Attack_Finished(1);
      }
   else if (self.weapon == IT_PROXIMITY_GUN)
      {
      gremlin_rocket1();
      GremlinFireProximityGrenade();
      Attack_Finished(1);
      }*/

	GREM_Weapon_AttackFinished();

	return #TRUE;
};

void() Gremlin_MissileAttack =
{
	if (GremlinWeaponAttack())
		return;
			
	if (self.flags & #FL_ONGROUND)
		gremlin_jump1();
};

void() Gremlin_Precache =
{
	#ifdef GREMLIN_COLORED
	precache_model ("progs/gremlint.mdl");
	#else
	precache_model ("progs/grem.mdl");
	#endif
	precache_model ("progs/h_grem.mdl");

	precache_sound ("grem/death.wav");
	precache_sound ("grem/attack.wav");
	precache_sound ("demon/djump.wav");
	precache_sound ("demon/dhit2.wav");
	precache_sound ("grem/pain1.wav");
	precache_sound ("grem/pain2.wav");
	precache_sound ("grem/pain3.wav");
	precache_sound ("grem/idle.wav");
	precache_sound ("grem/sight1.wav");
};

/*QUAKED monster_gremlin (1 0 0) (-32 -32 -24) (32 32 64) Ambush

*/

/*
void() monster_gremlin =
{
   if (deathmatch)
	{
		remove(self);
		return;
	}
   NumGremlins = NumGremlins + 1;
   precache_model ("progs/grem.mdl");
   precache_model ("progs/h_grem.mdl");

   precache_sound ("grem/death.wav");
   precache_sound ("grem/attack.wav");
   precache_sound ("demon/djump.wav");
   precache_sound ("demon/dhit2.wav");
   precache_sound ("grem/pain1.wav");
   precache_sound ("grem/pain2.wav");
   precache_sound ("grem/pain3.wav");
   precache_sound ("grem/idle.wav");
   precache_sound ("grem/sight1.wav");

   self.solid = #SOLID_SLIDEBOX;
	self.movetype = #MOVETYPE_STEP;

   setmodel (self, "progs/grem.mdl");

   setsize (self, #VEC_HULL_MIN, #VEC_HULL_MAX);
   self.health = 100;
   self.max_health = 101;
   self.yaw_speed = 40;

   self.th_stand = gremlin_stand1;
   self.th_walk = gremlin_walk1;
   self.th_run = gremlin_run1;
   self.th_die = gremlin_die;
   self.th_melee = Gremlin_MeleeAttack;     // one of two attacks
   self.th_missile = Gremlin_MissileAttack; // check for random jump or firing of weapon
   self.th_pain = gremlin_pain;

	walkmonster_start();
};
*/

float() GremlinCheckAttack =
{
	local vector	spot1, spot2;
	local entity	targ;
	local float		chance;

	targ = self.enemy;

	if (time < self.attack_finished)
		return #FALSE;

	// see if any entities are in the way of the shot
	spot1 = self.origin;// + self.view_ofs;
	spot2 = targ.origin;// + targ.view_ofs;

	if ((vlen(spot2 - spot1) <= 90) && (self.#grem_weapon == 0))
    {
		self.attack_state = #AS_MELEE;
		return #TRUE;
    }
	
	// missile attack
	chance = 0.03 + self.#grem_weapon;
	
	if (random() < chance)
    {
		self.attack_state = #AS_MISSILE;
		return #TRUE;
    }

	return #FALSE;
};

//===========================================================================

void(float side) Gremlin_Melee =
{
	local	float	ldmg;
	local vector	delta;

	ai_face ();

//   walkmove (self.ideal_yaw, 12);   // allow a little closing

	delta = self.enemy.origin - self.origin;

	if (vlen(delta) > 100)
		return;
	if (!CanDamage (self.enemy, self))
		return;

    deathmsg = 0;

	MonsterAuraPower(); // OfN - Added 2020

	// It steals weapons in the attack also...
	GremlinAttemptWeaponSteal(#GREMLIN_CHANCE_STEALSUCCESS);

    sound (self, #CHAN_WEAPON, "grem/attack.wav", 1, #ATTN_NORM);
	ldmg = RandomAdd(40, 40);//ldmg = 40+40*random();//10 + 5*random();
	//T_Damage (self.enemy, self, self, ldmg);
	TF_T_Damage (self.enemy, self, self, ldmg, #TF_TD_DIRECT, #TF_TD_MELEE); // May 2021

	makevectors (self.angles);
	SpawnMeatSpray (self.origin + v_forward*16, side * v_right);
};

//===============================================================

void(float side) Gremlin_Gorge =
{
	if (self.enemy == world || self.enemy.is_removed)
	{
		self.enemy = world;
		self.#grem_gorging = #FALSE;
		GREM_StoppedGorging(); // April 2021
		MonsterIdle(self);
		return;
	}
	
	local float	ldmg;
	local float	dist;

	dist = vlen(self.enemy.origin - self.origin);

	if (dist > 50 || (self.enemy.classname == "monster_dog" && self.enemy.health > 0))
	{
		self.enemy = world;
		self.#grem_gorging = #FALSE;
		GREM_StoppedGorging(); // April 2021
		MonsterIdle(self);
		return;
	}

    if (random() < 0.5)
        sound (self, #CHAN_WEAPON, "demon/dhit2.wav", 0.75, #ATTN_NORM);
    else
        sound (self, #CHAN_WEAPON, "shambler/smack.wav", 0.75, #ATTN_NORM);

	ldmg = RandomAdd(16, 12);//ldmg = 16+12*random();
	dist = TF_T_Damage(self.enemy, self, self, ldmg,0,#TF_TD_OTHER);

	makevectors (self.angles);
	SpawnMeatSpray (self.origin + v_forward*16, side * v_right);

	ldmg = RandomAdd(10, 24);//ldmg = 10 + 24*random();
    T_GorgeHeal(self,ldmg,#GORGE_HEALS_OVER_MAX_HP);
	/*if (self.health > #GREMLIN_HARD_HP_MAX)
		self.health = #GREMLIN_HARD_HP_MAX;
	if (self.health > self.max_health)
		self.max_health = self.health;
		MOVED TO GORGE_HEAL*/

	local entity targetv;
	targetv = GremlinFindVictim();

	if (targetv)
	{
		self.#grem_gorging = #FALSE;
		GREM_StoppedGorging(); // April 2021
		self.enemy = targetv;
		FoundTarget();
		self.attack_finished = time;
		self.search_time = time + 1.0;
		return;
	}

	if (dist) // dist != 0 (dist == THDIE_GIBBED to be more exact) means corpse has been destroyed
	{
		self.enemy = world;
		self.#grem_gorging = #FALSE;
		GREM_StoppedGorging(); // April 2021
		MonsterIdle(self);
		return;
	}

	// If enemy is invisible model the corpse has been gibbed... so quit gorging
	if (self.enemy.modelindex == modelindex_null)
	{
      	self.enemy = world;
		self.#grem_gorging = #FALSE;
		GREM_StoppedGorging(); // April 2021
		MonsterIdle(self);
	}
};

void() Gremlin_JumpTouch =
{
	local float ldmg;

	if (self.health <= 0)
		return;

	// Check if hit someone or something
	if (other.takedamage)
	{
		ldmg = RandomAdd(60, 40);//ldmg = 60 + 40*random();

		if (other.classname == "player" || IsMonster(other))
		{
			// If jump-touching a player, and current self.enemy, try to steal weapons...
			if (self.enemy == other && other.classname == "player")
				GremlinAttemptWeaponSteal(#GREMLIN_CHANCE_STEALSUCCESS);
			
			deathmsg = #DMSG_GREMLINJUMP;
			//TF_T_Damage(other, self, self, ldmg, 0, 0);
			TF_T_Damage(other, self, self, ldmg, #TF_TD_DIRECT, #TF_TD_MELEE);
		}
		else
		{
			//T_Damage (other, self, self, ldmg);
			TF_T_Damage(other, self, self, ldmg, #TF_TD_DIRECT, #TF_TD_MELEE);
		}
	}

	if (!checkbottom(self))
    {
		if (self.flags & #FL_ONGROUND)
        {
			self.touch = MonsterTouch;
			self.think = gremlin_jump1;
			self.nextthink = time + 0.1;
        }
		
		// October 2020
		/* COMMENTED OUT in May 2021
		if (other == world)
		{
			self.touch = MonsterTouch;
			self.think = gremlin_jump1;
			self.nextthink = time + 0.1;
		}*/
		// End October

		return;	// not on ground yet
    }

    self.touch = MonsterTouch;
	self.think = gremlin_jump12;
	self.nextthink = time + 0.1;
};

void() Gremlin_FlipTouch =
{
	if (!checkbottom(self))
    {
		if (self.flags & #FL_ONGROUND)
        {
            self.touch = MonsterTouch;
			self.think = gremlin_flip1;
			self.nextthink = time + 0.1;
        }
		
		return;	// not on ground yet
    }

    self.touch = MonsterTouch;
	self.think = gremlin_flip8;

	self.nextthink = time + 0.1;
};

//=====================================================
// OfN - Frame stuff added

void()   gremlin_gstand1   =[ $glook1.asc,     gremlin_gstand2] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand2   =[ $glook2.asc,     gremlin_gstand3] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand3   =[ $glook3.asc,     gremlin_gstand4] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand4   =[ $glook4.asc,     gremlin_gstand5] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand5   =[ $glook5.asc,     gremlin_gstand6] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand6   =[ $glook6.asc,     gremlin_gstand7] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand7   =[ $glook7.asc,     gremlin_gstand8] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand8   =[ $glook8.asc,     gremlin_gstand9] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand9   =[ $glook9.asc,     gremlin_gstand10] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand10   =[ $glook10.asc,     gremlin_gstand11] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand11   =[ $glook11.asc,     gremlin_gstand12] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand12   =[ $glook12.asc,     gremlin_gstand13] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand13   =[ $glook13.asc,     gremlin_gstand14] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand14   =[ $glook14.asc,     gremlin_gstand15] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand15   =[ $glook15.asc,     gremlin_gstand16] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand16   =[ $glook16.asc,     gremlin_gstand17] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand17   =[ $glook17.asc,     gremlin_gstand18] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand18   =[ $glook18.asc,     gremlin_gstand19] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand19   =[ $glook19.asc,     gremlin_gstand20] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_gstand20   =[ $glook20.asc,     gremlin_gstand1] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};

void()   gremlin_gwalk1 =[ $grun1.asc,      gremlin_gwalk2 ] {

	if (random() < 0.1)
		sound (self, #CHAN_VOICE, "grem/idle.wav", 1, #ATTN_IDLE);
	
	gremlin_walk(0);
};
void()   gremlin_gwalk2 =[ $grun2.asc,      gremlin_gwalk3 ] {gremlin_walk(8);}; // original 8
void()   gremlin_gwalk3 =[ $grun3.asc,      gremlin_gwalk4 ] {gremlin_walk(12);}; // original 12
void()   gremlin_gwalk4 =[ $grun4.asc,      gremlin_gwalk5 ] {gremlin_walk(16);}; // original 16
void()   gremlin_gwalk5 =[ $grun5.asc,      gremlin_gwalk6 ] {gremlin_walk(16);}; // original 16
void()   gremlin_gwalk6 =[ $grun6.asc,      gremlin_gwalk7 ] {gremlin_walk(12);}; // original 12
void()   gremlin_gwalk7 =[ $grun7.asc,      gremlin_gwalk8 ] {gremlin_walk(8);}; // original 8
void()   gremlin_gwalk8 =[ $grun8.asc,      gremlin_gwalk9 ] {gremlin_walk(0);}; // original 0
void()   gremlin_gwalk9 =[ $grun9.asc,      gremlin_gwalk10 ] {gremlin_walk(8);}; // original 8
void()   gremlin_gwalk10 =[ $grun10.asc,      gremlin_gwalk11 ] {gremlin_walk(12);}; // original 12
void()   gremlin_gwalk11 =[ $grun11.asc,      gremlin_gwalk12 ] {gremlin_walk(16);}; // original 16
void()   gremlin_gwalk12 =[ $grun12.asc,      gremlin_gwalk13 ] {gremlin_walk(16);}; // original 16
void()   gremlin_gwalk13 =[ $grun13.asc,      gremlin_gwalk14 ] {gremlin_walk(12);}; // original 12
void()   gremlin_gwalk14 =[ $grun14.asc,      gremlin_gwalk15 ] {gremlin_walk(8);}; // original 8
void()   gremlin_gwalk15 =[ $grun15.asc,      gremlin_gwalk1 ] {gremlin_walk(0);}; // original 0

//======================================================================//
// January 2021 ALTERNATE STAND FRAMES - Gremlin steers around randomly //
//======================================================================//

void()   gremlin_look1   =[ $look1.asc,     gremlin_look2] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look2   =[ $look2.asc,     gremlin_look3] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look3   =[ $look3.asc,     gremlin_look4] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look4   =[ $look4.asc,     gremlin_look5] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look5   =[ $look5.asc,     gremlin_look6] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look6   =[ $look6.asc,     gremlin_look7] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look7   =[ $look7.asc,     gremlin_look8] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look8   =[ $look8.asc,     gremlin_look9] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look9   =[ $look9.asc,     gremlin_look10] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};
void()   gremlin_look10   =[ $look10.asc,     gremlin_main_stand] {gremlin_stand();self.nextthink = time + #GREMLIN_STAND_RATE;};

//================================================================
// Stand and walk subs to route to correct animations

void() gremlin_main_stand =
{
	if (self.#grem_weapon) // Has usable weapon?
        gremlin_gstand1();
    else
	{
		// We have 2 possible animations, one normal, the other one like a "steer" of the gremlin set to be triggered occasionally randomly
		if (random() > #GREMLIN_CHANCETO_LOOKANIM)
			gremlin_stand1();
		else
			gremlin_look1(); // Alternate "steer" animation
	}
};

void() gremlin_main_walk =
{	
    if (self.#grem_weapon) // Has usable weapon?
        gremlin_gwalk1();
    else
        gremlin_walk1();
};

//===========================================================================
// Returns the best possible weapon to steal from a player

float(entity gremlin, entity player) GREM_BestWeaponToSteal =
{
    // Lightning gun
    if (player.weapons_carried & #WEAP_LIGHTNING && !(gremlin.weapons_carried & #WEAP_LIGHTNING))
        return #WEAP_LIGHTNING;
	// Rocket Launcher
    if (player.weapons_carried & #WEAP_ROCKET_LAUNCHER && !(gremlin.weapons_carried & #WEAP_ROCKET_LAUNCHER))
        return #WEAP_ROCKET_LAUNCHER;
    // Super Shotgun
    if (player.weapons_carried & #WEAP_SUPER_SHOTGUN && !(gremlin.weapons_carried & #WEAP_SUPER_SHOTGUN))
        return #WEAP_SUPER_SHOTGUN;    
    // Shotgun
    if (player.weapons_carried & #WEAP_SHOTGUN && !(gremlin.weapons_carried & #WEAP_SHOTGUN))
        return #WEAP_SHOTGUN;
    // STAL: CuTF09 laser cannon and grenade launcher, before the nailguns
    if (player.weapons_carried & #WEAP_LASERCANNON && !(gremlin.weapons_carried & #WEAP_LASERCANNON))
        return #WEAP_LASERCANNON;
    if (player.weapons_carried & #WEAP_GRENADE_LAUNCHER && !(gremlin.weapons_carried & #WEAP_GRENADE_LAUNCHER))
        return #WEAP_GRENADE_LAUNCHER;
    // Super Nail Gun
    if (player.weapons_carried & #WEAP_SNG && !(gremlin.weapons_carried & #WEAP_SNG))
        return #WEAP_SNG;    
    // Nailgun
    if (player.weapons_carried & #WEAP_NAILGUN && !(gremlin.weapons_carried & #WEAP_NAILGUN))
        return #WEAP_NAILGUN;    
    
	// The following steals weapons already gotten by the gremlin
	// Lightning gun
    if (player.weapons_carried & #WEAP_LIGHTNING)
        return #WEAP_LIGHTNING;
	// Rocket Launcher
    if (player.weapons_carried & #WEAP_ROCKET_LAUNCHER)
        return #WEAP_ROCKET_LAUNCHER;
    // Super Shotgun
    if (player.weapons_carried & #WEAP_SUPER_SHOTGUN)
        return #WEAP_SUPER_SHOTGUN;    
    // Shotgun
    if (player.weapons_carried & #WEAP_SHOTGUN)
        return #WEAP_SHOTGUN;
    if (player.weapons_carried & #WEAP_LASERCANNON) // STAL
        return #WEAP_LASERCANNON;
    if (player.weapons_carried & #WEAP_GRENADE_LAUNCHER)
        return #WEAP_GRENADE_LAUNCHER;
    // Super Nail Gun
    if (player.weapons_carried & #WEAP_SNG)
        return #WEAP_SNG;    
    // Nailgun
    if (player.weapons_carried & #WEAP_NAILGUN)
        return #WEAP_NAILGUN;    
    
    return 0;
};

//====================================================================
// Searchs and returns the nearest corpse for gorging

entity() CheckNearbyCorpses =
{
	local entity te;
	local entity nearest;
	local float dist_closest;
	local float dist;

	dist_closest = 8192;

	nearest = world;
	te = find(world, #corpseflag, #STRFLAG_CORPSE);
	
	while (te)
	{
		dist = vlen(self.origin - te.origin);
		
		if (dist < dist_closest)
		if (te.modelindex != modelindex_null)
		if (visible(te))
		{
			dist_closest = dist;
			nearest = te;
		}

		te = find(te, #corpseflag, #STRFLAG_CORPSE);
	}

	return nearest;
};

//========================================================================
// Sets the corpse, nearer than "maxdist" for gorging

void(float maxdist, float lookchance) GoGorge =
{
	if (random() > lookchance)
		return;
	
	local entity corpse;
	local float dist;
	
	corpse = CheckNearbyCorpses();

	if (corpse)
	{
		dist = vlen(self.origin - corpse.origin);

		if (dist >= maxdist)
			return;

		//self.oldenemy = self.enemy;
        self.#grem_gorging = #TRUE;
        self.enemy = corpse;
        self.search_time = time + 4.0;
        FoundTarget();         

		GREM_ReportGorgeCorpse(); // April 2021
		GREM_StartedGorging(); // April 2021
	}
};

//===============================================================================
// Returns optimal weapon to use based on target distance and current ammo

float(float dist) GREM_GetBestWeaponForCurrentState =
{
	// STAL: CuTF09 laser cannon and grenade launcher are in the lists too
	// Close range
	if (dist < 180)
		return GREM_Preference(#WEAP_SUPER_SHOTGUN, #WEAP_SHOTGUN, #WEAP_LIGHTNING, #WEAP_LASERCANNON, #WEAP_SNG, #WEAP_NAILGUN, #WEAP_ROCKET_LAUNCHER, 0); // RL the last due to blast damaging us...
	
	// Close to mid
	if (dist < 350)
		return GREM_Preference(#WEAP_LIGHTNING, #WEAP_ROCKET_LAUNCHER, #WEAP_LASERCANNON, #WEAP_SHOTGUN, #WEAP_SNG, #WEAP_NAILGUN, #WEAP_SUPER_SHOTGUN, #WEAP_GRENADE_LAUNCHER);

	// Mid range
	if (dist < 700)
		return GREM_Preference(#WEAP_ROCKET_LAUNCHER, #WEAP_LIGHTNING, #WEAP_GRENADE_LAUNCHER, #WEAP_LASERCANNON, #WEAP_SHOTGUN, #WEAP_SNG, #WEAP_NAILGUN, #WEAP_SUPER_SHOTGUN);

	// Mid-far range
	if (dist < 1200)
		return GREM_Preference(#WEAP_ROCKET_LAUNCHER, #WEAP_LIGHTNING, #WEAP_LASERCANNON, #WEAP_SNG, #WEAP_NAILGUN, #WEAP_SHOTGUN, #WEAP_GRENADE_LAUNCHER, 0); // too far for supershotgun

	// Far range then
	if (dist < 1500)
		return GREM_Preference(#WEAP_ROCKET_LAUNCHER, #WEAP_LIGHTNING, #WEAP_LASERCANNON, #WEAP_SNG, #WEAP_NAILGUN, 0, 0, 0); // too far for shotguns
	
	// Extra-far :) Exclude LG as it's too far of range
	return GREM_Preference(#WEAP_ROCKET_LAUNCHER, #WEAP_LASERCANNON, #WEAP_SNG, #WEAP_NAILGUN, 0, 0, 0, 0);

	return 0; // Wouldn't happen ever anyway...
};

//====================================================================================
// Called on Gremlin's gorge frames to heal, and beyond max increase of HP

float(entity ent, float amount, float ignore) T_GorgeHeal =
{
	if (ent.health <= 0)
		return 0;
	if ((!ignore) && (ent.health >= ent.max_health))
		return 0;
	amount = ceil(amount);

	// Perform the healing
	local float amounthealed, amountexpanded;
	local float oldhp, oldmax;
	oldhp = ent.health;
	oldmax = ent.max_health;

	ent.health = ent.health + amount;
	
	if (ent.health > #GREMLIN_HARD_HP_MAX)
		ent.health = #GREMLIN_HARD_HP_MAX;

	amounthealed = ent.health - oldhp;

	if (ent.health > ent.max_health)
		ent.max_health = ent.health;
	
	amountexpanded = ent.max_health - oldmax;
	amounthealed = amounthealed - amountexpanded;
	
	// update stats
	ent.#grem_healed = ent.#grem_healed + amounthealed;
	ent.#grem_expanded = ent.#grem_expanded + amountexpanded;
		
	return 1;
};

//====================================================================================
// Called on "Taunt's" impulses firing from player for teasing friendly gremlins

void() GremlinTauntCheck =
{
	local float dist;
	local entity traceENT;

	makevectors(self.v_angle);
			
	traceline (self.origin + self.view_ofs, self.origin + v_forward * 1000, #TL_ANY_SOLID, self);

	dist = vlen(self.origin - trace_endpos);

	if (!trace_ent || dist > 750)
		return;

	if (trace_ent.classname != "monster_gremlin")
		return;

	traceENT = trace_ent; // Because visible() below sets a new trace data

	if (!Teammate(self, traceENT))
		return;

	if (dist > 400 || !visible(traceENT))
	{
		sprint(self,#PRINT_HIGH,"That gremlin can't hear you!\n");
	}
	else
	{
		sprint(self,#PRINT_HIGH,"That gremlin got pissed off by your taunt!\n");

		// Print to owner a teammate is taunting it, unless himself
		if (self != traceENT.real_owner && traceENT.real_owner.classname == "player")
		{
			sprint(traceENT.real_owner,#PRINT_HIGH,"Your gremlin ",traceENT.netname," gets angry to ",self.netname,"\n");			
		}

		traceENT.enemy = self;
		//traceENT.martyr_enemy = self;

		traceENT.event = "attacking_teammate";
		traceENT.cnt = time + #SECONDS_GREMLIN_MAD_OFFENSE;
		
		local entity oself;
		oself = self;

		self = traceENT;
		
		FoundTarget();
		//self.attack_finished = time;
		self.search_time = time + 1.0;

		self = oself;
	}
};

//=======================================================================
// Bounds into limits the gremlin ammo's

void(entity grem) BoundGremlinAmmo =
{
	// Bound ammo into limits
	if (grem.ammo_shells > grem.maxammo_shells)
		grem.ammo_shells = grem.maxammo_shells;
	if (grem.ammo_nails > grem.maxammo_nails)
		grem.ammo_nails = grem.maxammo_nails;
	if (grem.ammo_rockets > grem.maxammo_rockets)
		grem.ammo_rockets = grem.maxammo_rockets;
	if (grem.ammo_cells > grem.maxammo_cells)
		grem.ammo_cells = grem.maxammo_cells;

	// Fix any possible fractional ammo...
	grem.ammo_shells = floor(grem.ammo_shells);
	grem.ammo_nails = floor(grem.ammo_nails);	
	grem.ammo_rockets = floor(grem.ammo_rockets);
	grem.ammo_cells = floor(grem.ammo_cells);
};

//==========================================================================
// Called on spawn, sets ammo maximums

void (entity grem) SetGremlinMaxAmmos =
{
	grem.maxammo_shells = #GREM_MAXAMMO_SHELLS;
	grem.maxammo_nails = #GREM_MAXAMMO_NAILS;
	grem.maxammo_rockets = #GREM_MAXAMMO_ROCKETS;
	grem.maxammo_cells = #GREM_MAXAMMO_CELLS;		

	// Initialize here the gremlin ammo warnings... (as this is called once and only at monster startup)
	grem.#grem_warned = 0;
};

//=====================================================================================
// Gremlin stuff information when inventory display is called, (HP already displayed)

void(entity grem) GremlinInventory =
{
	local string str;
	
	str = ftos(grem.ammo_shells);
	sprint(self,#PRINT_HIGH,"Çòåíìéî current ammo is ");
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"¯");
	str = ftos(grem.maxammo_shells);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH, " shells, ");

	str = ftos(grem.ammo_nails);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"¯");
	str = ftos(grem.maxammo_nails);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH, " nails, ");

	str = ftos(grem.ammo_rockets);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"¯");
	str = ftos(grem.maxammo_rockets);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH, " rockets and ");

	str = ftos(grem.ammo_cells);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH,"¯");
	str = ftos(grem.maxammo_cells);
	sprint(self,#PRINT_HIGH,str);
	sprint(self,#PRINT_HIGH, " cells.\n");	

	if (grem.weapons_carried == 0)
	{
		sprint(self,#PRINT_HIGH,"This Çòåíìéî has no weapons yet.\n");
		return;
	}

	sprint(self,#PRINT_HIGH, "Weapons carried by the Çòåíìéî:\n");
	if (grem.weapons_carried & #WEAP_NAILGUN)
		sprint(self,#PRINT_HIGH,"Ž Nailgun.\n");
	if (grem.weapons_carried & #WEAP_SNG)
		sprint(self,#PRINT_HIGH,"Ž Super Nailgun.\n");
	if (grem.weapons_carried & #WEAP_SHOTGUN)
		sprint(self,#PRINT_HIGH,"Ž Shotgun.\n");
	if (grem.weapons_carried & #WEAP_SUPER_SHOTGUN)
		sprint(self,#PRINT_HIGH,"Ž Super Shotgun.\n");
	if (grem.weapons_carried & #WEAP_ROCKET_LAUNCHER)
		sprint(self,#PRINT_HIGH,"Ž Rocket Launcher.\n");
	if (grem.weapons_carried & #WEAP_LIGHTNING)
		sprint(self,#PRINT_HIGH,"Ž Lightning gun.\n");	
};

//=====================================================================
// Returns TRUE if the gremlin could use any of his weapons

float() GREM_CurrentWeapStatus =
{	
	if (self.weapons_carried != 0)
	{
		if (self.weapons_carried & #WEAP_LIGHTNING)
		{
			if (self.ammo_cells >= 1)
				return #TRUE;
		}
		
		if (self.weapons_carried & #WEAP_ROCKET_LAUNCHER)
		{
			if (self.ammo_rockets >= 1)
				return #TRUE;
		}	

		if (self.weapons_carried & #WEAP_SUPER_SHOTGUN)
		{
			if (self.ammo_shells >= 2)
				return #TRUE;
		}
		
		if (self.weapons_carried & #WEAP_SHOTGUN)
		{
			if (self.ammo_shells >= 1)
				return #TRUE;
		}	

		if (self.weapons_carried & #WEAP_SNG)
		{
			if (self.ammo_nails >= 2)
				return #TRUE;
		}	

		if (self.weapons_carried & (#WEAP_GRENADE_LAUNCHER | #WEAP_LASERCANNON)) // STAL: two extras
		{
			if (self.weapons_carried & #WEAP_GRENADE_LAUNCHER)
			if (self.ammo_rockets >= 1)
				return #TRUE;
			if (self.weapons_carried & #WEAP_LASERCANNON)
			if (self.ammo_cells >= 1)
				return #TRUE;
		}
		if (self.weapons_carried & #WEAP_NAILGUN)
		{
			if (self.ammo_nails >= 1)
				return #TRUE;
		}	

		return #FALSE; // Not enough ammo on any weapon...
	}
	else
		return #FALSE; // No weapons
};

//===================================================================
// Updates the flag of weapon ready, returns TRUE if any change

float() UpdateGremStatus =
{
	if (!GREM_CurrentWeapStatus())
	{
		if (self.#grem_weapon)
		{
			self.#grem_weapon = #FALSE;
			return #TRUE; // change
		}

		return #FALSE; // no change
	}
	else
	{
		if (!self.#grem_weapon)
		{
			self.#grem_weapon = #TRUE;
			return #TRUE; // change
		}

		return #FALSE; // no change
	}
};

//================================================================================
// Returns the first available weapon in order of supplied preference

float(float weap1, float weap2, float weap3, float weap4, float weap5, float weap6, float weap7, float weap8) GREM_Preference =
{
	if (GREM_IsSelectable(weap1))
		return weap1;
	if (GREM_IsSelectable(weap2))
		return weap2;
	if (GREM_IsSelectable(weap3))
		return weap3;
	if (GREM_IsSelectable(weap4))
		return weap4;
	if (GREM_IsSelectable(weap5))
		return weap5;
	if (GREM_IsSelectable(weap6))
		return weap6;
	if (GREM_IsSelectable(weap7))
		return weap7;
	if (GREM_IsSelectable(weap8))
		return weap8;
	
	return 0;
};
			
//====================================================================
// Returns TRUE if weapon is selectable by the gremlin

float(float weap) GREM_IsSelectable =
{
	if (!(self.weapons_carried & weap))
		return #FALSE; // Does not have the weapon
	
	if (weap & #WEAP_LIGHTNING)
	{
		if (self.ammo_cells >= 1)
			return #TRUE;
	}
	else if (weap & #WEAP_ROCKET_LAUNCHER)
	{
		if (self.ammo_rockets >= 1)
			return #TRUE;
	}	
	else if (weap & #WEAP_SUPER_SHOTGUN)
	{
		if (self.ammo_shells >= 2)
			return #TRUE;
	}
	else if (weap & #WEAP_SHOTGUN)
	{
		if (self.ammo_shells >= 1)
			return #TRUE;
	}	
	else if (weap & #WEAP_SNG)
	{
		if (self.ammo_nails >= 2)
			return #TRUE;
	}	
	else if (weap & #WEAP_GRENADE_LAUNCHER) // STAL: two extras
	{
		if (self.ammo_rockets >= 1)
			return #TRUE;
	}
	else if (weap & #WEAP_LASERCANNON)
	{
		if (self.ammo_cells >= 1)
			return #TRUE;
	}
	else if (weap & #WEAP_NAILGUN)
	{
		if (self.ammo_nails >= 1)
			return #TRUE;
	}	

	return #FALSE; // Not enough ammo for that weapon...
};

//================================================================================
// We have just fired/used a kind of ammo, warn if low or no ammo at all

void(float kindammo) GREM_UsedAmmo =
{
	//============== SHELLS =======================
	if (kindammo == #GREM_AMMO_SHELLS)
	{
		if (self.ammo_shells < #GREM_SHELLS_TOWARN && !(self.#grem_warned & #GREM_AMMO_SHELLS))
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," is low on shells ammo!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_LOWAMMO);
			self.#grem_warned = self.#grem_warned | #GREM_AMMO_SHELLS;
		}
		else if (self.ammo_shells > #GREM_SHELLS_TOWARN) // We got more than threshold and warned before? then reset our flag
		{
			if (self.#grem_warned & #GREM_AMMO_SHELLS)
			{
				self.#grem_warned = self.#grem_warned - (self.#grem_warned & #GREM_AMMO_SHELLS);
			}
		}
		else if (self.ammo_shells == 0 || (self.ammo_shells == 1 && !(self.weapons_carried & #WEAP_SHOTGUN))) // Fixed? - FIXME/TODO: This may not be executed if regular shotgun and supershotgun are combined
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has run out of shells!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_NOAMMO);
		}
	}
	//============== NAILS =======================
	else if (kindammo == #GREM_AMMO_NAILS)
	{
		if (self.ammo_nails < #GREM_NAILS_TOWARN && !(self.#grem_warned & #GREM_AMMO_NAILS))
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," is low on nails ammo!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_LOWAMMO);
			self.#grem_warned = self.#grem_warned | #GREM_AMMO_NAILS;
		}
		else if (self.ammo_nails > #GREM_NAILS_TOWARN) // We got more than threshold and warned before? then reset our flag
		{
			if (self.#grem_warned & #GREM_AMMO_NAILS)
			{
				self.#grem_warned = self.#grem_warned - (self.#grem_warned & #GREM_AMMO_NAILS);
			}
		}
		else if (self.ammo_nails == 0 || (self.ammo_nails == 1 && !(self.weapons_carried & #WEAP_NAILGUN))) // fixed? - FIXME/TODO: This may not be executed if regular nailgun and supernailgun are combined
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has run out of nails!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_NOAMMO);
		}
	}
	//============== ROCKETS =======================
	else if (kindammo == #GREM_AMMO_ROCKETS)
	{
		if (self.ammo_rockets < #GREM_ROCKETS_TOWARN && !(self.#grem_warned & #GREM_AMMO_ROCKETS))
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," is low on rockets ammo!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_LOWAMMO);
			self.#grem_warned = self.#grem_warned | #GREM_AMMO_ROCKETS;
		}
		else if (self.ammo_rockets > #GREM_ROCKETS_TOWARN) // We got more than threshold and warned before? then reset our flag
		{
			if (self.#grem_warned & #GREM_AMMO_ROCKETS)
			{
				self.#grem_warned = self.#grem_warned - (self.#grem_warned & #GREM_AMMO_ROCKETS);
			}
		}
		else if (self.ammo_rockets == 0)
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has run out of rockets!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_NOAMMO);
		}
	}
	//============== CELLS =======================
	else if (kindammo == #GREM_AMMO_CELLS)
	{
		if (self.ammo_cells < #GREM_CELLS_TOWARN && !(self.#grem_warned & #GREM_AMMO_CELLS))
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," is low on cells ammo!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_LOWAMMO);
			self.#grem_warned = self.#grem_warned | #GREM_AMMO_CELLS;
		}
		else if (self.ammo_cells > #GREM_CELLS_TOWARN) // We got more than threshold and warned before? then reset our flag
		{
			if (self.#grem_warned & #GREM_AMMO_CELLS)
			{
				self.#grem_warned = self.#grem_warned - (self.#grem_warned & #GREM_AMMO_CELLS);
			}
		}
		else if (self.ammo_cells == 0)
		{
			sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has run out of cells!\n");
			PlayGremlinVoiceToOwner(self,#GREMLIN_VOICEKIND_NOAMMO);
		}
	}
};

//=================================================================================================
// Stops any sound coming from voice channel for the gremlin and plays a sample to owner

void(entity gremlin, float kindmsg) PlayGremlinVoiceToOwner =
{	
	local string samplestr;

	// Which kind of voice-message from gremlin? ok, we just have two, but who knows in the future lol
	if (kindmsg == #GREMLIN_VOICEKIND_NOAMMO)
		samplestr = "grem/sight1.wav";
	else if (kindmsg == #GREMLIN_VOICEKIND_LOWAMMO)
		samplestr = "grem/idle.wav";
	
	// Stop any sample going on its voice channel (not a perfect solution, but all we got and can control)
	sound(gremlin,#CHAN_VOICE,"misc/null.wav",1,#ATTN_NORM);

	// Play the sample to its owner
	PlayClientSoundEx(gremlin.real_owner, samplestr, 1);	
};

//==========================================================================================================
// Gremlin has just used a weapon, calculate and set attack_finished properly

void() GREM_Weapon_AttackFinished =
{
	local float minf, maxf;
	local float finalval;
	local float rangef;

	if (self.weapon == #WEAP_SHOTGUN)
	{
		minf = #GREM_AF_SHOTGUN_MIN;
		maxf = #GREM_AF_SHOTGUN_MAX;
	}
	else if (self.weapon == #WEAP_SUPER_SHOTGUN)
	{
		minf = #GREM_AF_SSHOTGUN_MIN;
		maxf = #GREM_AF_SSHOTGUN_MAX;
	}
	else if (self.weapon == #WEAP_NAILGUN)
	{
		minf = #GREM_AF_NAILGUN_MIN;
		maxf = #GREM_AF_NAILGUN_MAX;
	}
	else if (self.weapon == #WEAP_SNG)
	{
		minf = #GREM_AF_SNG_MIN;
		maxf = #GREM_AF_SNG_MAX;
	}
	else if (self.weapon == #WEAP_ROCKET_LAUNCHER)
	{
		minf = #GREM_AF_ROCKET_MIN;
		maxf = #GREM_AF_ROCKET_MAX;
	}
	else if (self.weapon == #WEAP_LIGHTNING)
	{
		minf = #GREM_AF_LIGHTNING_MIN;
		maxf = #GREM_AF_LIGHTNING_MAX;
	}
	else if (self.weapon == #WEAP_GRENADE_LAUNCHER || self.weapon == #WEAP_LASERCANNON) // STAL: CuTF 09's 1s
	{
		minf = 1;
		maxf = 1;
	}
	else
	{
		RPrint("Bug: Unknown weapon value on GREM_Weapon_AttackFinished()\n");
		return; // Shouldn't happen ever
	}

	// Get variability
	rangef = maxf - minf;

	// Get the slightly randomized value, if applicable
	if (rangef == 0) // no range?
		finalval = minf; // so, just use minimum..
	else
		finalval = RandomAdd(minf, rangef);//minf + rangef*random(); // randomize

	// Do the thing...
	Attack_Finished(finalval);
};

//=============================================================================================
// Called on summon, set the starting up weaponry loadout on the gremlin based on level

void(entity grem) GREM_SetInitialLoadout = 
{
	if (grem.#monster_level >= 1)
		grem.weapons_carried = #GREMLIN_FULL_SET;
	else if (grem.#monster_level >= 0.75)
		grem.weapons_carried = #GREMLIN_75_SET;
	else if (grem.#monster_level >= 0.5)
		grem.weapons_carried = #GREMLIN_50_SET;
	else if (grem.#monster_level >= 0.25)
		grem.weapons_carried = #GREMLIN_25_SET;
	else 
		grem.weapons_carried = #GREMLIN_0_SET;
};

//==============================================================================================
// Prints message to owner on weapon steal

void(entity grem, entity victim, float weapstolen, float ammostolen) GREM_PrintStolenToOwner =
{
	if (grem.real_owner.classname != "player" || grem.real_owner.is_connected == #FALSE)
		return;

	if (victim.classname != "player" || victim.is_connected == #FALSE)
		return;

	if (victim == grem.real_owner)
		return;
	
	local string tmpstr;
	tmpstr = ftos(ammostolen);

	if (weapstolen == #WEAP_SHOTGUN)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s shotgun and ",tmpstr," shells!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s shotgun!\n");
	}
	else if (weapstolen == #WEAP_SUPER_SHOTGUN)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s super shotgun and ",tmpstr," shells!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s super shotgun!\n");
	}
	else if (weapstolen == #WEAP_NAILGUN)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s nailgun and ",tmpstr," nails!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s nailgun!\n");
	}
	else if (weapstolen == #WEAP_SNG)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s super nailgun and ",tmpstr," nails!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s super nailgun!\n");
	}
	else if (weapstolen == #WEAP_ROCKET_LAUNCHER)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s rocket launcher and ",tmpstr," rockets!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s rocket launcher!\n");
	}
	else if (weapstolen == #WEAP_GRENADE_LAUNCHER) // STAL: two extras
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s grenade launcher and ",tmpstr," rockets!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s grenade launcher!\n");
	}
	else if (weapstolen == #WEAP_LASERCANNON)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s laser cannon and ",tmpstr," cells!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s laser cannon!\n");
	}
	else if (weapstolen == #WEAP_LIGHTNING)
	{
		if (ammostolen > 0)
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s lightning gun and ",tmpstr," cells!\n");
		else
			sprint(grem.real_owner,#PRINT_MEDIUM,"Your gremlin has stolen ",victim.netname,"'s lightning gun!\n");
	}
};

//======================================================================================================================
// Displays a message to owner of gremlin when it sees some corpse to eat/gorge

void() GREM_ReportGorgeCorpse =
{
	local string strt1, strt2;
	local float teammate, rnum;

	strt2 = "";

	rnum = random();

	if (rnum < 0.2)
		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname, " has seen a");
	else if (rnum < 0.4)
		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname, " noticed a");
	else if (rnum < 0.6)
		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname, " is after a");
	else if (rnum < 0.8)
		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname, " is reaching a");
	else
		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname, " spotted a");

	if (Teammate(self.enemy, self.real_owner)) // Teammate entity?
		teammate = #TRUE;
	else
		teammate = #FALSE;		

	if (self.enemy.classname == "player" || self.enemy.classname == "bodyque")
	{
		if (self.enemy == self.real_owner || (self.enemy.classname == "bodyque" && self.enemy.demon_one == self.real_owner))
			strt1 = " very familiar-looking";
		else if (teammate) // Teammate clients?
			strt1 = " fallen human companion";
		else // Enemy players
			strt1 = " miserable enemy combatant";		
	}
	else if (self.enemy.#monster_type == #MONSTER_SCRAG)
	{
		if (teammate)
			strt1 = " crunchy dead team scrag";
		else
		{
			if (self.enemy.team_no == 1)
				strt1 = " disgusting blue scrag";
			else if (self.enemy.team_no == 2)
				strt1 = " disgusting red scrag";
			else if (self.enemy.team_no == 3)
				strt1 = " disgusting yellow scrag";
			else
				strt1 = " disgusting green scrag";
		}
	}
	else if (self.enemy.#monster_type == #MONSTER_FISH)
	{
		if (teammate)
			strt1 = " delicious dead team fish";
		else
			strt1 = " trash enemy piranha";
	}
	else if (self.enemy.#monster_type == #MONSTER_DEMON)
	{
		if (teammate)
			strt1 = " rusty and still hot friendly fiend";
		else
			strt1 = " damned bastard fiend";
	}
	else if (self.enemy.#monster_type == #MONSTER_GREMLIN)
	{
		if (teammate)
			strt1 = " team gremlin and full of vitamins";
		else
			strt1 = "n abominable gremlin specimen";
	}
	else if (self.enemy.#monster_type == #MONSTER_SHAMBLER)
	{
		if (teammate)
			strt1 = " lot of meat from a friendly shambler";
		else
			strt1 = " rotten nasty enemy shambler";
	}
	else if (self.enemy.#monster_type == #MONSTER_ARMY)
	{
		if (teammate)
			strt1 = " comrade army soldier";
		else
			strt1 = " disgusting traitor army soldier";
	}
	else if (self.enemy.#monster_type == #MONSTER_DOG)
	{
		if (teammate)
			strt1 = " friendly fallen dog";
		else
			strt1 = " enemy dead dog";
	}

	if (random() < 0.5)
		strt2 =	" corpse to eat\n";
	else
		strt2 =	" body to gorge\n";

	sprint(self.real_owner,#PRINT_MEDIUM,strt1,strt2);
};

//==============================================================================================
// Called on gorging start resetting healing stats and displaying secondary messages

void() GREM_StartedGorging =
{
	// Special stuff for dead summons and army soldiers' corpses
	if (self.enemy.classname == "monster_corpse")
	{
		// Expand monster corpse life time if about to expire
		if (self.enemy.think == SUB_Remove)
		if (self.enemy.nextthink < time + 15) // soon gone?
		{
			self.enemy.nextthink = time + 15; // then refresh time
		}

		// If monster isn't from the same owner notify the food supplier =)
		if (self.enemy.#warlockgone != #TRUE && self.enemy.real_owner != self.real_owner && self.enemy.real_owner.classname == "player" && self.enemy.real_owner.is_connected == #TRUE && self.enemy.real_owner.flags & #FL_CLIENT)
		{
			local string mname;
			mname = GetMonsterNameByType(self.enemy.#monster_type);
			sprint(self.enemy.real_owner,#PRINT_MEDIUM,"Your dead ", mname, " is gonna serve as lunch for ", self.real_owner.netname,"'s gremlin!\n");			
		}
	}
	
	// Clear and reset heal/expand stats
	self.#grem_healed = 0;
	self.#grem_expanded = 0;

	// Display funny message if player still on the corpse entity
	if (self.enemy != self.real_owner) // don't send message if owner of gremlin
	if (self.enemy.classname == "player" && self.enemy.is_connected && self.enemy.flags & #FL_CLIENT)
	{
		local float rnum;
		rnum = random();

		if (rnum < 0.33)
			sprint(self.enemy,#PRINT_MEDIUM, "You are becoming the dinner for ", self.netname,", ", self.real_owner.netname, "'s gremlin\n");
		else if (rnum < 0.66)
			sprint(self.enemy,#PRINT_MEDIUM, self.real_owner.netname, "'s gremlin, ", self.netname, ", is gonna eat your corpse!\n");
		else
			sprint(self.enemy,#PRINT_MEDIUM, "Time to be gorged by the ", self.real_owner.netname, "'s gremlin ", self.netname, "\n");
	}

	// June 2022 - Make corpse the newest if in bodyque
	if (self.enemy.classname == "bodyque")
	{
		self.enemy.ltime = time;
	}
};

//==========================================================================================
// When quitting gorging, prints if any gorging result for gremlin to its owner

void() GREM_StoppedGorging =
{
	// Check if any healing or expansion was done first...
	if (!self.#grem_healed && !self.#grem_expanded)
		return; // No action performed, so report nothing

	if (self.#grem_healed && self.#grem_expanded) // both healing and expansion of max hp happened..
	{
		local string tstr1, tstr2;
		tstr1 = ftos(self.#grem_healed);
		tstr2 = ftos(self.#grem_expanded);
		tstr1 = colstr(tstr1,#COLSTR_NUMBERV);
		tstr2 = colstr(tstr2,#COLSTR_NUMBERV);

		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has eaten enough to heal ",tstr1," and increase its maximum health by ",tstr2);
		sprint(self.real_owner,#PRINT_MEDIUM,"!\n");
	}
	else if (self.#grem_healed) // only heal took place..
	{
		local string tstr1;
		tstr1 = ftos(self.#grem_healed);
		tstr1 = colstr(tstr1,#COLSTR_NUMBERV);

		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has eaten enough to heal ",tstr1," health!\n");
	}
	else if (self.#grem_expanded) // only hp expansion took place
	{
		local string tstr1;
		tstr1 = ftos(self.#grem_expanded);
		tstr1 = colstr(tstr1,#COLSTR_NUMBERV);

		sprint(self.real_owner,#PRINT_MEDIUM,"Your gremlin ",self.netname," has eaten enough to increase its maximum health by ",tstr1,"!\n"); 
	}
};
