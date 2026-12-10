/*=======================================================//
// fraglog.QC - CustomTF 3.2.OfN          - 12/01/2023 - //
// by Sergio Fumaña Grunwaldt - OfteN [cp]               //
=========================================================//
 QuakeC contains all the extended fraglog functionality
---------------------------------------------------------//
 Needs PQWSV (MVDSV 0.33 customized fork) starting 1-2023
=========================================================*/

// Entity categories
#define FLOG_KIND_DEFAULT        0
#define FLOG_KIND_PLAYER         1
#define FLOG_KIND_SENTRY         2
#define FLOG_KIND_TESLA          3
#define FLOG_KIND_MINITURRET     4
#define FLOG_KIND_SCRAG          5
#define FLOG_KIND_FISH           6
#define FLOG_KIND_FIEND          7
#define FLOG_KIND_GREMLIN        8
#define FLOG_KIND_SHAMBLER       9
#define FLOG_KIND_ARMY          10
#define FLOG_KIND_DRONE         11
#define FLOG_KIND_MAPTURRET     12
#define FLOG_KIND_DOG           13

// Settings and various stuff
#define FLOG_QUERY_RATE          0.1
#define FLOG_QUERY_REPORT_EVERY  50
#define FLOG_QUERY_NUM_PERFRAME  10

//================================================================================================================
// Categorizes a specific entity, to be parsed by our frag logging system

float(entity ent) FLog_CategorizeEnt =
{
	if (ent.classname == "player")
		return #FLOG_KIND_PLAYER;
	if (ent.classname == "building_sentrygun")
		return #FLOG_KIND_SENTRY;
	if (ent.classname == "building_tesla")
		return #FLOG_KIND_TESLA;
	if (ent.classname == "building_miniturret")
		return #FLOG_KIND_MINITURRET;
	if (ent.classname == "monster_wizard")
		return #FLOG_KIND_SCRAG;
	if (ent.classname == "monster_fish")
		return #FLOG_KIND_FISH;
	if (ent.classname == "monster_demon1")
		return #FLOG_KIND_FIEND;
	if (ent.classname == "monster_gremlin")
		return #FLOG_KIND_GREMLIN;
	if (ent.classname == "monster_shambler")
		return #FLOG_KIND_SHAMBLER;
	if (ent.classname == "monster_army")
		return #FLOG_KIND_ARMY;
	if (ent.classname == "drone")
		return #FLOG_KIND_DRONE;
	if (ent.classname == "monster_turret")
		return #FLOG_KIND_MAPTURRET;
	if (ent.classname == "monster_dog")
		return #FLOG_KIND_DOG;

	return #FLOG_KIND_DEFAULT;
};

//================================================================================================================
// Returns TRUE if the entity should let the real_owner pass as the real fragger

float(float EntKind) FLog_MeansRealOwner =
{
	if (EntKind == #FLOG_KIND_PLAYER)
		return #FALSE;
	if (EntKind == #FLOG_KIND_SENTRY)
		return #TRUE;
	if (EntKind == #FLOG_KIND_TESLA)
		return #TRUE;
	if (EntKind == #FLOG_KIND_MINITURRET)
		return #TRUE;
	if (EntKind == #FLOG_KIND_SCRAG)
		return #TRUE;
	if (EntKind == #FLOG_KIND_FISH)
		return #TRUE;
	if (EntKind == #FLOG_KIND_FIEND)
		return #TRUE;
	if (EntKind == #FLOG_KIND_GREMLIN)
		return #TRUE;
	if (EntKind == #FLOG_KIND_SHAMBLER)
		return #TRUE;
	if (EntKind == #FLOG_KIND_ARMY)
		return #TRUE;
	if (EntKind == #FLOG_KIND_DRONE)
		return #TRUE;
	if (EntKind == #FLOG_KIND_MAPTURRET)
		return #FALSE;
	if (EntKind == #FLOG_KIND_DOG)
		return #FALSE;
	
	return #FALSE;
};

//============================================================================================================
// Actually logs the frag on the server, if "fraglogfile" was enabled

void(entity attacker, entity targ, float toadd) LogFragEx =
{
	// Moved below January 2024
	//if (no_flog) // January 2023 -just in case it causes crash we may disable this
	//	return;

	local float kindatt, kindtarg, teammates;

	kindatt = FLog_CategorizeEnt(attacker);
	kindtarg = FLog_CategorizeEnt(targ);

	//if (kindatt != #FLOG_KIND_PLAYER && kindtarg != #FLOG_KIND_PLAYER)
	//	return; // If no players involved we aren't logging the frag

	if (FLog_MeansRealOwner(kindatt))
		attacker = attacker.real_owner;
	if (FLog_MeansRealOwner(kindtarg))
		targ = targ.real_owner;

	if (Teammate(targ, attacker)) // Shaka: Teammate takes entities (prozac passes team_no)
		teammates = #TRUE;
	else
		teammates = #FALSE;

	// January 2024
	if (!teammates && attacker.flags & #FL_CLIENT && toadd > 0)
		attacker.real_kills = attacker.real_kills + 1;
	// End January 2024

	if (no_flog) //January 2024 - Moved here for the real_kills get the code. January 2023 -just in case it causes crash we may disable this
		return;

	// April 2025 // If mao is flagged so, disable stats logging for it... (Abe's idea)
	if (stats_off_formap)
		return;

	logfrag2(attacker, targ, deathmsg, kindatt, kindtarg, teammates);
};

//========================================================================================================
// Reports the latest frag log number available - reduced rate to avoid lagging or overflows

string(float numfraglog) GetFragLogFilename =
{
	local string tstr, numsf, tstr2;
	
	numfraglog = floor(numfraglog);

	if (numfraglog <= 0)
		numsf = "0000";
	else
	{
		tstr2 = ftos(numfraglog);

		if (numfraglog < 10)
			numsf = strcat("000",tstr2);
		else if (numfraglog < 100)
			numsf = strcat("00",tstr2);
		else if (numfraglog < 1000)
			numsf = strcat("0",tstr2);
		else
			numsf = tstr2;
	}

	tstr = "fraglogs/frag_";
	tstr = strcat(tstr, numsf);
	tstr = strcat(tstr,".log");

	return tstr;
};

void() QueryValidFLog_think =
{
	if ((self.owner.classname != "player" && self.owner.classname != "spec") || self.owner.is_connected == #FALSE)
	{
		dremove(self);
		return;
	}

	local string tstr, filename;

	local float counter;
	counter = 0;

	while (counter < #FLOG_QUERY_NUM_PERFRAME)
	{
		filename = GetFragLogFilename(self.has_holo + counter);
		
		if (!validatefile(filename))
		{
			tstr = ftos((self.has_holo - 1) + counter);
			tstr = colstr(tstr, #COLSTR_NUMBERV);
			sprint(self.owner, #PRINT_HIGH, "Latest frag-log number is ", tstr,"\n");
			dremove(self);
			return;
		}
		else
		{
			if ((self.has_holo + counter) / #FLOG_QUERY_REPORT_EVERY == floor((self.has_holo + counter)/ #FLOG_QUERY_REPORT_EVERY))
			{
				tstr = ftos(self.has_holo + counter);
				sprint(self.owner, #PRINT_HIGH, "Checking frag-log number ",tstr," and going...\n");
			}		
		}

		counter = counter + 1;

		if (self.has_holo + counter > 1000)
		{
			sprint(self.owner,#PRINT_HIGH, "1000 frag logs limit reached!\n");
			dremove(self);
			return;
		}
	}
	
	self.has_holo = self.has_holo + #FLOG_QUERY_NUM_PERFRAME;
	self.nextthink = time + #FLOG_QUERY_RATE;
};

void() GetLastValidFLog =
{
	local string tstr;
	local entity fl_timer;

	tstr = GetFragLogFilename(0);

	if (!validatefile(tstr))
	{
		sprint(self, #PRINT_HIGH, "No frag-logs on server.\n");
	}
	else
	{
		fl_timer = spawn();
		fl_timer.nextthink = time + #FLOG_QUERY_RATE;
		fl_timer.think = QueryValidFLog_think;
		fl_timer.has_holo = 1;
		fl_timer.owner = self;
	}	
};