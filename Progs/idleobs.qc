// STAL: players with no class are moved to observer after a while

string(string varname) cvar_string = #103;

.float cl_zext; // STAL: the client's *z_ext bits, written by the engine
.float idle_deadline; // STAL: when to move him; -1 = not timed

#define IDLE_DEFAULT_SECS 150
#define IDLE_RETRY_SECS 30
#define IDLE_ZEXT_JOIN_OBSERVE 32

// Seconds before a classless player is moved; 0 = off
float() Idle_Delay =
{
	local string st;
	local float idlesecs;

	st = infokey(world, "idle_observe");
	if (st == "")
		return #IDLE_DEFAULT_SECS;
	idlesecs = stof(st);
	if (idlesecs < 0)
		idlesecs = 0;
	return idlesecs;
};

// From PutClientInServer: the timer starts once a map
void() Idle_Start =
{
	local float idlesecs;

	if (self.idle_deadline)
		return;
	if (self.playerclass != #PC_UNDEFINED)
		return;
	idlesecs = Idle_Delay();
	if (idlesecs > 0)
		self.idle_deadline = time + idlesecs;
	else
		self.idle_deadline = -1;
};

// The engine refuses a spectator over the slots or without the password
float() Idle_CanObserve =
{
	local string st;
	local entity e;
	local float n, nspec, maxspec;

	st = cvar_string("spectator_password");
	if (st != "")
		if (st != "none")
			return #FALSE;
	maxspec = cvar("maxspectators");
	nspec = 0;
	n = 0;
	e = nextent(world);
	while (n < 32)
	{
		st = infokey(e, "*spectator");
		if (st == "1")
			nspec = nspec + 1;
		e = nextent(e);
		n = n + 1;
	}
	if (nspec >= maxspec)
		return #FALSE;
	return #TRUE;
};

// Never a kick: an old client's reconnect would be refused, so wait instead
void() Idle_Move =
{
	local float canobs;

	self.idle_deadline = time + #IDLE_RETRY_SECS;
	if (intermission_running)
		return;
	canobs = Idle_CanObserve();
	if (!canobs)
		return;
	if (self.cl_zext & #IDLE_ZEXT_JOIN_OBSERVE)
	{
		stuffcmd(self, "cmd observe\n");
		return;
	}
	stuffcmd(self, "spectator 1\n");
	stuffcmd(self, "reconnect\n");
};

// From PlayerPreThink; opening the custom class shop stops the timer
void() Idle_Check =
{
	if (self.idle_deadline <= 0)
		return;
	if (self.playerclass != #PC_UNDEFINED)
	{
		self.idle_deadline = -1;
		return;
	}
	if (self.done_custom & #CUSTOM_BUILDING)
	{
		self.idle_deadline = -1;
		return;
	}
	if (time < self.idle_deadline)
		return;
	Idle_Move();
};

// From SpectatorConnect: every spectator gets the join menu first
void() Idle_SpecConnect =
{
	self.current_menu = #SPEC_MENU_IDLE;
	self.menu_count = #MENU_REFRESH_RATE;
};

// From SpectatorThink, before the spec_menu check
void() Idle_MenuShow =
{
	if (self.menu_count > #MENU_REFRESH_RATE)
	{
		self.menu_count = 0;
		CenterPrint(self, "Press 1 to join game\nPress 2 to stay spectator");
	}
	else
		self.menu_count = self.menu_count + 1;
};

// A refused reconnect drops an old client, so check the player slots first
float() Idle_CanJoin =
{
	local string st;
	local entity e;
	local float n, nplay;

	nplay = 0;
	n = 0;
	e = nextent(world);
	while (n < 32)
	{
		st = infokey(e, "name");
		if (st != "")
		{
			st = infokey(e, "*spectator");
			if (st != "1")
				nplay = nplay + 1;
		}
		e = nextent(e);
		n = n + 1;
	}
	if (nplay >= cvar("maxclients"))
		return #FALSE;
	return #TRUE;
};

// Join from the spectator menus
void() Idle_Join =
{
	local float canjoin;

	if (self.cl_zext & #IDLE_ZEXT_JOIN_OBSERVE)
	{
		stuffcmd(self, "cmd join\n"); // the engine says why if it refuses
		return;
	}
	canjoin = Idle_CanJoin();
	if (!canjoin)
	{
		sprint(self, #PRINT_HIGH, "Can't join, all player slots full\n");
		return;
	}
	stuffcmd(self, "spectator 0\n");
	stuffcmd(self, "wait\n");
	stuffcmd(self, "reconnect\n");
};

// From SpectatorImpulseCommand, while the rejoin menu is up
void(float inp) Idle_MenuInput =
{
	if (inp == 1)
		Idle_Join();
	else if (inp == 2)
	{
		CenterPrint(self, "\n");
		self.menu_count = #MENU_REFRESH_RATE;
		if (spec_menu == 1)
		{
			self.current_menu = #SPEC_MENU_DEFAULT;
			self.has_sensor = time;
		}
		else
			self.current_menu = #SPEC_MENU_NONE;
	}
};

// The spectator menu's second page
void() Idle_MenuPage2 =
{
	centerprint(self,"€‚ Σπεγτατος Νεξυ: €‚\n\n.. Rejoin Game                  \n.. Previous Page                \n\n®® Hide Menu                    \n\n€‚€‚");
};

void(float inp) Idle_MenuPage2Input =
{
	if (inp == 1)
		Idle_Join();
	else if (inp == 2)
	{
		CuTFMenuSound(#MENUSOUND_BROWSE);
		self.current_menu = #SPEC_MENU_DEFAULT;
		if (self.has_sensor <= time)
			Menu_Default();
		else
			Menu_Charging();
	}
	else if (inp == 10)
		Menu_Default_Inp(10); // hides the menu
};
