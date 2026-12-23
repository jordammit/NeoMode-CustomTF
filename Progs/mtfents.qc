/*=======================================================//
// mtfents.QC - CustomTF 3.2.OfN		   - 30/1/2001 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]				 //
=========================================================//
 I'll add mega-tf map entities support here
 sure there are differences with my implementation.
 Unsupported ones are simply removed after reporting it.
=========================================================*/

#define MEGATFGLASS_NUM   5 // Number of glasses

void() UnsupMegaTF =
{
	local string st;

	st = "Warning: Unsupported MegaTF \"";
	st = strcat(st,self.classname);
	st = strcat(st,"\" entity is removed from the edicts.\n");

	RPrint(st);

	dremove(self);
};

float() MegaTFMapEntExistence =
{
	local string st;

	if (megatf & #MEGATF_MAPENTS)
		return #TRUE;	 
	
	st = "Warning: MegaTF entities are disabled, \"";
	st = strcat(st,self.classname);
	st = strcat(st,"\" entity is removed.\n");

	RPrint(st);

	dremove(self);
	return #FALSE;
};

void() ambient_sound =
{
	/*if (CheckExistence() == #FALSE)
	{
		dremove(self);
		return;
	}*/

	if (!MegaTFMapEntExistence()) return;

	if (self.noise)
	{
		if (self.volume == 0)
			self.volume = 1;

		local float attn;
		if (self.option == 0)
			attn = #ATTN_NORM;
		else
			attn = self.option;

		precache_sound(self.noise);
		//precache_sound2(self.noise);

		ambientsound (self.origin, self.noise, self.volume, attn);
	}
	else
		dremove(self);

};

void() ers_think =
{
	local float nextsound;
	nextsound = self.option + random()*(self.option2 - self.option);

	self.nextthink = time + nextsound;

	if (self.noise=="weaponfire")
	{
		local float fsound;
		local string thesound;
		fsound = random();
		if (fsound < 0.20)
			thesound="effects/explode1.wav";
		else if (fsound < 0.40)
			thesound="effects/explode2.wav";
		else if (fsound < 0.60)
			thesound="effects/minigun.wav";
		else if (fsound < 0.80)
			thesound="effects/m60.wav";
		else
			thesound="effects/rocket.wav";
		
		sound(self, #CHAN_MISC, thesound, self.volume, #ATTN_NORM);
	}
	else
		sound(self, #CHAN_MISC, self.noise, self.volume, #ATTN_NORM);
};

void() effect_random_sound =
{
	/*if (CheckExistence() == #FALSE)
	{
		dremove(self);
		return;
	}*/

	if (!MegaTFMapEntExistence()) return;

	if (self.noise)
	{
		if (self.volume == 0)
			self.volume = 1;

		precache_sound(self.noise);
		//precache_sound2(self.noise);

		if (self.option==0)
			self.option=5;
		if (self.option2==0)
			self.option2=10;	   
		if (self.option > self.option2)
			self.option = self.option2;

		local float nextsound;
		nextsound = self.option + random()*(self.option2 - self.option);

		self.think = ers_think;
		self.nextthink = time + nextsound;

		//sound(self, #CHAN_MISC, self.noise, self.volume, #ATTN_NORM);
	}
	else
		dremove(self);

};

void() ambient_jungle =
{
	/*if (CheckExistence() == #FALSE)
	{
		dremove(self);
		return;
	}*/

	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/jungle.wav");
	ambientsound (self.origin, "ambience/jungle.wav", self.volume, #ATTN_NORM);
};

void() ambient_diesel =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/diesel.wav");
	ambientsound (self.origin, "ambience/diesel.wav", self.volume, #ATTN_NORM);
};

void() ambient_chopper =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/chopper.wav");
	ambientsound (self.origin, "ambience/chopper.wav", self.volume, #ATTN_NORM);
};

void() ambient_eerie =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/eerie.wav");
	ambientsound (self.origin, "ambience/eerie.wav", self.volume, #ATTN_NORM);
};

void() ambient_ocean =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/ocean.wav");
	ambientsound (self.origin, "ambience/ocean.wav", self.volume, #ATTN_NORM);
};

void() ambient_peakwind =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/peakwind.wav");
	ambientsound (self.origin, "ambience/peakwind.wav", self.volume, #ATTN_NORM);
};

void() ambient_lavapit =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/lavapit.wav");
	ambientsound (self.origin, "ambience/lavapit.wav", self.volume, #ATTN_NORM);
};

void() ambient_unholy =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/unholy.wav");
	ambientsound (self.origin, "ambience/unholy.wav", self.volume, #ATTN_NONE);
};

void() ambient_flagflap =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/flagflap.wav");

	/*local float attn_value;
	if (self.option == 0)
		attn_value = #ATTN_STATIC; // default is ATTN_STATIC
	else attn_value = #ATTN_NORM; // used in ditch2*/

	ambientsound (self.origin, "ambience/flagflap.wav", self.volume, #ATTN_NORM); // 
};

void() ambient_high_wind =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/2windy.wav");
	ambientsound (self.origin, "ambience/2windy.wav", self.volume, #ATTN_NORM);
};

void() ambient_meadow =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/meadow.wav");
	ambientsound (self.origin, "ambience/meadow.wav", self.volume, #ATTN_NORM);
};

void() ambient_brook =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	local float attn_value;
	if (self.option == 0)
		attn_value = #ATTN_NORM; // default is ATTN_NORM
	else attn_value = #ATTN_IDLE; // used in ditch2

	precache_sound ("ambience/brook.wav");
	ambientsound (self.origin, "ambience/brook.wav", self.volume, attn_value);
};

void() ambient_ice_moving =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/icemove.wav");
	ambientsound (self.origin, "ambience/icemove.wav", self.volume, #ATTN_NORM);
};

void() ambient_nightpond =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/nitepond.wav");
	ambientsound (self.origin, "ambience/nitepond.wav", self.volume, #ATTN_NORM);
};

void() ambient_alert =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/redalert.wav");
	ambientsound (self.origin, "ambience/redalert.wav", self.volume, #ATTN_NONE);
};

void() ambient_chant =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/chant.wav");
	ambientsound (self.origin, "ambience/chant.wav", self.volume, #ATTN_NORM);
};

void() ambient_onboard =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/onboard.wav");
	ambientsound (self.origin, "ambience/onboard.wav", self.volume, #ATTN_NONE);
};

void() ambient_rocket_engine =
{
	if (!MegaTFMapEntExistence()) return;

	if (self.volume == 0)
	  self.volume = 1;

	precache_sound ("ambience/onboard.wav");
	ambientsound (self.origin, "ambience/onboard.wav", self.volume, #ATTN_NORM);
};

void() ambient_weaponfire =
{
	if (!MegaTFMapEntExistence()) return;
	
	precache_sound("effects/explode1.wav");
	precache_sound("effects/explode2.wav");
	precache_sound("effects/minigun.wav");
	precache_sound("effects/m60.wav");
	precache_sound("effects/rocket.wav");
		//precache_sound2(self.noise);

	if (self.volume == 0)
	  self.volume = 1;

	if (self.option==0)
		self.option=5;
	if (self.option2==0)
		self.option2=10;	   
	if (self.option > self.option2)
		self.option = self.option2;

	self.noise="weaponfire";

	local float nextsound;
	nextsound = self.option + random()*(self.option2 - self.option);

	self.think = ers_think;
	self.nextthink = time + nextsound;

};

// TODO:

/*void() rf_splash =
{
	
};*/

void() rf_touch =
{
	if (other.classname!="player" || self.pain_finished > time) return;

	if (other.cutf_items & #CUTF_STEALTH) return; // if we got stealth doesnt make the sound

	self.pain_finished = time + 6 + 6*random();
	self.solid = #SOLID_TRIGGER;  

	if (other.velocity == '0 0 0')
		return;

	sound (self, #CHAN_MISC, "effects/rockfall.wav", 0.5, #ATTN_NORM);
};

void() effect_rockfall =
{
	if (!MegaTFMapEntExistence()) return;

	precache_sound("effects/rockfall.wav");
	setsize (self, '-20 -20 -20', '20 20 20');
	self.touch = rf_touch;
	self.solid = #SOLID_TRIGGER;
	setorigin (self, self.origin);
};

void()	ab_exp1 =[	0,		ab_exp2 ] 
{
	if (self.noise != "")
		sound(self, #CHAN_MISC, self.noise, self.owner.volume, #ATTN_NONE);
	
	SetSpriteThink();
};
void()	ab_exp2 =[	1,		ab_exp3 ] {SetSpriteThink();};
void()	ab_exp3 =[	2,		ab_exp4 ] {SetSpriteThink();};
void()	ab_exp4 =[	3,		ab_exp5 ] {SetSpriteThink();};
void()	ab_exp5 =[	4,		ab_exp6 ] {SetSpriteThink();};
void()	ab_exp6 =[	5,		SUB_Remove	] {SetSpriteThink();};


void() ab_think =
{
	local float nextburst;
	//local string thesound;
	nextburst = self.option + random()*(self.option2 - self.option);
	self.nextthink = time + nextburst;

	// Generate the explosion entity: //
	newmis=spawn();
	setmodel (newmis, "progs/s_explod.spr");
	newmis.origin_z = self.origin_z;
	newmis.origin_x = self.origin_x - 300 + random()*600;
	newmis.origin_y = self.origin_y - 300 + random()*600;
	setorigin(newmis,newmis.origin);
	newmis.solid = #SOLID_NOT; // NEEDED?
	newmis.nextthink = time;
	newmis.think = ab_exp1;
	newmis.owner = self;		
	newmis.touch = SUB_Null;

	newmis.movetype = #MOVETYPE_FLY;
	newmis.velocity = '0 0 300';
	newmis.effects = #EF_BRIGHTLIGHT;
	
	if (random() < 0.65)
	   newmis.noise = "effects/explode1.wav";
	else newmis.noise = "effects/explode2.wav";
};

void() effect_airburst =
{
	if (!MegaTFMapEntExistence()) return;

	precache_model ("progs/s_explod.spr");

	precache_sound("effects/explode1.wav");
	precache_sound("effects/explode2.wav");    

	if (self.option==0)
		self.option=5;
	if (self.option2==0)
		self.option2=10;	   

	if (self.option > self.option2)
		self.option = self.option2;

	self.noise="weaponfire";

	if (self.volume == 0)
	  self.volume = 1;

	local float nextburst;
	nextburst = self.option + random()*(self.option2 - self.option);

	self.think = ab_think;
	self.nextthink = time + nextburst;
};

//- THIS IS FROM HYPNOTIC -//
void() bobbingwater_think =
{
   local vector ang;

   self.count = self.count + self.speed * ( time - self.ltime );
   
   if ( self.count > 360 )
   {
	  self.count = self.count - 360;
   }

   ang_x = self.count;
   ang_y = 0;
   ang_z = 0;
   makevectors( ang );
   self.origin_z = v_forward_z * self.cnt;
   setorigin( self, self.origin );
   self.ltime = time;
   self.nextthink = time + 0.02;
};

void() func_bobbingwater =
{
	if (!MegaTFMapEntExistence()) return;

   self.angles = '0 0 0';
   self.movetype = #MOVETYPE_STEP;
   self.solid = #SOLID_NOT;
   
   setmodel (self,self.model);
   
   self.think = bobbingwater_think;

   self.count = 0;
   self.cnt = self.size_z / 2;
   
   if ( !self.speed )
   {
	  self.speed = 4;
   }

   self.speed = 360 / self.speed;

   self.nextthink = time + 0.02;
   self.ltime = time;
};

//===============================================================
// Here comes two more models and 1 sound, sorry! :P

void() spawnGLASS =
{
	local entity glass;
	local vector where;

	where_x = self.absmin_x + ((self.absmax_x - self.absmin_x) * random());
	where_y = self.absmin_y + ((self.absmax_y - self.absmin_y) * random());
	where_z = self.absmin_z + ((self.absmax_z - self.absmin_z) * random());

	glass = spawn();
	
	glass.origin = where;

	if (random() < 0.5)
		glass.mdl = "progs/glass1.mdl";
	else
		glass.mdl = "progs/glass2.mdl";

	setmodel(glass,glass.mdl);

	//setsize(glass,'-5 -5 -5','5 5 5');
	setsize (newmis, '0 0 0', '0 0 0');
	
	glass.classname = "gib";
	
	glass.velocity_x = crandom()*60;
	glass.velocity_y = crandom()*60;
	glass.velocity_z = crandom()*60;

	glass.avelocity_x = crandom()*450;
	glass.avelocity_y = crandom()*450;
	glass.avelocity_z = crandom()*450;

	glass.solid = #SOLID_NOT;
	glass.movetype = #MOVETYPE_BOUNCE;
	glass.takedamage = #DAMAGE_NO;
		
	#ifdef COOL_GIBS
	glass.#coolflag = #STRFLAG_COOL;
	#endif

	glass.nextthink = time + 1.5 + random()*1.5;	
	glass.think = SUB_Remove;
};

void() glass_die =
{
	sound(self,#CHAN_BODY,"effects/shatter.wav",1,#ATTN_NORM);

	local float numg;
	numg = 0;

	while (numg < #MEGATFGLASS_NUM)
	{
		spawnGLASS();
		numg = numg + 1;
	}

	dremove(self);
};

void() func_glass =
{
	if (!MegaTFMapEntExistence()) return;

	precache_model("progs/glass1.mdl");
	precache_model("progs/glass2.mdl");
	precache_sound("effects/shatter.wav");

	if (self.model != "") // Is this entity attached to a brush on BSP? (megatf ones)
	{
		self.movetype = #MOVETYPE_PUSH;
		self.solid = #SOLID_BSP;
		self.takedamage = #DAMAGE_YES;

		setmodel(self,self.model);

		setsize(self,self.mins,self.maxs);
		
		// Make it invisible
		self.model = "";
	}
	else // point entity then.. (this allows to add glasses to any map by only editing ents!)
	{
		self.movetype = #MOVETYPE_NONE;
		self.solid = #SOLID_BBOX;
		self.takedamage = #DAMAGE_YES;

		local vector omin, omax;
		omin = self.absmin;
		omax = self.absmax;

		self.origin_x = self.absmin_x + (self.absmax_x - self.absmin_x)/2;
		self.origin_y = self.absmin_y + (self.absmax_y - self.absmin_y)/2;
		self.origin_z = self.absmin_z + (self.absmax_z - self.absmin_z)/2;
		setorigin(self,self.origin);
		setsize(self,'0 0 0'-((omax - omin)*0.5),(omax - omin)*0.5);
		self.absmin = omin;
		self.absmax = omax;
	}

	if (!self.health)
		self.health = 1;
		
	self.th_die = glass_die;
};

//============================================================
// Dummy spawn functions for unsupported megaTF crap
#ifndef DOG_INCLUDED
void() monster_dog =
{
	UnsupMegaTF();	  
};
#endif

/*void() monster_turret =
{
    UnsupMegaTF();
};*/

void() monster_fish =
{
	UnsupMegaTF();
};

#ifndef ZOMBIE_INCLUDED
void() monster_zombie =
{
	UnsupMegaTF();
};
#endif

void() effect_lightning =
{
	UnsupMegaTF();
};


// Dummies for aa guns - August 2024
#ifndef AAGUN_ENABLED
void() item_aagun =
{
	
};

void() trigger_control =
{
	UnsupMegaTF();
};
#endif
// End August 2024

//==================================================================================
// Classic megatf turret, like in frontlin.bsp caves (tested on that map)
//----------------------------------------------------------------------------------
// CONSIDERED FINAL/COMPLETE on 28/03/2022 -----------------------------------------

$cd /quake/fortress/progs/turret
$origin 0 -6 24
$base base		
$skin base

$frame tilt1 tilt2 tilt3 tilt4 tilt5 tilt6 tilt7 tilt8 tilt9 tilt10 tilt11 tilt12 tilt13 tilt14 tilt15 tilt16
$frame retract1 retract2 retract3 retract4 retract5 retract6 retract7
$frame fire1 fire2 fire3 fire4 fire5 fire6 fire7 fire8 fire9 fire10 fire11 fire12 fire13 fire14 fire15 fire16

// Preprocessor entity fields definitions
#define isRetracted has_teleporter
#define turret_kind has_sentry

// MegaTF Turret kinds...
#define MTF_TURRETKIND_BULLETS 1
#define MTF_TURRETKIND_ROCKETS 2
#define MTF_TURRETKIND_LASERS  3
#define MTF_TURRETKIND_BEAMS   4

// Function forward declarations
void() MTF_TurretThink;
float() MTF_TurretLookAround;
void() MTF_TurretRetract;
void() MTF_TurretUnretract;
void() MTF_SetTurretToNotFiring;
void() MTF_TurretEngage;
void() MTF_TurretDie; // STAL backport: th_die is void here
void() MTF_TurretRespawn;
void() MTF_TurretUnspotted;
void() MTF_TurretSpotted;
float() MTF_GetTurretRange;

// Debugging settings
#define MTF_TURRET_FOR_RELEASE // Enable to bypass all debugging for the megatf turrets

#ifndef MTF_TURRET_FOR_RELEASE
#define MAD_MTF_TURRET // Attack any client, define if testing, also disables damage and sets low health on turret
#define MTF_TURRET_INITIAL_EHACKS 0//#SCREWUP_TWO// For testing
#define MTF_TURRET_INITIAL_FHACKS 0//#IMPROVED_FOUR// For testing
#endif

// Main MegaTF turret settings
#define MTF_TURRET_DMG_MINHARD  5 // Bullets absolute/hard minimum damage
#define MTF_TURRET_DMG_MIN     15 // Bullets minimum damage in first randomization
#define MTF_TURRET_DMG_MAX     30 // Bullets maximum damage in first randomization
#define MTF_TURRET_MAXRANGE  1280
#define MTF_TURRET_DRIFT_RND   22
#define MTF_TURRET_DEFAULT_RESPAWNTIME 120
#define MTF_TURRET_ROCKET_RATE 1.5
#define MTF_TURRET_LASER_RATE 0.5
#define MTF_TURRET_BEAM_RATE 0.8
#define MTF_TURRET_LASER_DMG 20
#define MTF_TURRET_BEAM_DMG 30
#define MTF_TURRET_YAWSPEED 45

// Hack annoyance and improvements settings
// Good alterations
#define MTF_TURRET_IMPROVEDCIRC_BULLETDMG_FACTOR 2 // Factor to be multiplied on final damage of bullets when having improved circuits
#define MTF_TURRET_IMPROVEDCIRC_LASERDMG_FACTOR 2 // Factor to be multiplied on final damage of lasers when having improved circuits
#define MTF_TURRET_IMPROVEDCIRC_BEAMDMG_FACTOR 2 // Factor to be multiplied on final damage of beams when having improved circuits
#define MTF_TURRET_IMPROVEDCIRC_ROCKETRATE_FACTOR 0.5 // Factor to be multiplied on rate of rockets
#define MTF_TURRET_IMPROVEDCIRC_LASERRATE_FACTOR 0.5 // Factor to be multiplied on rate of lasers
#define MTF_TURRET_IMPROVEDCIRC_BEAMRATE_FACTOR 0.5 // Factor to be multiplied on rate of beams
#define MTF_TURRET_IMPROVEDCIRC_BULLETDRIFT_FACTOR 0.5 // Factor to be multiplied to final drift of natural unaccuracy
#define MTF_TURRET_INCREASED_MAXRANGE_FACTOR 1.65 // Factor to be multiplied to increase range, on increased range hacked devices
// Bad alterations
#define MTF_TURRET_FLAWED_BULLETS_DRIFT 60 // added +/- to hit spot ranged coords unaccuracy
#define MTF_TURRET_FLAWED_ROCKETS_DRIFT 0.2 // added crandom()'ed to a normalized direction vector
#define MTF_TURRET_FLAWED_LASERS_DRIFT 0.2 // added crandom()'ed to a normalized direction vector
#define MTF_TURRET_FLAWED_BEAMS_DRIFT 0.2 // added crandom()'ed to a normalized direction vector

//==================================================================================
// Spawn function for MegaTF-style turrets

void() monster_turret =
{
	if (!MegaTFMapEntExistence()) return; // Included turrets for megatf map entities setting, removal if disabled

	if (self.spawnflags & (2|4)) // Don't cache retract sound if not retractable
		precache_sound("weapons/retract.wav");

	// Translate/categorize spawnflags to turret-kind's
	if (self.spawnflags & 8)
		self.#turret_kind = #MTF_TURRETKIND_LASERS;
	else if (self.spawnflags & 16)
		self.#turret_kind = #MTF_TURRETKIND_ROCKETS;
	else if (self.spawnflags & 32)
		self.#turret_kind = #MTF_TURRETKIND_BEAMS;
	else 
		self.#turret_kind = #MTF_TURRETKIND_BULLETS;
	
	// Always used precache's
	precache_model("progs/turret.mdl");
	precache_model("progs/h_turret.mdl");
	precache_model("progs/dedturet.mdl");

	setmodel(self, "progs/turret.mdl");

	self.solid = #SOLID_SLIDEBOX;
	self.movetype = #MOVETYPE_STEP;
	setsize(self, '-12 -12 -8', '12 12 12');

	// Displace origin to ceil of map
	local vector endorg;
	traceline(self.origin, self.origin + '0 0 2000', #TL_BSP_ONLY, self);
	endorg = trace_endpos;
	endorg_z = endorg_z - 12;
	setorigin(self, endorg);

	if (self.spawnflags & (2|4)) // Is this a retractable turret?
		self.frame = $retract7; // so start in full-retracted frame
	else
		self.frame = $tilt1; // normal forward looking for non-retractable

	self.real_owner = self;
	self.#isRetracted = #TRUE; // Used also for non-retractable spot/unspot

	self.yaw_speed = #MTF_TURRET_YAWSPEED;

	#ifdef MAD_MTF_TURRET
	self.health = 100;
	#else
	if (self.health <= 0)
		self.health = 1000;
	#endif

	self.max_health = self.health; // For respawn original hp

	self.th_die = MTF_TurretDie;
	self.takedamage = #DAMAGE_AIM;

	if (self.lives <= 0)
		self.lives = 1;

	if (self.lives == 1) // If only a single life, mark turret to avoid notifying no more respawns/repairs on the only death
		self.has_tesla = #TRUE;
	else
		self.has_tesla = #FALSE;

	if (self.respawn_time <= 0)
		self.respawn_time = #MTF_TURRET_DEFAULT_RESPAWNTIME;

	if (neo) // STAL: in Neo Mode map turrets are always on the Smith team
		self.team_no = 2;

	// Store original team number for respawn restoration
	self.has_fieldgen = self.team_no;

	// Set a netname which will be used for hack ownership display
	self.netname = "Base owned";

	self.think = MTF_TurretThink;
	self.nextthink = time + 2 + 2*random();

	// For debugging, initial hacks
	#ifdef MTF_TURRET_INITIAL_EHACKS
	self.is_malfunctioning = #MTF_TURRET_INITIAL_EHACKS;
	#endif
	#ifdef MTF_TURRET_INITIAL_FHACKS
	self.all_active = #MTF_TURRET_INITIAL_FHACKS;
	#endif

	// April 2022
	self.#machineflag = #STRFLAG_MACHINE; //NO! we don't want CC users to be warned about them damaged!
};

//==================================================================================================
// Main think for the MegaTF turret

void() MTF_TurretThink =
{
	if (!MTF_TurretLookAround())
		self.enemy = world;

	if (self.enemy == world && !self.#isRetracted)
	{
		if (self.spawnflags & (2|4))
			MTF_TurretRetract();
		else
			MTF_TurretUnspotted();				
	}
	else if (self.enemy != world && self.#isRetracted)
	{
		if (self.spawnflags & (2|4))
			MTF_TurretUnretract();
		else
			MTF_TurretSpotted();
	}
	else if (self.enemy)// Enemy and not retracted
	{
		MTF_TurretEngage();
	}
	else // No enemy and retracted
	{
		self.nextthink = time + 0.1;
	}
};

//===================================================================================================
// Animation/frames for the MegaTF turret, retraction, unretraction and firing

// Unretraction, enemy locked
void() MTF_TurretUnret1 = [$retract7, MTF_TurretUnret2] {};
void() MTF_TurretUnret2 = [$retract6, MTF_TurretUnret3] {};
void() MTF_TurretUnret3 = [$retract5, MTF_TurretUnret4] {};
void() MTF_TurretUnret4 = [$retract4, MTF_TurretUnret5] {};
void() MTF_TurretUnret5 = [$retract3, MTF_TurretUnret6] {};
void() MTF_TurretUnret6 = [$retract2, MTF_TurretUnret7] {};
void() MTF_TurretUnret7 = [$retract1, MTF_TurretUnret8] {};
void() MTF_TurretUnret8 = [$tilt16, MTF_TurretUnret9] {};
void() MTF_TurretUnret9 = [$tilt15, MTF_TurretUnret10] {};
void() MTF_TurretUnret10 = [$tilt14, MTF_TurretUnret11] {};
void() MTF_TurretUnret11 = [$tilt13, MTF_TurretUnret12] {};
void() MTF_TurretUnret12 = [$tilt12, MTF_TurretUnret13] {};
void() MTF_TurretUnret13 = [$tilt11, MTF_TurretUnret14] {};
void() MTF_TurretUnret14 = [$tilt10, MTF_TurretUnret15] {};
void() MTF_TurretUnret15 = [$tilt9, MTF_TurretUnret16] {};
void() MTF_TurretUnret16 = [$tilt8, MTF_TurretUnret17] {};
void() MTF_TurretUnret17 = [$tilt7, MTF_TurretUnret18] {};
void() MTF_TurretUnret18 = [$tilt6, MTF_TurretUnret19] {};
void() MTF_TurretUnret19 = [$tilt5, MTF_TurretUnret20] {};
void() MTF_TurretUnret20 = [$tilt4, MTF_TurretUnret21] {};
void() MTF_TurretUnret21 = [$tilt3, MTF_TurretUnret22] {};
void() MTF_TurretUnret22 = [$tilt2, MTF_TurretUnret23] {};
void() MTF_TurretUnret23 = [$tilt1, MTF_TurretThink] {self.#isRetracted = #FALSE;};

// Retraction, enemy not locked
void() MTF_TurretRet2;
void() MTF_TurretRet1 = {
	MTF_SetTurretToNotFiring();
	if (self.frame >= 15)
		self.think = MTF_TurretRet2;
	else
	{
		self.frame = self.frame + 1;
		self.think = MTF_TurretRet1;
	}
	self.nextthink = time + 0.1;
};
void() MTF_TurretRet2 = [$retract1, MTF_TurretRet3] {};
void() MTF_TurretRet3 = [$retract2, MTF_TurretRet4] {};
void() MTF_TurretRet4 = [$retract3, MTF_TurretRet5] {};
void() MTF_TurretRet5 = [$retract4, MTF_TurretRet6] {};
void() MTF_TurretRet6 = [$retract5, MTF_TurretRet7] {};
void() MTF_TurretRet7 = [$retract6, MTF_TurretRet8] {};
void() MTF_TurretRet8 = [$retract7, MTF_TurretThink] {self.#isRetracted = #TRUE;};

// Non retracting frames, when locked enemy
void() MTF_TurretSpotted7;
void() MTF_TurretSpotted = [$tilt1, MTF_TurretSpotted2] {sound (self, #CHAN_VOICE, "weapons/turrspot.wav", 1, #ATTN_NORM);};
void() MTF_TurretSpotted2 = [$tilt1, MTF_TurretSpotted3] {};
void() MTF_TurretSpotted3 = [$tilt1, MTF_TurretSpotted4] {if (self.all_active & #IMPROVED_FOUR) self.think = MTF_TurretSpotted7;}; // Improved circuits reduces lock-time
void() MTF_TurretSpotted4 = [$tilt1, MTF_TurretSpotted5] {};
void() MTF_TurretSpotted5 = [$tilt1, MTF_TurretSpotted6] {};
void() MTF_TurretSpotted6 = [$tilt1, MTF_TurretSpotted7] {};
void() MTF_TurretSpotted7 = [$tilt1, MTF_TurretSpotted8] {};
void() MTF_TurretSpotted8 = [$tilt1, MTF_TurretThink] {self.#isRetracted = #FALSE;};

// Non retracting frames, when unlocked enemy
void() MTF_TurretUnspotted2;
void() MTF_TurretUnspotted3;
void() MTF_TurretUnspotted4;
void() MTF_TurretUnspotted5;
void() MTF_TurretUnspotted6;
void() MTF_TurretUnspotted7;
void() MTF_TurretUnspotted8;
void() MTF_TurretUnspotted = {MTF_SetTurretToNotFiring();self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted2;};
void() MTF_TurretUnspotted2 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted3;};
void() MTF_TurretUnspotted3 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted4;};
void() MTF_TurretUnspotted4 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted5;};
void() MTF_TurretUnspotted5 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted6;};
void() MTF_TurretUnspotted6 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted7;};
void() MTF_TurretUnspotted7 = {self.nextthink = time + 0.1;self.think = MTF_TurretUnspotted8;};
void() MTF_TurretUnspotted8 = {sound (self, #CHAN_VOICE, "weapons/trr2lost.wav", 0.25, #ATTN_NORM); self.nextthink = time + 0.1;self.think = MTF_TurretThink;self.#isRetracted = #TRUE;};

//=======================================================================================
// Faces vertically the turret, facing pitch (x angle on model entity)

void() MTF_TurretFaceX =
{
	local vector anglesenemy;

	anglesenemy = vectoangles(self.enemy.origin - self.origin);

	local float framenum;

	anglesenemy_x = bound(270, anglesenemy_x, 360);
	framenum = 1 - ((anglesenemy_x - 270)/90);
	framenum = framenum * 16;
	framenum = bound(0, framenum, 15);
	framenum = rint(framenum);

	if (self.frame <= 15) // Not fire frame
		self.frame = framenum;
	else // Fire frame
		self.frame = framenum + 7 + 16;
};

//========================================================================================================================
// Checked just before firing and while tracking enemy, sets to idle, when not having a valid locked enemy anymore

float() MTF_TurretUpdateAwareness =
{
	if (!visible4(self.enemy, self) || !StillValidEnemy(self.enemy) || ceasefire || self.is_malfunctioning & #SCREWUP_ONE || self.tfstate & #TFSTATE_PSIONIZED) // Psionized = EMP affected
	{
		self.think = MTF_TurretThink;
		self.enemy = world;
		return #FALSE;
	}

	local float dist;
	dist = vlen(self.origin - self.enemy.origin);

	if (dist > MTF_GetTurretRange())
	{
		self.think = MTF_TurretThink;
		self.enemy = world;
		return #FALSE;
	}

	return #TRUE;
};

//======================================================================
// Calcs the max range currently for the turret

float() MTF_GetTurretRange =
{
	if (self.all_active & #IMPROVED_ONE)
		return #MTF_TURRET_MAXRANGE * #MTF_TURRET_INCREASED_MAXRANGE_FACTOR;
	else
		return #MTF_TURRET_MAXRANGE;
};

//========================================================================
// Firing frames handling

void() MTF_SetTurretToNotFiring = // Forces not firing frame // WARNING: Assumes not in retraction animation frames
{
	if (self.frame > 15)
		self.frame = self.frame - 7 - 16; // shit will break if in retraction frame
};
void() MTF_SetTurretToFiring = // Forces firing frame
{
	if (self.frame <= 15)
		self.frame = self.frame + 7 + 16;
};
void() MTF_AlternateFireFrame = // Alternates firing frames // WARNING: Assumes not in retraction animation frames
{
	if (self.frame <= 15)
		self.frame = self.frame + 7 + 16;
	else
		self.frame = self.frame - 7 - 16; // shit will break if in retraction frame
};

//==================================================
// Bullets turret firing

void() MTF_TurretFire2;
void() MTF_TurretFire1 =
{
	self.think = MTF_TurretFire2;
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	MTF_AlternateFireFrame();

	sound(self, #CHAN_WEAPON, "weapons/sntr666.wav", 1, #ATTN_NORM);

	MTF_TurretFaceX();

	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();
};
void() MTF_TurretFire2 =
{
	local float isdum; // STAL backport: cpqccx sees only the last call of an expression

	self.think = MTF_TurretFire1;
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	MTF_AlternateFireFrame();

	sound(self, #CHAN_WEAPON, "weapons/sntr666.wav", 1, #ATTN_NORM);

	MTF_TurretFaceX();

	MuzzleFlash(self);

	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();

	#ifndef MAD_MTF_TURRET
	local vector finalhit, partial;
	local float dist, damage, finaldmg, factordmg, drift, rangef;

	rangef = MTF_GetTurretRange(); // Improved circuits increases range

	finalhit = self.enemy.origin + self.enemy.view_ofs;

	if (self.is_malfunctioning & #SCREWUP_TWO) // Efficiency flaw? (enemy hack)
		drift = #MTF_TURRET_DRIFT_RND + #MTF_TURRET_FLAWED_BULLETS_DRIFT;
	else
		drift = #MTF_TURRET_DRIFT_RND; // Normal accuracy

	if (self.all_active & #IMPROVED_FOUR) // Improved circuits factorizes/reduces accuracy randomization
		drift = drift * #MTF_TURRET_IMPROVEDCIRC_BULLETDRIFT_FACTOR;

	partial = self.origin + rangef * normalize(finalhit - self.origin); // Spoike formula:  start + distance*normalize(end-start)

	partial_x = partial_x + drift * crandom();
	partial_y = partial_y + drift * crandom();
	partial_z = partial_z + drift * crandom();

	traceline(self.origin, partial, #TL_ANY_SOLID, self);

	damage = RandomRange(#MTF_TURRET_DMG_MIN, #MTF_TURRET_DMG_MAX);

	if (trace_ent)
	if (trace_ent.takedamage && trace_ent.health > 0)
	{
		isdum = IsDummie(trace_ent);
		if (trace_ent.classname == "player" || IsMonster(trace_ent) || isdum)
		{
			dist = vlen(self.origin - trace_ent.origin);
			factordmg = 1 - (dist / rangef);
			factordmg = bound(0, factordmg, 1);
			finaldmg = damage * factordmg;
			finaldmg = bound(#MTF_TURRET_DMG_MINHARD, finaldmg, #MTF_TURRET_DMG_MAX);

			if (self.all_active & #IMPROVED_FOUR) // Improved circuits increases-factorizes damage
				finaldmg = finaldmg * #MTF_TURRET_IMPROVEDCIRC_BULLETDMG_FACTOR;

			if (self.is_malfunctioning & #SCREWUP_TWO) // Efficiency flaw? (enemy hack)
				finaldmg = 1; // Efficiency reduction reduces damage to minimum too

			deathmsg = 0;
			TF_T_Damage(trace_ent, self, self, finaldmg, #TF_TD_DIRECT, #TF_TD_SHOT);
					
			rangef = RandomRange(1, 11);
			SpawnBloodEx(trace_endpos, 0.5, rangef); 
		}
	}
	else if (trace_ent.classname == "force_field")
	{
		FieldEvent(trace_ent,trace_endpos,trace_ent);
	}
	#endif

	// Pop a corresponding shell
	PopShell(self, #SHELLKIND_MTF_TURRET);

	if (self.all_active & #IMPROVED_FOUR) // Improved circuits does damage on all frames..
		self.think = MTF_TurretFire2;
};

//====================================================================================
// Locked enemy but idle, non-firing frame, but tracking aim from the turret

void() MTF_TurretIdle =
{
	MTF_TurretFaceX();

	MTF_SetTurretToNotFiring();

	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();
};

//================================================
// Rockets turret firing

void() MTF_TurretRocket2;
void() MTF_TurretRocket1 =
{
	self.nextthink = time + 0.1;
	
	if (!MTF_TurretUpdateAwareness())
		return;

	self.frame = $tilt1;

	MTF_TurretFaceX();

	MTF_SetTurretToFiring();

	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();

	local entity missile;
	local vector dir;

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

	if (self.is_malfunctioning & #SCREWUP_TWO) // Efficiency flaw? (enemy hack)
	{
		dir_x = dir_x + #MTF_TURRET_FLAWED_ROCKETS_DRIFT * crandom();
		dir_y = dir_y + #MTF_TURRET_FLAWED_ROCKETS_DRIFT * crandom();
		dir_z = dir_z + #MTF_TURRET_FLAWED_ROCKETS_DRIFT * crandom();
	}
	
	missile.velocity = normalize(dir);
	missile.velocity = missile.velocity * #ROCKET_SPEED; // Original -> 1000;
	missile.angles = vectoangles(missile.velocity);

	missile.touch = T_MissileTouch;

	// set missile duration
	missile.nextthink = time + 5;
	missile.think = SUB_Remove;

	missile.weapon = #DMSG_ROCKETL;

	setmodel (missile, "progs/missile.mdl");
	setsize (missile, '0 0 0', '0 0 0');
	setorigin (missile, self.origin + v_forward*8);

	self.think = MTF_TurretRocket2;

	local float ratefinal;
	ratefinal = #MTF_TURRET_ROCKET_RATE;

	if (self.all_active & #IMPROVED_FOUR) // Improved circuits cuts rate time...
		ratefinal = #MTF_TURRET_ROCKET_RATE * #MTF_TURRET_IMPROVEDCIRC_ROCKETRATE_FACTOR;
	
	self.attack_finished = time + ratefinal;
};
void() MTF_TurretRocket2 =
{	
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	MTF_TurretIdle();
	
	if (self.attack_finished < time)
		self.think = MTF_TurretRocket1;
	else
		self.think = MTF_TurretRocket2;
};

//===============================================================================
// Laser turret firing, modified laser subroutines from enforcer

void() MTF_Turret_Laser_touch =
{
	local vector org;
	
	if (other == self.owner)
		return;		// don't explode on owner

	if (pointcontents(self.origin) == #CONTENT_SKY)
	{
		dremove(self);
		return;
	}
	
	// Sweep mines at point of impact
	GuerillaMineSweep(self.origin);

	sound (self, #CHAN_WEAPON, "enforcer/enfstop.wav", 1, #ATTN_STATIC);
	org = self.origin - 8*normalize(self.velocity);

	if (other.health > 0 && other.takedamage)
	{
		//SpawnBlood (org, 15);
		local float bloodam;
		bloodam = RandomRange(1, 11);
		SpawnBloodEx(org, 0.5, bloodam); // first arg was other.origin 

		deathmsg = #DMSG_ENF_LASER;

		local float fdmg;
		fdmg = #MTF_TURRET_LASER_DMG;
			
		if (self.owner.all_active & #IMPROVED_FOUR) // Improved circuits expands damage
			fdmg = #MTF_TURRET_LASER_DMG * #MTF_TURRET_IMPROVEDCIRC_LASERDMG_FACTOR;

		TF_T_Damage (other, self, self.owner, fdmg, #TF_TD_DIRECT, #TF_TD_ELECTRICITY);
	}
	else
	{
		WriteByte (#MSG_BROADCAST, #SVC_TEMPENTITY);
		WriteByte (#MSG_BROADCAST, #TE_GUNSHOT);
		WriteByte (#MSG_MULTICAST, 5);
		WriteCoord (#MSG_BROADCAST, org_x);
		WriteCoord (#MSG_BROADCAST, org_y);
		WriteCoord (#MSG_BROADCAST, org_z);
		multicast (org, #MULTICAST_PVS);
	}

	dremove(self);	
};

void(vector org, vector vec) MTF_Turret_LaunchLaser =
{
	vec = normalize(vec);
	
	newmis = spawn();
	newmis.owner = self;
	newmis.movetype = #MOVETYPE_FLY;
	newmis.solid = #SOLID_BBOX;
	newmis.effects = #EF_DIMLIGHT;

	newmis.classname = "laser";

	setmodel (newmis, "progs/laser.mdl");
	setsize (newmis, '0 0 0', '0 0 0');		

	setorigin (newmis, org);

	newmis.velocity = vec * 600;
	newmis.angles = vectoangles(newmis.velocity);

	newmis.nextthink = time + 5;
	newmis.think = SUB_Remove;
	newmis.touch = MTF_Turret_Laser_touch;
};

void() MTF_TurretLaser2;
void() MTF_TurretLaser1 =
{
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	self.frame = $tilt1;

	MTF_TurretFaceX();

	MTF_SetTurretToFiring();
	
	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();

	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "enforcer/enfire.wav", 1, #ATTN_NORM);
	local vector dir;
	dir = normalize(self.enemy.origin - self.origin);

	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);

	if (self.is_malfunctioning & #SCREWUP_TWO) // Efficiency flaw? (enemy hack)
	{
		dir_x = dir_x + #MTF_TURRET_FLAWED_LASERS_DRIFT * crandom();
		dir_y = dir_y + #MTF_TURRET_FLAWED_LASERS_DRIFT * crandom();
		dir_z = dir_z + #MTF_TURRET_FLAWED_LASERS_DRIFT * crandom();
	}

	MTF_Turret_LaunchLaser(self.origin + v_right * 4, dir);
	MTF_Turret_LaunchLaser(self.origin - v_right * 4, dir);

	self.think = MTF_TurretLaser2;

	local float ratefinal;
	ratefinal = #MTF_TURRET_LASER_RATE;

	if (self.all_active & #IMPROVED_FOUR) // Improved circuits cuts rate time...
		ratefinal = #MTF_TURRET_LASER_RATE * #MTF_TURRET_IMPROVEDCIRC_LASERRATE_FACTOR;
	
	self.attack_finished = time + ratefinal;
};
void() MTF_TurretLaser2 =
{
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	MTF_TurretIdle();
	
	if (self.attack_finished < time)
		self.think = MTF_TurretLaser1;
	else
		self.think = MTF_TurretLaser2;
};

//==========================================================================================================
// Beam/Railgun turrets firing - Laserbolt functions from engineer.qc, modified a little

void() MTF_TurretBeam_touch;
void() MTF_TurretBeam_think =
{
	if (time > self.heat) {
		dremove(self);	
		return;
	}	

	// May 2021
	if (self.has_sentry)
		traceline(self.origin,self.pos1,#TL_ANY_SOLID,self.owner); 
	else
		traceline(self.origin,self.origin-(self.oldorigin*16),#TL_BSP_ONLY,self); // TOCHECK: Must we use a factor like *8 for the oldorigin (which holds projectile original velocity) to make sure it goes back far enough? would it cause any issue?
		
	if (!trace_allsolid && !trace_startsolid)
		setorigin(self,trace_endpos);
	else
	{
		self.nextthink = time + 0.1;
		return;
	}
	// End May 2021

	self.solid = #SOLID_TRIGGER;
	self.movetype = #MOVETYPE_FLYMISSILE;
	self.velocity = self.oldorigin;
	self.touch = MTF_TurretBeam_touch;
	setmodel(self, "progs/e_spike2.mdl");

	self.nextthink = time + 1.0;
	self.think = SUB_Remove;
};

void() MTF_TurretBeam_touch =
{
	local vector org;
	
	if (time > self.heat) {
		dremove(self);	
		return;
	}

	if (other == self.owner)
		return;		

	if (other == self.enemy && self.enemy != world)
		return;		// don't explode on same person twice

	if (pointcontents(self.origin) == #CONTENT_SKY)
	{
		dremove(self);
		return;
	}

	// Sweep mines at point of impact
	GuerillaMineSweep(self.origin);

	org = self.origin - 8*normalize(self.velocity);

	if (other.takedamage || other.classname == "force_field")
	{
		if (other.takedamage && other.health > 0)
		{
			local float bloodam;
			bloodam = RandomRange(1, 11);
			SpawnBloodEx(org, 0.5, bloodam);
	
			deathmsg = #DMSG_LASERBOLT;
			
			local float fdmg;
			fdmg = #MTF_TURRET_BEAM_DMG;
			
			if (self.enemy.all_active & #IMPROVED_FOUR) // Improved circuits expands damage
				fdmg = #MTF_TURRET_BEAM_DMG * #MTF_TURRET_IMPROVEDCIRC_BEAMDMG_FACTOR;
			
			TF_T_Damage (other, self, self.enemy, fdmg, #TF_TD_DIRECT, #TF_TD_ELECTRICITY);
		}

		self.velocity = self.oldorigin;
		self.owner = other;
		
		// OfN
		self.has_sentry = 1;		
		self.pos1 = self.origin;
		// OfN End
	}
	else
	{
		// March 2022
		if (other.solid && other != world) 
		{
			self.has_sentry = 1;
			self.pos1 = self.origin;
			self.owner = other;
		}
		else
			self.has_sentry = 0;
		// End March 2022
	}

	setmodel (self, string_null);
	self.touch = SUB_Null;
	self.solid = #SOLID_NOT;
	self.movetype = #MOVETYPE_NOCLIP;

	self.nextthink = time + 0.1;
	self.think = MTF_TurretBeam_think;
};

void(vector org, vector dir) MTF_Turret_LaunchBeam =
{		
	dir = normalize(dir);

	newmis = spawn();
	newmis.owner = self;
	newmis.enemy = self;	// The real owner
	newmis.movetype = #MOVETYPE_FLYMISSILE;
	newmis.solid = #SOLID_TRIGGER;

	newmis.flags = newmis.flags | #FL_FLYNOCLIP; // May 2021
	newmis.classname = "rail"; // May 2021 - For force field's touch routine check

	setmodel (newmis, "progs/e_spike1.mdl");
	setsize (newmis, '0 0 0', '0 0 0');		

	setorigin (newmis, org);

	newmis.velocity = dir * 1500;
	newmis.angles = vectoangles(newmis.velocity);
	newmis.oldorigin = newmis.velocity;

	newmis.nextthink = time + 1.5;
	newmis.heat = time + 1.5;

	newmis.think = SUB_Remove;
	newmis.touch = MTF_TurretBeam_touch;
};

void() MTF_TurretBeam2;
void() MTF_TurretBeam1 =
{
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	self.frame = $tilt1;

	MTF_TurretFaceX();

	MTF_SetTurretToFiring();
	
	self.ideal_yaw = vectoyaw(self.enemy.origin - self.origin);
	ChangeYaw();

	MuzzleFlash(self);

	sound (self, #CHAN_WEAPON, "weapons/railgun.wav", 1, #ATTN_NORM);
	local vector dir;
	dir = normalize(self.enemy.origin - self.origin);

	self.v_angle = vectoangles(dir);
	makevectors(self.v_angle);

	if (self.is_malfunctioning & #SCREWUP_TWO) // Efficiency flaw? (enemy hack)
	{
		dir_x = dir_x + #MTF_TURRET_FLAWED_BEAMS_DRIFT * crandom();
		dir_y = dir_y + #MTF_TURRET_FLAWED_BEAMS_DRIFT * crandom();
		dir_z = dir_z + #MTF_TURRET_FLAWED_BEAMS_DRIFT * crandom();
	}

	MTF_Turret_LaunchBeam(self.origin + v_right * 4, dir);
	MTF_Turret_LaunchBeam(self.origin - v_right * 4, dir);

	self.think = MTF_TurretBeam2;

	local float ratefinal;
	ratefinal = #MTF_TURRET_BEAM_RATE;

	if (self.all_active & #IMPROVED_FOUR) // Improved circuits cuts rate time...
		ratefinal = #MTF_TURRET_BEAM_RATE * #MTF_TURRET_IMPROVEDCIRC_BEAMRATE_FACTOR;
	
	self.attack_finished = time + ratefinal;
};
void() MTF_TurretBeam2 =
{
	self.nextthink = time + 0.1;

	if (!MTF_TurretUpdateAwareness())
		return;

	MTF_TurretIdle();
	
	if (self.attack_finished < time)
		self.think = MTF_TurretBeam1;
	else
		self.think = MTF_TurretBeam2;
};

//=======================================================================================================
// Starts the unretracting/engaging of the turret

void() MTF_TurretUnretract =
{
	sound(self,#CHAN_BODY,"weapons/retract.wav",1,#ATTN_NORM);

	MTF_TurretUnret1();
};

//=======================================================================================================
// Starts the retracting/disabling of the turret

void() MTF_TurretRetract =
{
	sound(self,#CHAN_BODY,"weapons/retract.wav",1,#ATTN_NORM);

	MTF_TurretRet1();
};

//=================================================================================================
// Firing subroutine start, picks the appropiate beginning frame based on kind of turret

void() MTF_TurretEngage =
{
	MTF_SetTurretToNotFiring(); // TOCHECK: Fixes firing frame state?
	
	if (self.is_malfunctioning & #SCREWUP_THREE) // Overloaded cannons? (enemy hack) Explode then! (StdExplosion() on the die routine already)
	{		
		self.health = 0 - 20;
		MTF_TurretDie();
		return;
	}

	if (self.spawnflags & 8) // Enforcer-like lasers firing
		MTF_TurretLaser1();
	else if (self.spawnflags & 16) // It fires rockets
		MTF_TurretRocket1();
	else if (self.spawnflags & 32) // Beam firing (Railgun-like)
		MTF_TurretBeam1();
	else
		MTF_TurretFire1(); // Normal bullet firing
};

//========================================================================================================
// Checks for enemies in range

// STAL: Neo Mode, map turrets only shoot Neo and Neo's summons
float(float maxrange) MTF_TurretLookForNeo =
{
	local entity te;

	if (!neoLives)
		return #FALSE;

	te = findradius(self.origin, maxrange);

	while (te)
	{
		if (te == neoLives)
		{
			if (visible4(te,self))
			if (Pharse_Client(te, self, 0, 0, 0, 0))
			{
				self.enemy = te;
				return #TRUE;
			}
		}
		else if (self.all_active & #IMPROVED_FOUR)
		if (te.#monsterflag == #STRFLAG_MONSTER)
		if (te.real_owner == neoLives)
		if (te.health > 0)
		if (visible4(te,self))
		{
			self.enemy = te;
			return #TRUE;
		}

		te = te.chain;
	}

	return #FALSE;
};

float() MTF_TurretLookAround =
{
	if (ceasefire)
		return #FALSE;
	
	local entity te;
	local float maxrange;

	maxrange = MTF_GetTurretRange(); // Improved circuits increases range

	if (neo) // STAL: in Neo Mode only Neo, unless Neo hacked this turret
	if (self.team_no != neoLives.team_no)
		return MTF_TurretLookForNeo(maxrange);
	
	te = findradius(self.origin, maxrange);

	while (te)
	{
		if (te != self)
		if (te.flags & #FL_CLIENT)
		{
			if (visible4(te,self))
			
			#ifdef MAD_MTF_TURRET

			if (te.health > 0)
			{
				self.enemy = te;
				return #TRUE;
			}

			#else // Normal code follows...

			if (Pharse_Client(te, self, 0, 0, 0, 0))
			{
				self.enemy = te;
				return #TRUE;
			}
			
			#endif
		}
		
		// If it has improved circuits it targets monsters too
		if (self.all_active & #IMPROVED_FOUR)
		if (te.#monsterflag == #STRFLAG_MONSTER)
		{
			if (te.health > 0)
			if (visible4(te,self))
			if (!Teammate(te.real_owner, self.real_owner)) // Teammate takes entities
			{
				self.enemy = te;
				return #TRUE;
			}
		}

		// Added cam-dummies
		#ifndef CAMLOOK_DISABLED
		if (IsEnemyDummie(te,self))
		if (visible4(te,self))
		{
			self.enemy = te;
			return #TRUE;
		}
		#endif

		te = te.chain;
	}

	return #FALSE;
};

//=====================================================================================
// Die function for the turret, sets future respawn if needed...

void() MTF_TurretDie = // STAL backport: th_die is void here
{
	setmodel(self,"progs/dedturet.mdl");
	setsize(self, '-10 -10 -3', '10 10 12');

	self.lives = self.lives - 1;

	StdExplosion(self.origin);

	RemoveMyTimers(self); // EMP timer clean-up

	if (self.lives <= 0) // No more respawns set by the map?
	{
		SelfNextRange(60, 120);
		self.think = SUB_Remove; // So next think will remove corpse/damaged turret model
		
		// Only notify teammates if this turret wasn't hostile-takeover hacked!
		if (self.team_no == self.has_fieldgen && !self.has_tesla && !(self.is_malfunctioning & #SCREWUP_THREE)) // And not a 1-life turret or overloaded cannons
		{
			// Notify teammates
			local string strt;
			strt = MTF_GetKindTurretDesc(self);

			teamprefixsprint(self.team_no, world);
			teamsprint7(self.team_no, "Can't repair this ", strt, "-turret anymore!\n","","","","");
		}
	}
	else // Set next respawn
	{
		self.think = MTF_TurretRespawn;
		self.nextthink = time + self.respawn_time;
	}

	self.effects = 0;
	self.takedamage = #DAMAGE_NO;

	newmis = spawn();
	newmis.origin = self.origin;
	setmodel (newmis, "progs/h_turret.mdl");
	setsize (newmis, '-4 -4 0', '4 4 8');
	setorigin(newmis, self.origin - '0 0 44');
	newmis.angles = self.angles;

	#ifdef COOL_TRACE_ATTACKS
	ApplyTraceAttackVelocity(newmis, self.health);
	#else
	newmis.velocity = VelocityForDamage(self.health);
	#endif

	newmis.movetype = #MOVETYPE_BOUNCE;
	newmis.solid = #SOLID_TRIGGER;
    newmis.avelocity = crandom() * '0 600 0';
	newmis.think = SUB_Remove;
	EntNextRange(newmis, #MIN_HEAD_TIME, #MAX_HEAD_TIME);
	newmis.frame = 0;
	newmis.flags = 0;

    #ifdef COOL_GIBS
    newmis.classname = "monster_head";
    newmis.#coolflag = #STRFLAG_COOL;
    #endif

	//return #THDIE_NON_ORGANIC;
};

//=====================================================================================
// Returns a string with description of the turret kind/ammo

string(entity turret) MTF_GetKindTurretDesc =
{
	if (turret.#turret_kind == #MTF_TURRETKIND_BULLETS)
		return "bullets";
	else if (turret.#turret_kind == #MTF_TURRETKIND_ROCKETS)
		return "rockets";
	else if (turret.#turret_kind == #MTF_TURRETKIND_LASERS)
		return "lasers";
	else if (turret.#turret_kind == #MTF_TURRETKIND_BEAMS)
		return "beams";

	return "ERROR!";
};

//========================================================================================
// Respawn function when turrets have more than 1 live (self.lives)

void() MTF_TurretRespawn =
{
	setmodel(self, "progs/turret.mdl"); // Restore the normal/original model

	self.solid = #SOLID_SLIDEBOX;
	self.movetype = #MOVETYPE_STEP;
	setsize(self, '-12 -12 -8', '12 12 12'); // Restore original size

	if (self.spawnflags & (2|4)) // If retractable, start at retracted frame
		self.frame = $retract7;
	else
		self.frame = $tilt1; // Normal frame standing, when not retractable

	self.real_owner = self;
	self.#isRetracted = #TRUE;

	self.yaw_speed = #MTF_TURRET_YAWSPEED;

	#ifdef MAD_MTF_TURRET
	self.health = 100;
	#else
	self.health = self.max_health;
	#endif

	self.th_die = MTF_TurretDie;
	self.takedamage = #DAMAGE_AIM;

	// Reset hacks
	self.is_malfunctioning = 0;
	self.all_active = 0;
	self.team_no = self.has_fieldgen; // Restore any possible hack-hostile-takeovers

	self.tfstate = 0; // EMP reset

	// Restore normal think
	self.think = MTF_TurretThink;
	self.nextthink = time + 2 + 2*random();

	// Notify teammates
	local string strt;
	strt = MTF_GetKindTurretDesc(self);

	teamprefixsprint(self.team_no, world);
	teamsprint7(self.team_no, "Our ", strt, " turret has completed self-repairs!\n","","","","");

	// Sentry-establishing sound for the respawn
	sound(self, #CHAN_ITEM, "weapons/turrset.wav", 1, #ATTN_NORM);

	// Muzzle flash turret on appearing
	MuzzleFlash(self);
};

//=======================================================================================================
// Returns TRUE if entity is a working condition MegaTF turret, used on haxxx.qc

float(entity ent) AliveMTF_Turret =
{
	if (ent.classname == "monster_turret")
	if (ent.health > 0)
		return #TRUE;

	return #FALSE;
};

//===================================================================================================
// Spanner used on the turret, self is player/engineer, do repairs if suitable

void(entity turret) Engineer_UseMTF_Turret =
{
	local float maxhp;
	local string tdesc;

	maxhp = turret.max_health;

	if (turret.all_active & #IMPROVED_THREE) // Enhanced armour
		maxhp = maxhp * 2;

	tdesc = MTF_GetKindTurretDesc(turret);

	if (turret.health >= maxhp)
	{
		sprint(self, #PRINT_HIGH, "This ", tdesc, " turret doesn't require repairs, already at full health!\n");
		return;
	}

	if (self.ammo_cells <= 0)
	{
		sprint(self, #PRINT_HIGH, "You don't have any metal to perform repairs!\n");
		return;
	}

	local float healed, repairable;

	// Determine the repairable range
	repairable = maxhp - turret.health;

	// Determine the healing that could be possible
	healed = minvalue(self.ammo_cells, repairable);
	
	// Heal the turret!
	turret.health = turret.health + healed;

	local string tstr;
	tstr = ftos(healed);

	sprint(self, #PRINT_HIGH, "You repair ", tstr, " health for this ", tdesc, " turret\n");

	sound(turret, #CHAN_MISC, "items/r_item1.wav", 1, #ATTN_NORM);

	// Decrease cells/metal for the player
	self.currentammo = self.ammo_cells = self.ammo_cells - healed;

	MuzzleFlash(turret);
};
