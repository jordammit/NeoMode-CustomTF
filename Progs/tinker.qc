void () BadTinker = {
	local float prob;
	prob = random();
	if (HasFavor(self)) // Favor: a bad outcome is re-rolled once
	if (prob > 0.6)
		prob = random();
		if (prob <= 0.6){ // Zilch
		sprint(self,#PRINT_HIGH,"Nothing happened.\n");
	}
		else if (prob <= 0.8){ // Zowie!
		TF_T_Damage(self.building, world, world, self.building.health+1, 0, 0);
		sprint(self,#PRINT_HIGH,"The tesla blew up.\n");
	}
		else { // ZAP!
		self.building.tf_items = self.building.tf_items | #NIT_SECURITY_CAMERA; //Turns tesla against team.
		self.building.health = 100; //WK Make it easy to kill
		self.building.max_health = 100;
		sprint(self,#PRINT_HIGH,"You cut the wrong wire!\n");
	}
};

#define FAVOR_BLESSED_TINKER  0.1667 // STAL: chance a Favor tinker is a blessed one
#define SELFREPAIR_HP         5      // STAL: Self-Repair Circuit, health a second

.entity tk_repair; // STAL: a tesla's Self-Repair Circuit timer

void() SelfRepairThink =
{
	local entity t;

	t = self.owner;
	if (t.tk_repair != self || t.classname != "building_tesla" || t.health <= 0)
	{
		dremove(self);
		return;
	}
	if (t.health < t.max_health)
	{
		t.health = t.health + #SELFREPAIR_HP;
		if (t.health > t.max_health)
			t.health = t.max_health;
	}
	self.nextthink = time + 1;
};

// STAL: Favor-only best outcomes instead of the normal roll
void () BlessedTinker = {
	local float pick;
	local entity timer;

	Award_Chance(self, #FALSE); // STAL: luck awards
	pick = floor(random() * 5);
	if (pick == 0) { // Master Craftsman
		if ((self.building.tf_items & #NIT_SCANNER) && (self.building.tf_items & #NIT_AUTOID))
			Tesla_Add_Rand_Upgrade(self.building, self);
		self.building.tf_items = self.building.tf_items | #NIT_SCANNER | #NIT_AUTOID;
		sprint(self,#PRINT_HIGH,"Master Craftsman! The tesla gets an improved targeter and a spy detector!\n");
	}
	else if (pick == 1) { // Clean Work
		self.building.lip = self.building.lip - 1;
		sprint(self,#PRINT_HIGH,"Clean work! That tinker didn't count against the tesla.\n");
	}
	else if (pick == 2) { // Overcharged Capacitors
		self.building.max_health = self.building.max_health + 150;
		self.building.health = self.building.health + 150;
		self.building.maxammo_cells = self.building.maxammo_cells + 150;
		self.building.ammo_cells = self.building.ammo_cells + 150;
		sprint(self,#PRINT_HIGH,"Overcharged capacitors! The tesla got more health and cells.\n");
	}
	else if (pick == 3) { // Self-Repair Circuit
		if (self.building.tk_repair.owner == self.building)
			Tesla_Add_Rand_Upgrade(self.building, self); // already has one
		else {
			timer = spawn();
			timer.classname = "tesla_selfrepair";
			timer.owner = self.building;
			timer.think = SelfRepairThink;
			timer.nextthink = time + 1;
			self.building.tk_repair = timer;
			sprint(self,#PRINT_HIGH,"Self-repair circuit! The tesla slowly mends itself.\n");
		}
	}
	else { // Cell Refund
		self.ammo_cells = self.ammo_cells + 100;
		sprint(self,#PRINT_HIGH,"Cell refund! You got your 100 cells back.\n");
	}
};

void () DoTinker = {
		local float prob, thresh, enough;
		//local entity te;

		if (self.building.has_sentry > 0) {
			sprint(self,#PRINT_HIGH,"You have to fully upgrade before tinkering\n");
			return;
		}

		if (self.ammo_cells < 100) {//not enough cells
			sprint(self,#PRINT_HIGH,"You need more cells to tinker on the tesla\n");
		}
		else {
			self.ammo_cells = self.ammo_cells - 100;

		self.building.lip = self.building.lip + 1; // Increment Tinker Count

		// Decide probability of bad tinker
		// 1st time 25%
		// 2nd and 3rd time 50%
		// 4th up 75%

		if (self.building.lip == 1)
						thresh = 0.25;
		else if (self.building.lip <= 3)
						thresh = 0.5;
		else
						thresh = 0.75;

		if (HasFavor(self)) // STAL: Favor-only blessed outcomes
		if (random() < #FAVOR_BLESSED_TINKER) {
			BlessedTinker();
			return;
		}

		if (FavorBadRoll(self, world, thresh)){ // Uh Oh! (Favor adjusts it)
			BadTinker();
			return;
		}

		if ((self.building.ammo_shells + self.building.ammo_nails + self.building.ammo_rockets) >= 7)
			enough = #TRUE;
		// Ok, good tinker.
		prob = random();
		if (HasFavor(self)) // Favor: "nothing happened" is re-rolled once
		if (prob <= 0.2)
			prob = random();
		if (prob <= 0.2){ // Zilch, yet again.
			sprint(self,#PRINT_HIGH,"Nothing happened.\n");
		}
		else if (prob <= 0.35){
						if (!(self.building.tf_items & #NIT_SCANNER)){
				self.building.tf_items = (self.building.tf_items | #NIT_SCANNER);
				sprint(self,#PRINT_HIGH,"The tesla gets a free improved targeter!\n");
						}
			else{
				Tesla_Add_Rand_Upgrade(self.building, self);
			}
		}
		else if (prob <= 0.4){
			if (!(self.building.tf_items & #NIT_AUTOID)){
				self.building.tf_items = (self.building.tf_items | #NIT_AUTOID);
				sprint(self,#PRINT_HIGH,"The tesla got a free spy detector!\n");
			}
			else{
				Tesla_Add_Rand_Upgrade(self.building, self);
			}
		}
		else if (prob <= 0.7 && !enough){
			Tesla_Add_Rand_Upgrade(self.building, self);
		}
		else if (prob <= 0.9){
			self.building.max_health = self.building.max_health + 100;	
			self.building.health = self.building.health + 100;
			sprint(self,#PRINT_HIGH,"The tesla got more health.\n");
		}
		else if (prob <= 1){
			self.building.maxammo_cells = self.building.maxammo_cells + 100;	
			self.building.ammo_cells = self.building.ammo_cells + 100;
			sprint(self,#PRINT_HIGH,"The tesla got more cells.\n");
		}
		}
};
